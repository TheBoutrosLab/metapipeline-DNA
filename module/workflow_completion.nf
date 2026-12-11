/*
* Detection of completed patient/sample workflows when a set is re-run.
*
* Used by the leading workflow. A workflow-completion file is written for each
* patient/sample workflow verified successful. On a later run, a workflow whose
* file still matches the configuration and whose outputs are in place is not
* submitted again.
*/
import groovy.json.JsonOutput
import groovy.json.JsonSlurper
import java.nio.file.Files
import java.nio.file.Paths
import java.nio.file.StandardCopyOption

include { completion_compare_versions; record_outputs_in_place } from './completion'

/** Options of the patient/sample workflow, outside its parameters file, that change results. */
Map workflow_completion_options() {
    List names = [
        'input_type', 'sample_mode', 'project_id', 'override_realignment', 'override_recalibrate_bam',
        'primary_aligner', 'use_original_intervals', 'src_snv_tool', 'src_cna_tool',
        'ssnv_run_normal_only_mutect2', 'ssnv_run_all_tumor_only', 'use_contamination_tables',
        'save_intermediate_files'
    ]
    return new JsonSlurper().parseText(JsonOutput.toJson(names.collectEntries { name -> [(name): params[name]] }))
}

/** Where this version of the metapipeline writes the file of a patient/sample workflow. */
String workflow_completion_path(String identifier) {
    return "${params.final_output_dir}/intermediate/workflow-completion/${identifier}.json"
}

/*
*   Existing files that may describe a patient/sample workflow: the current
*   version's first, then, when results from any version are accepted, those
*   under the other version directories of the metapipeline, newest first.
*/
List find_workflow_completions(String identifier) {
    List candidates = []
    File current = new File(workflow_completion_path(identifier))
    if (current.isFile()) {
        candidates.add(current)
    }
    if (!(params.skip_completed_any_version as Boolean)) {
        return candidates
    }

    // <output_dir>/<name>-<version>/<project>/main_workflow is final_output_dir.
    def output_root = Paths.get(params.output_dir.toString()).toAbsolutePath().normalize()
    def final_output_dir = Paths.get(params.final_output_dir.toString()).toAbsolutePath().normalize()
    if (!final_output_dir.startsWith(output_root) || output_root.relativize(final_output_dir).nameCount < 2) {
        return candidates
    }
    def within_root = output_root.relativize(final_output_dir)
    String version_dir = within_root.getName(0).toString()
    String suffix = "-${workflow.manifest.version}"
    if (!version_dir.endsWith(suffix)) {
        return candidates
    }
    String name_prefix = version_dir.substring(0, version_dir.length() - suffix.length() + 1)
    def within_version = within_root.subpath(1, within_root.nameCount)

    List other_dirs = (output_root.toFile().listFiles() ?: [])
        .findAll { dir -> dir.isDirectory() && dir.name.startsWith(name_prefix) && dir.name != version_dir }
        .sort { a, b -> completion_compare_versions(b.name.substring(name_prefix.length()), a.name.substring(name_prefix.length())) }
    other_dirs.each { dir ->
        File candidate = new File(dir, "${within_version}/intermediate/workflow-completion/${identifier}.json")
        if (candidate.isFile()) {
            candidates.add(candidate)
        }
    }
    return candidates
}

/*
*   The part of a workflow's parameters that must be equal for an earlier result
*   to stand. The list of forced pipelines is never compared. When results from
*   any version are accepted, the pipeline versions are left out and the
*   versioned output directory is replaced by a placeholder.
*/
def workflow_completion_comparable(Map parameters, String final_output_dir) {
    Boolean any_version = params.skip_completed_any_version as Boolean
    Map kept = parameters.findAll { key, value ->
        key != 'force_rerun_pipelines' && !(any_version && key == 'pipeline_versions')
    }
    if (!any_version || !final_output_dir) {
        return kept
    }
    // Compare as JSON text so the path is replaced wherever it occurs.
    String escaped_dir = JsonOutput.toJson(final_output_dir)
    return new JsonSlurper().parseText(
        JsonOutput.toJson(kept).replace(escaped_dir.substring(1, escaped_dir.length() - 1), '<final_output_dir>')
    )
}

