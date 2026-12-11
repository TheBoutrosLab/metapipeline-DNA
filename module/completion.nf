/*
* Detection of completed pipelines when a patient/sample workflow is re-run.
*
* A completion record is written for each pipeline that finishes successfully.
* On a later run the records decide which pipelines are restored from their
* published outputs instead of being run again.
*/
import groovy.json.JsonOutput
import groovy.json.JsonSlurper
import java.nio.file.Files
import java.nio.file.Paths
import java.nio.file.StandardCopyOption

include { mark_pipeline_complete; mark_pipeline_exit_code } from './pipeline_status'

/*
*   The callers a pipeline with selectable modes reads, taken from the modes
*   requested for it. Without a list of modes, every possible caller is assumed.
*/
List completion_selected_callers(String param_key, String mode_key, String mode_prefix, List all_callers) {
    def block = params[param_key]
    def modes = (block instanceof Map) ? block[mode_key] : null
    if (!(modes instanceof Collection)) {
        return all_callers
    }
    List requested = modes.collect { mode -> "call-${mode.toString().replace(mode_prefix, '')}".toString() }
    return all_callers.findAll { caller -> requested.contains(caller) }
}

/**
*   Pipelines whose output each pipeline reads. The key order is a valid run
*   order: every pipeline is listed after the pipelines it depends on.
*
*   StableLift and annotate-VCF only read the callers selected by their modes,
*   so that changing an unselected caller does not affect them.
*/
Map completion_dependencies() {
    return [
        'convert-BAM2FASTQ': [],
        'align-DNA': ['convert-BAM2FASTQ'],
        'calculate-targeted-coverage': ['align-DNA'],
        'recalibrate-BAM': ['align-DNA', 'calculate-targeted-coverage'],
        'generate-SQC-BAM': ['recalibrate-BAM'],
        'call-gSNP': ['recalibrate-BAM'],
        'call-sSNV': ['recalibrate-BAM'],
        'call-mtSNV': ['recalibrate-BAM'],
        'call-gSV': ['recalibrate-BAM'],
        'call-sSV': ['recalibrate-BAM'],
        'call-sCNA': ['recalibrate-BAM'],
        'call-SRC': ['call-sSNV', 'call-sCNA'],
        'StableLift': completion_selected_callers('StableLift', 'lift_modes', 'StableLift', ['call-sSNV', 'call-gSV', 'call-sSV', 'call-gSNP']),
        'annotate-VCF': completion_selected_callers('annotate_VCF', 'pipelines_to_annotate', 'annotate-', ['call-gSNP', 'call-sSNV']),
        'call-GeneticAncestry': ['call-gSNP'],
        'calculate-mtDNA-CopyNumber': ['generate-SQC-BAM']
    ]
}

/** Key of a pipeline's parameter block, for example `call_gSNP` for `call-gSNP`. */
String completion_param_key(String pipeline) {
    return pipeline.replace('-', '_')
}

/** Leading part of the directory a pipeline publishes under, before `-<version>`. */
String completion_output_prefix(String pipeline) {
    Map exceptions = ['call-GeneticAncestry': 'pipeline-call-genetic-ancestry']
    return exceptions.getOrDefault(pipeline, pipeline)
}

/** Options outside the pipeline parameter blocks that change pipeline results. */
List completion_identity_options() {
    return [
        'sample_mode', 'input_type', 'project_id', 'save_intermediate_files',
        'override_realignment', 'override_recalibrate_bam', 'primary_aligner',
        'use_original_intervals', 'src_snv_tool', 'src_cna_tool',
        'ssnv_run_normal_only_mutect2', 'ssnv_run_all_tumor_only', 'use_contamination_tables'
    ]
}

/** Pipelines whose outputs are only inputs to other pipelines, not results. */
List completion_input_only_pipelines() {
    return ['convert-BAM2FASTQ']
}

/** Pipelines whose generated BAMs output finalization may delete. */
List completion_bam_pipelines() {
    return ['align-DNA', 'recalibrate-BAM']
}

Boolean completion_pipeline_enabled(String pipeline) {
    // call-sSV is never run for a single sample, whatever was requested.
    if (pipeline == 'call-sSV' && params.sample_mode == 'single') {
        return false
    }
    def block = params[completion_param_key(pipeline)]
    return (block instanceof Map) && (block.is_pipeline_enabled as Boolean)
}

/** The pipeline followed by every pipeline it depends on, directly or indirectly. */
List completion_with_dependencies(String pipeline) {
    Map dependencies = completion_dependencies()
    List found = []
    List pending = [pipeline]
    while (pending) {
        String current = pending.remove(0)
        if (!found.contains(current)) {
            found.add(current)
            pending.addAll(dependencies[current])
        }
    }
    return found
}

/** Versions of the pipeline and of everything it depends on. */
Map completion_versions(String pipeline) {
    Map versions = (params.pipeline_versions instanceof Map) ? params.pipeline_versions : [:]
    return completion_with_dependencies(pipeline).collectEntries { name -> [(name): versions[name]?.toString()] }
}

/** Copy nested maps and lists into ordinary, fully built ones. */
def completion_eager_copy(value) {
    if (value instanceof Map) {
        return value.collectEntries(new LinkedHashMap()) { key, item -> [(key): completion_eager_copy(item)] }
    }
    if (value instanceof Collection) {
        return value.collect(new ArrayList()) { item -> completion_eager_copy(item) }
    }
    return value
}

/*
*   Reduce a value to the plain types a record holds after being read back.
*
*   The parser returns maps that build themselves on first use, which is not
*   safe when several threads read them. The result is kept in params, which
*   Nextflow reads from several threads as tasks finish, so it is copied into
*   ordinary maps first.
*/
def completion_plain(value) {
    return completion_eager_copy(new JsonSlurper().parseText(JsonOutput.toJson(value)))
}

/*
*   Where this run writes the record of a pipeline
*/
String completion_record_path(String pipeline) {
    return "${params.output_dir}/intermediate/pipeline-completion/${params.workflow_identifier}/${pipeline}.json"
}

/** Order version strings such as `11.4.0` numerically, component by component. */
int completion_compare_versions(String a, String b) {
    List left = a.tokenize('.-')
    List right = b.tokenize('.-')
    for (int i = 0; i < Math.max(left.size(), right.size()); i++) {
        String l = i < left.size() ? left[i] : '0'
        String r = i < right.size() ? right[i] : '0'
        int result = (l.isInteger() && r.isInteger()) ? (l as Integer) <=> (r as Integer) : l <=> r
        if (result != 0) {
            return result
        }
    }
    return 0
}

/*
*   Existing records that may describe a pipeline: the current version's first,
*   then, when results from any version are accepted, those under the other
*   version directories of the metapipeline, newest first.
*/
List find_completion_records(String pipeline) {
    List candidates = []
    File current = new File(completion_record_path(pipeline))
    if (current.isFile()) {
        candidates.add(current)
    }
    if (!(params.skip_completed_any_version as Boolean) || !params.metapipeline_output_root) {
        return candidates
    }

    // <output root>/<name>-<version>/<project>/main_workflow is this run's output_dir.
    def output_dir = Paths.get(params.output_dir.toString()).toAbsolutePath().normalize()
    def output_root = Paths.get(params.metapipeline_output_root.toString()).toAbsolutePath().normalize()
    if (!output_dir.startsWith(output_root) || output_root.relativize(output_dir).nameCount < 2) {
        return candidates
    }
    def within_root = output_root.relativize(output_dir)
    String version_dir = within_root.getName(0).toString()
    String suffix = "-${params.metapipeline_version}"
    if (!version_dir.endsWith(suffix)) {
        return candidates
    }
    String name_prefix = version_dir.substring(0, version_dir.length() - suffix.length() + 1)
    def within_version = within_root.subpath(1, within_root.nameCount)

    List other_dirs = (output_root.toFile().listFiles() ?: [])
        .findAll { dir -> dir.isDirectory() && dir.name.startsWith(name_prefix) && dir.name != version_dir }
        .sort { a, b -> completion_compare_versions(b.name.substring(name_prefix.length()), a.name.substring(name_prefix.length())) }
    other_dirs.each { dir ->
        File record = new File(dir, "${within_version}/intermediate/pipeline-completion/${params.workflow_identifier}/${pipeline}.json")
        if (record.isFile()) {
            candidates.add(record)
        }
    }
    return candidates
}