/*
*   Record that a patient/sample workflow was verified successful.
*   @input identifier String Patient, or sample in single mode
*   @input params_json Path to the workflow's pipeline_specific_params.json
*   @input manifest Path to the workflow's verified output manifest
*
*   A failure to write the file is reported and otherwise ignored; the workflow
*   is then simply submitted again on a re-run.
*/
void write_workflow_completion(String identifier, params_json, manifest) {
    try {
        def manifest_content = new JsonSlurper().parse(new File(manifest.toString()))
        // Manifests written before completion records existed list no pipelines;
        // nothing could then be checked on a re-run.
        if (!(manifest_content.pipeline_records instanceof Map) || manifest_content.pipeline_records.isEmpty()) {
            return
        }
        Map completion = [
            schema_version: 1,
            workflow_identifier: identifier,
            metapipeline_version: workflow.manifest.version.toString(),
            run_id: manifest_content.run_id,
            final_output_dir: params.final_output_dir.toString(),
            options: workflow_completion_options(),
            parameters: new JsonSlurper().parse(new File(params_json.toString())),
            completed_pipelines: manifest_content.pipeline_records,
            // A record that is later rewritten in place gets another run ID.
            completed_run_ids: manifest_content.pipeline_records.collectEntries { pipeline, record_path ->
                [(pipeline): new JsonSlurper().parse(new File(record_path.toString())).run_id]
            },
            // Where write_output_manifest retains the workflow's manifest.
            output_manifest: "${params.final_output_dir}/intermediate/output-manifests/${identifier}/${manifest_content.run_id}/output_manifest.json".toString()
        ]
        def destination = Paths.get(workflow_completion_path(identifier))
        Files.createDirectories(destination.parent)
        def temporary = Files.createTempFile(destination.parent, ".${identifier}-", '.tmp')
        temporary.toFile().text = JsonOutput.prettyPrint(JsonOutput.toJson(completion)) + '\n'
        Files.move(temporary, destination, StandardCopyOption.REPLACE_EXISTING, StandardCopyOption.ATOMIC_MOVE)
    } catch (Exception error) {
        log.warn "Could not write the workflow-completion file for ${identifier}: ${error}"
    }
}

/*
*   Delete the current version's file of a workflow that is about to be
*   submitted, so that it cannot outlive the outputs it describes.
*/
void invalidate_workflow_completion(String identifier) {
    new File(workflow_completion_path(identifier)).delete()
}

/*
*   Find an earlier, still valid, successful run of a patient/sample workflow.
*   @input identifier String Patient, or sample in single mode
*   @input params_json Path to the pipeline_specific_params.json of this run
*   @return An empty Map when the workflow must be submitted. Otherwise the
*       contents of the workflow-completion file, with `from_current_version`
*       saying whether it belongs to this version of the metapipeline.
*/
Map find_completed_workflow(String identifier, params_json) {
    if (params.force_rerun_pipelines) {
        log.info "${identifier}: force_rerun_pipelines is set (${[params.force_rerun_pipelines].flatten().join(', ')}); submitting."
        return [:]
    }
    Boolean any_version = params.skip_completed_any_version as Boolean
    Map options = workflow_completion_options()
    def parameters = workflow_completion_comparable(
        new JsonSlurper().parse(new File(params_json.toString())), params.final_output_dir.toString()
    )
    String current_path = new File(workflow_completion_path(identifier)).absolutePath

    for (File candidate : find_workflow_completions(identifier)) {
        def completion = null
        try {
            completion = new JsonSlurper().parse(candidate)
        } catch (Exception error) {
            continue
        }
        if (!(completion instanceof Map)
            || completion.schema_version != 1
            || completion.workflow_identifier != identifier
            || !(completion.parameters instanceof Map)
            || !(completion.completed_pipelines instanceof Map)
            || completion.completed_pipelines.isEmpty()) {
            continue
        }
        if (!any_version && completion.metapipeline_version != workflow.manifest.version.toString()) {
            continue
        }
        if (completion.options != options
            || workflow_completion_comparable(completion.parameters, completion.final_output_dir?.toString()) != parameters) {
            log.info "${identifier}: configuration differs from the completed run recorded in ${candidate}; submitting."
            continue
        }
        if (!completion.output_manifest || !new File(completion.output_manifest.toString()).isFile()) {
            log.info "${identifier}: output manifest ${completion.output_manifest} of the completed run no longer exists; submitting."
            continue
        }
        Map records = completion.completed_pipelines.collectEntries { pipeline, record_path ->
            def record = null
            try {
                record = new JsonSlurper().parse(new File(record_path.toString()))
            } catch (Exception error) {
                // Reported below as a missing record
            }
            [(pipeline): record]
        }
        def replaced = records.find { pipeline, record ->
            !(record instanceof Map) || record.run_id != completion.completed_run_ids?.get(pipeline)
        }
        if (replaced != null) {
            log.info "${identifier}: the completion record of ${replaced.key} is missing or was replaced since the completed run; submitting."
            continue
        }
        def missing = records.find { pipeline, record -> !record_outputs_in_place(record) }
        if (missing != null) {
            log.info "${identifier}: outputs of ${missing.key} from the completed run are no longer in place; submitting."
            continue
        }
        return completion + [from_current_version: candidate.absolutePath == current_path]
    }
    return [:]
}