/*
*   Rewrite a path inside a pipeline's working output directory to where it is
*   published. Anything else, such as an original input, is returned unchanged.
*/
String to_published_path(String pipeline, path) {
    String text = path.toString()
    if (!text.startsWith('/')) {
        return text
    }
    def given = Paths.get(text).normalize()
    def output_pattern = ~/^${java.util.regex.Pattern.quote(completion_output_prefix(pipeline))}-\d.*$/
    for (int i = 0; i < given.nameCount; i++) {
        if (given.getName(i).toString() ==~ output_pattern) {
            return Paths.get("${params.output_dir}/output").resolve(given.subpath(i, given.nameCount)).toString()
        }
    }
    return text
}

/** Apply a closure to every string in nested maps and lists. */
def completion_map_strings(value, Closure transform) {
    if (value instanceof Map) {
        return value.collectEntries { key, item -> [(key): completion_map_strings(item, transform)] }
    }
    if (value instanceof Collection) {
        return value.collect { element -> completion_map_strings(element, transform) }
    }
    if (value instanceof CharSequence) {
        return transform(value.toString())
    }
    return value
}

/** Build the identity of every pipeline from the parameters as they are now. */
Map completion_compute_identities() {
    Set pipelines = completion_dependencies().keySet()
    Map samples = params.sample_data.collectEntries { sample, sample_data ->
        [(sample): sample_data.findAll { key, value -> !pipelines.contains(key) }]
    }
    Map options = completion_identity_options().collectEntries { option -> [(option): params[option]] }
    Map identities = pipelines.collectEntries { pipeline ->
        Map parameters = completion_with_dependencies(pipeline).collectEntries { key ->
            [(key): params[completion_param_key(key)]]
        }
        [(pipeline): [pipeline: pipeline, parameters: parameters, samples: samples, options: options]]
    }
    return completion_plain(identities)
}

/*
*   Compute the identity of every pipeline and keep it for the rest of the run.
*
*   Call this at the start of the workflow, before any pipeline has run,
*   because parameter blocks are modified while the workflow runs.
*/
void capture_pipeline_identities() {
    // The versions map comes from the parameters file and is never compared as
    // a whole, so it also holds the identities for the rest of the run.
    def holder = params.pipeline_versions
    if (holder instanceof Map && !holder.containsKey('completion-identities')) {
        holder['completion-identities'] = completion_compute_identities()
    }
}

/*
*   What a pipeline's result depends on: its parameters and those of the
*   pipelines it depends on, the samples and the options that change results.
*   Read from the identities kept by capture_pipeline_identities().
*/
Map pipeline_identity(String pipeline) {
    capture_pipeline_identities()
    def holder = params.pipeline_versions
    if (!(holder instanceof Map)) {
        return completion_compute_identities()[pipeline]
    }
    return holder['completion-identities'][pipeline]
}

/** Every regular file under the given working paths, as published path to size. */
Map completion_published_files(String pipeline, published) {
    Map files = [:]
    [published].flatten().findAll { entry -> entry != null }.each { item ->
        File start = new File(item.toString())
        if (start.isDirectory()) {
            start.eachFileRecurse { file ->
                if (file.isFile()) {
                    files[to_published_path(pipeline, file.absolutePath)] = file.length()
                }
            }
        } else if (start.isFile()) {
            files[to_published_path(pipeline, start.absolutePath)] = start.length()
        }
    }
    return files
}

/*
*   Record that a pipeline completed successfully.
*   @input pipeline String Name of the pipeline
*   @input published Working paths of the outputs the pipeline publishes
*   @input bam_details Map For align-DNA and recalibrate-BAM: `removable_files`,
*       the published paths output finalization may delete, and `origin_manifest`,
*       the retained output manifest that lists them
*/
void write_completion_record(String pipeline, published, Map bam_details = [:]) {
    Map record = [
        schema_version: 1,
        pipeline: pipeline,
        metapipeline_version: params.metapipeline_version?.toString(),
        pipeline_versions: completion_versions(pipeline),
        workflow_identifier: params.workflow_identifier.toString(),
        run_id: params.task_hash.toString(),
        identity: pipeline_identity(pipeline),
        sample_data: params.sample_data.collectEntries { sample, sample_data ->
            [(sample): completion_map_strings(sample_data[pipeline]) { path -> to_published_path(pipeline, path) }]
        },
        published_files: completion_published_files(pipeline, published)
    ]
    if (completion_bam_pipelines().contains(pipeline)) {
        record.removable_files = (bam_details.removable_files ?: []).collect { file -> file.toString() }
        record.origin_manifest = bam_details.origin_manifest?.toString()
    }

    def destination = Paths.get(completion_record_path(pipeline))
    Files.createDirectories(destination.parent)
    def temporary = Files.createTempFile(destination.parent, ".${pipeline}-", '.tmp')
    temporary.toFile().text = JsonOutput.prettyPrint(JsonOutput.toJson(record)) + '\n'
    Files.move(temporary, destination, StandardCopyOption.REPLACE_EXISTING, StandardCopyOption.ATOMIC_MOVE)
}

/*
*   Write the record of a pipeline from the items collected when it finished.
*   @input pipeline String Name of the pipeline
*   @input items Everything collected at completion: working paths of published
*       outputs, output-manifest entries of generated BAMs, and plain signals
*   @input check_exit_code Boolean Whether the pipeline records an exit code; if
*       so, a record is only written when that code is 0
*
*   A failure to write the record is reported and otherwise ignored, so that it
*   can never fail a pipeline that itself succeeded.
*/
void record_pipeline_completion(String pipeline, Collection items, Boolean check_exit_code = true) {
    try {
        if (check_exit_code) {
            List exit_codes = (new File(params.pipeline_exit_status_directory.toString()).list() ?: [])
                .findAll { name -> name.startsWith("${pipeline}.") && name.substring(pipeline.length() + 1).isInteger() }
                .collect { name -> name.substring(pipeline.length() + 1) as Integer }
            if (exit_codes.isEmpty() || exit_codes.any { code -> code != 0 }) {
                return
            }
        }
        List published = items.findAll { item -> item instanceof java.nio.file.Path }
        Map bam_details = [:]
        if (completion_bam_pipelines().contains(pipeline)) {
            bam_details = [
                removable_files: items.findAll { item -> item instanceof Map && item.published_file_sizes instanceof Map }
                    .collectMany { entry -> entry.published_file_sizes.keySet() },
                // Where write_output_manifest retains this run's manifest.
                origin_manifest: "${params.output_dir}/intermediate/output-manifests/${params.workflow_identifier}/${params.task_hash}/output_manifest.json"
            ]
        }
        write_completion_record(pipeline, published, bam_details)
    } catch (Exception error) {
        System.out.println("WARN - Could not write the completion record for ${pipeline}: ${error}")
    }
}

/*
*   Delete the current version's record of a pipeline, if there is one.
*   Records under other versions are never deleted.
*/
void invalidate_completion_record(String pipeline) {
    new File(completion_record_path(pipeline)).delete()
}

/*
*   Ask output finalization whether the files it may remove for a stage are
*   accounted for. Any failure to get an answer counts as not accounted for.
*/
Map finalization_state(String origin_manifest, String stage) {
    Map unknown = [stage_ok: false]
    try {
        def process = ['python3', "${moduleDir}/../templates/check_finalized_outputs.py",
            '--manifest', origin_manifest, '--stage', stage].execute()
        StringBuilder stdout = new StringBuilder()
        StringBuilder stderr = new StringBuilder()
        process.consumeProcessOutput(stdout, stderr)
        if (process.waitFor() != 0) {
            return unknown + [reason: "Finalization check failed: ${stderr}".toString()]
        }
        def answer = new JsonSlurper().parseText(stdout.toString())
        return (answer instanceof Map) ? answer : unknown
    } catch (Exception error) {
        return unknown + [reason: "Finalization check could not run: ${error.message}".toString()]
    }
}

Boolean completion_file_in_place(String path, size) {
    File file = new File(path)
    return file.isFile() && file.length() == (size as Long)
}

/*
*   Whether the outputs described by a record are still in place. Files output
*   finalization may remove are judged by finalization itself.
*/
Boolean record_outputs_in_place(Map record) {
    Map published = (record.published_files instanceof Map) ? record.published_files : [:]
    Set removable = (record.removable_files ?: []) as Set
    if (!published.every { path, size -> removable.contains(path) || completion_file_in_place(path, size) }) {
        return false
    }
    if (removable.isEmpty()) {
        return true
    }
    if (!record.origin_manifest) {
        // Finalization needs a manifest, so it cannot have removed anything.
        return removable.every { path -> published.containsKey(path) && completion_file_in_place(path, published[path]) }
    }
    if (!new File(record.origin_manifest.toString()).isFile()) {
        // The manifest was never written, or has been deleted. Nothing then
        // accounts for a missing file, so every file must still be present.
        return removable.every { path -> published.containsKey(path) && completion_file_in_place(path, published[path]) }
    }
    return finalization_state(record.origin_manifest.toString(), record.pipeline.toString()).stage_ok == true
}

/** Whether every file output finalization may remove is still present. */
Boolean record_bams_available(Map record) {
    return (record.removable_files ?: []).every { file -> new File(file.toString()).isFile() }
}

/*
*   Find the record to use for a pipeline.
*   @input check_outputs Boolean Whether to check that the outputs are in place
*   @return null when there is no complete record; otherwise a Map with the
*       `record`, its `path`, and `valid`, whether its outputs are in place
*       (null when not checked)
*/
Map read_record(String pipeline, Boolean check_outputs = true) {
    Boolean any_version = params.skip_completed_any_version as Boolean
    Map identity = pipeline_identity(pipeline)
    Map versions = completion_versions(pipeline)
    for (File candidate : find_completion_records(pipeline)) {
        def record = null
        try {
            record = new JsonSlurper().parse(candidate)
        } catch (Exception error) {
            continue
        }
        if (!(record instanceof Map)
            || record.schema_version != 1
            || record.pipeline != pipeline
            || record.workflow_identifier != params.workflow_identifier.toString()
            || record.identity != identity) {
            continue
        }
        if (!any_version && (record.metapipeline_version != params.metapipeline_version?.toString()
            || record.pipeline_versions != versions)) {
            continue
        }
        return [record: record, path: candidate.absolutePath, valid: check_outputs ? record_outputs_in_place(record) : null]
    }
    return null
}

/*
*   Put a restored pipeline's published outputs into params.sample_data, where
*   a run of the pipeline would have put its working outputs. Does nothing when
*   there is no record.
*/
void restore_pipeline_outputs(String pipeline) {
    Boolean input_only = completion_input_only_pipelines().contains(pipeline)
    Map found = read_record(pipeline, input_only)
    // An input-only pipeline may be skipped without valid outputs; there is
    // then nothing to restore and nothing that will read it.
    if (found == null || (input_only && !found.valid)) {
        return
    }
    // Finalization may have removed the BAMs; leave those paths unset.
    Boolean drop_missing = completion_bam_pipelines().contains(pipeline) && !record_bams_available(found.record)
    Set removable = (found.record.removable_files ?: []) as Set
    found.record.sample_data.each { sample, restored ->
        if (!params.sample_data.containsKey(sample)) {
            return
        }
        params.sample_data[sample][pipeline] = completion_map_strings(restored) { path ->
            (drop_missing && removable.contains(path) && !new File(path).isFile()) ? '' : path
        }
    }
}

/** Pipelines to re-run on request: those listed and everything depending on them. */
Set completion_forced_pipelines() {
    List requested = (params.force_rerun_pipelines instanceof Collection) ? params.force_rerun_pipelines : []
    Set forced = [] as Set
    completion_dependencies().each { pipeline, dependencies ->
        if (requested.contains(pipeline) || dependencies.any { dependency -> forced.contains(dependency) }) {
            forced.add(pipeline)
        }
    }
    return forced
}

/*
*   Decide which enabled pipelines are restored rather than run.
*   A pipeline whose outputs only feed other pipelines is also in the set when
*   it has no valid record but nothing that reads it is going to run.
*   @return Set of pipeline names
*/
Set plan_restored_pipelines() {
    Map dependencies = completion_dependencies()
    Set forced = completion_forced_pipelines()
    Set running = [] as Set
    Set restored = [] as Set
    Set forwarding = [] as Set

    // Last pipelines first, so readers are decided before what they read.
    dependencies.keySet().toList().reverse().each { pipeline ->
        Boolean output_needed = dependencies.any { reader, read ->
            read.contains(pipeline) && (running.contains(reader) || forwarding.contains(reader))
        }
        if (!completion_pipeline_enabled(pipeline)) {
            // A recalibrate-BAM that is not run hands the align-DNA BAM on to its readers.
            if (pipeline == 'recalibrate-BAM' && output_needed) {
                forwarding.add(pipeline)
            }
            return
        }
        if (forced.contains(pipeline)) {
            running.add(pipeline)
            return
        }
        Map found = read_record(pipeline)
        if (found == null || !found.valid) {
            // Outputs that only feed other pipelines are not worth regenerating
            // when none of those pipelines is going to run.
            if (completion_input_only_pipelines().contains(pipeline) && !output_needed) {
                restored.add(pipeline)
            } else {
                running.add(pipeline)
            }
            return
        }
        // A BAM removed by finalization is only needed if something will read it.
        if (completion_bam_pipelines().contains(pipeline) && output_needed && !record_bams_available(found.record)) {
            running.add(pipeline)
            return
        }
        restored.add(pipeline)
    }
    return restored
}

/*
*   Make the restore plan for this run and discard the records it overrules.
*
*   Call this once at the start of the workflow, after
*   capture_pipeline_identities() and before any pipeline runs.
*
*   Pipelines are only restored when skip_completed_pipelines is set. Records
*   are discarded either way: the record of every pipeline that is going to run,
*   because its outputs are about to be overwritten, and of every forced
*   pipeline, enabled or not, because what it was derived from is being redone.
*/
void prepare_restored_pipelines() {
    Set restored = (params.skip_completed_pipelines as Boolean) ? plan_restored_pipelines() : ([] as Set)
    // Kept beside the identities; see capture_pipeline_identities().
    if (params.pipeline_versions instanceof Map) {
        params.pipeline_versions['completion-restored'] = restored
    }

    Set enabled = completion_dependencies().keySet().findAll { pipeline -> completion_pipeline_enabled(pipeline) }
    if (params.skip_completed_pipelines as Boolean) {
        System.out.println("INFO - Pipelines restored from an earlier run: ${restored.sort()}")
        System.out.println("INFO - Pipelines to run: ${(enabled - restored).sort()}")
        restored.each { pipeline ->
            Boolean input_only = completion_input_only_pipelines().contains(pipeline)
            Map found = read_record(pipeline, input_only)
            if (input_only && (found == null || !found.valid)) {
                System.out.println("INFO - ${pipeline} is not run: its outputs are no longer in place, and they only feed pipelines that are restored")
                return
            }
            System.out.println("INFO - ${pipeline} restored from ${found.path} (run ${found.record.run_id}, metapipeline version ${found.record.metapipeline_version})")
        }
    }

    ((enabled - restored) + completion_forced_pipelines()).each { pipeline -> invalidate_completion_record(pipeline) }
}

/** Whether a pipeline is restored in this run rather than run. */
Boolean pipeline_restored(String pipeline) {
    def holder = params.pipeline_versions
    return (holder instanceof Map) && (holder['completion-restored'] ?: []).contains(pipeline)
}

/*
*   Stand in for a restored pipeline: put its published outputs where a run
*   would have put its working outputs, and report it as completed successfully.
*/
String complete_restored_pipeline(String pipeline) {
    restore_pipeline_outputs(pipeline)
    mark_pipeline_complete(pipeline)
    mark_pipeline_exit_code(pipeline, 0)
    return 'done'
}

/*
*   The completion record of every pipeline this run completes, whether run or
*   restored, as pipeline name to record path. A pipeline passed over without
*   valid outputs has no record to list.
*/
Map completion_pipeline_records() {
    Map records = [:]
    completion_dependencies().keySet().findAll { pipeline -> completion_pipeline_enabled(pipeline) }.each { pipeline ->
        if (!pipeline_restored(pipeline)) {
            records[pipeline] = completion_record_path(pipeline)
            return
        }
        Boolean input_only = completion_input_only_pipelines().contains(pipeline)
        Map found = read_record(pipeline, input_only)
        if (found != null && !(input_only && !found.valid)) {
            records[pipeline] = found.path
        }
    }
    return records
}

/*
*   Output manifests of the earlier runs that generated the BAMs restored in
*   this run, each with the stage it applies to. Output finalization works
*   through these, since the restored BAMs are not in this run's manifest.
*   Only manifests in this version's output tree are listed.
*/
List completion_prior_manifests() {
    List prior = []
    completion_bam_pipelines().findAll { pipeline -> pipeline_restored(pipeline) }.each { pipeline ->
        Map found = read_record(pipeline, false)
        if (found == null) {
            return
        }
        String manifest = found.record.origin_manifest
        if (!manifest || !new File(manifest).isFile()) {
            System.out.println("INFO - The run that generated the restored ${pipeline} BAMs left no output manifest, so output finalization will not process them.")
            return
        }
        if (!Paths.get(manifest).normalize().startsWith(Paths.get(params.output_dir.toString()).toAbsolutePath().normalize())) {
            System.out.println("INFO - The restored ${pipeline} BAMs are under another version's output directory, so output finalization will not process them.")
            return
        }
        prior.add([path: manifest, stage: pipeline])
    }
    return prior
}
