#!/usr/bin/env nextflow
/*
* Main entrance of calling the germline somatic pipeline in batches.
*/

import groovy.json.JsonOutput
import groovy.json.JsonSlurper

include { finalize_outputs } from './module/finalize_outputs'
include { find_completed_workflow; invalidate_workflow_completion; write_workflow_completion } from './module/workflow_completion'

// Quote a value as a literal shell word, including any embedded single quotes.
def shellQuote(value) {
    return "'" + value.toString().replace("'", "'\"'\"'") + "'"
}

/*
*   The manifests output finalization must work through for one patient/sample
*   job: the job's own manifest, plus the manifest of each earlier run whose BAMs
*   the job restored, restricted to the stage that was restored.
*   @return List of [identifier, manifest, stage]; stage is null for all stages
*/
List expand_output_manifest(identifier, manifest) {
    List expanded = [[identifier, manifest, null]]
    def prior_manifests = new JsonSlurper().parse(manifest.toFile()).prior_manifests
    (prior_manifests instanceof List ? prior_manifests : []).each { prior ->
        if (!new File(prior.path.toString()).isFile()) {
            log.warn "Output manifest ${prior.path} of an earlier run of ${identifier} no longer exists; its ${prior.stage} outputs will not be finalized."
            return
        }
        expanded.add([identifier, file(prior.path.toString()), prior.stage.toString()])
    }
    return expanded
}

// Log info here
log.info """\
    =================================================
             M E T A P I P E L I N E - D N A
    =================================================
    Boutros Lab

    Current Configuration:
    - pipeline:
        name: ${workflow.manifest.name}
        version: ${workflow.manifest.version}

    - input:
        input input_csv: ${params.containsKey('input_csv') ? params.input_csv : 'YAML input used.'}
        input project_id: ${params.project_id}

    - output:
        output_dir: ${params.output_dir}
        final_output_dir: ${params.final_output_dir}

    - options:
        option executor: ${params.executor}
        option partition: ${params.partition}
        option max_parallel_jobs: ${params.max_parallel_jobs}
        option sample_mode: ${params.sample_mode}

    Tools Used:
        uclahs-cds/pipeline-convert-BAM2FASTQ: ${params.version_BAM2FASTQ}
        uclahs-cds/pipeline-align-DNA: ${params.version_align_DNA}
        uclahs-cds/pipeline-recalibrate-BAM: ${params.version_recalibrate_BAM}
        uclahs-cds/pipeline-call-gSNP: ${params.version_call_gSNP}
        uclahs-cds/pipeline-call-sSNV: ${params.version_call_sSNV}
        uclahs-cds/pipeline-call-mtSNV: ${params.version_call_mtSNV}
        uclahs-cds/pipeline-call-gSV: ${params.version_call_gSV}
        uclahs-cds/pipeline-call-sSV: ${params.version_call_sSV}
        uclahs-cds/pipeline-call-sCNA: ${params.version_call_sCNA}
        uclahs-cds/pipeline-calculate-targeted-coverage: ${params.version_calculate_targeted_coverage}
        uclahs-cds/pipeline-generate-SQC-BAM: ${params.version_generate_SQC_BAM}
        uclahs-cds/pipeline-StableLift: ${params.version_StableLift}
        uclahs-cds/pipeline-annotate-VCF: ${params.version_annotate_VCF}
        uclahs-cds/pipeline-call-GeneticAncestry: ${params.version_call_GeneticAncestry}
        uclahs-cds/pipeline-calculate-mtDNA-CopyNumber: ${params.version_calculate_mtDNA_CopyNumber}

    ------------------------------------
    Starting workflow...
    ------------------------------------
    """
    .stripIndent()

/*
* Dump the pipeline-specific params to a JSON file
*
* Output:
*   @return pipeline_params_json (file): JSON file containing all pipeline-specific params
*/
process create_config_metapipeline_DNA {
    publishDir path: "${params.final_output_dir}/intermediate",
        mode: "copy",
        pattern: "*.json",
        saveAs: { "${task.process}/${identifier}-${file(it).getName()}" },
        failOnError: false

    input:
        tuple(
            val(patient),
            val(identifier)
        )

    output:
    tuple val(patient), path("pipeline_specific_params.json"), val(identifier), emit: metapipeline_dna_input

    exec:
    def filtering_criteria = { k, v ->
        if (params.sample_mode == 'single') {
            return k == identifier
        } else {
            return v['patient'] == identifier
        }
    }
    Map sample_data = ['sample_data': params.sample_data.findAll{ sample, sample_vals -> filtering_criteria(sample, sample_vals) }]
    Map pipeline_predecessor = ['pipeline_predecessor': params.pipeline_predecessor]
    Map pipeline_interval_params = ['pipeline_interval_params': params.pipeline_interval_params]

    Map general_params = [:]
    List params_to_pass = [
        'apptainer_library',
        'apptainer_cache',
        'singularity_library',
        'singularity_cache',
        'pipeline_cpus',
        'pipeline_memory',
        'resource_allocation_profile_tag',
        'ucla_cds'
    ]
    params_to_pass.each{ param_to_check ->
        if (params.containsKey(param_to_check)) {
            general_params[param_to_check] = params[param_to_check]
        }
    }

    general_params['logger_passthrough_metapipeline_output_dir'] = params['final_output_dir']

    Map passthrough_params = ['passthrough_params': general_params]

    // Kept out of passthrough_params, which is handed on to every pipeline.
    Map force_rerun_pipelines = ['force_rerun_pipelines': params.force_rerun_pipelines]
    Map pipeline_versions = ['pipeline_versions': [
        'convert-BAM2FASTQ': params.version_BAM2FASTQ,
        'align-DNA': params.version_align_DNA,
        'recalibrate-BAM': params.version_recalibrate_BAM,
        'calculate-targeted-coverage': params.version_calculate_targeted_coverage,
        'generate-SQC-BAM': params.version_generate_SQC_BAM,
        'call-gSNP': params.version_call_gSNP,
        'call-sSNV': params.version_call_sSNV,
        'call-mtSNV': params.version_call_mtSNV,
        'call-gSV': params.version_call_gSV,
        'call-sSV': params.version_call_sSV,
        'call-sCNA': params.version_call_sCNA,
        'call-SRC': params.version_call_SRC,
        'StableLift': params.version_StableLift,
        'annotate-VCF': params.version_annotate_VCF,
        'call-GeneticAncestry': params.version_call_GeneticAncestry,
        'calculate-mtDNA-CopyNumber': params.version_calculate_mtDNA_CopyNumber
    ]]

    json_params = JsonOutput.prettyPrint(JsonOutput.toJson(params.pipeline_params + passthrough_params + sample_data + pipeline_predecessor + pipeline_interval_params + force_rerun_pipelines + pipeline_versions))
    writer = file("${task.workDir}/pipeline_specific_params.json")
    writer.write(json_params)
}

/*
* Process to call the germline-somatic pipeline. The pipeline accepts one patient with all samples
* of them.
*
* Input:
*   A tuple of two objects:
*     @param patient (val): patient ID
*     @param input_csv (file): Input CSV file
*
* Output:
*   @return Directory contains all data for the patient.
*/
process call_metapipeline_DNA {
    publishDir path: "${params.log_output_dir}/process-log",
        mode: "copy",
        pattern: ".command.*",
        saveAs: { "${task.process}/${identifier}-${new StringBuilder(task.hash).insert(2, '-').toString()}/log${file(it).getName()}" },
        failOnError: false

    tag { identifier }

    input:
        tuple(
            val(patient),
            path(pipeline_params_json),
            val(identifier)
        )

    output:
        // The child may still be running after sbatch returns. Pass the future
        // manifest location as a value, not an eagerly staged path input.
        tuple env('CURRENT_WORK_DIR'), env('SBATCH_RET'), val(identifier), env('OUTPUT_MANIFEST_PATH'), emit: submit_out
        path(".command.*")

    script:
    submission_command = (params.uclahs_cds_wgs)
        ? params.global_job_submission_sbatch + "-J wgs_${task.process}_${identifier}_\${FIRST_DIR_HASH}_\${SECOND_DIR_HASH} --wrap=\""
        : ""
    limiter_wrapper_pre = (params.uclahs_cds_wgs)
        ? params.global_job_submission_limiter + submission_command
        : ""
    limiter_wrapper_post = (params.uclahs_cds_wgs)
        ? "\")"
        : ""
    """
    OUTPUT_MANIFEST_PATH="\$(pwd)/OUTPUTMANIFEST/output_manifest.json"
    """ + limiter_wrapper_pre + """

    : "\${CURRENT_WORK_DIR:=`pwd`}"
    : "\${SBATCH_RET:=-1}"

    status_dir_hash=\$(tr -dc A-Za-z0-9 < /dev/urandom | head -c 8)

    NXF_WORK=${params.resolved_work_dir} \
    ${projectDir}/templates/nextflow-wrapper run \
        ${moduleDir}/module/metapipeline_DNA.nf \
        --status_email_address '${params.status_email_address}' \
        --patient ${patient} \
        --workflow_identifier ${shellQuote(identifier)} \
        --completion_report "\$(pwd)/child_completion.json" \
        --output_manifest_path "\${OUTPUT_MANIFEST_PATH}" \
        --input_type ${params.input_type} \
        --sample_mode ${params.sample_mode} \
        --project_id ${params.project_id} \
        --save_intermediate_files ${params.save_intermediate_files} \
        --output_dir ${params.final_output_dir} \
        --metapipeline_log_output_dir ${params.log_output_dir} \
        --work_dir ${params.resolved_work_dir} \
        --pipeline_status_directory "${params.resolved_work_dir}/\${status_dir_hash}/PIPELINESTATUSDIRECTORY" \
        --pipeline_exit_status_directory "\$(pwd)/PIPELINEEXITSTATUS" \
        --override_realignment ${params.override_realignment} \
        --override_recalibrate_bam ${params.override_recalibrate_bam} \
        --primary_aligner ${params.primary_aligner} \
        --enable_input_deletion_recalibrate_bam ${params.enable_input_deletion_recalibrate_bam} \
        --normal_sample_count ${params.sample_counts[patient]['normal']} \
        --tumor_sample_count ${params.sample_counts[patient]['tumor']} \
        --use_original_intervals ${params.use_original_intervals} \
        --containerization_system "${params.containerization_system}" \
        -profile "${params.containerization_system}" \
        --task_hash \$(pwd | rev | cut -d '/' -f 1,2 | rev | sed 's/\\//_/') \
        --src_snv_tool ${params.src_snv_tool} \
        --src_cna_tool ${params.src_cna_tool} \
        --ssnv_run_normal_only_mutect2 ${params.ssnv_run_normal_only_mutect2} \
        --ssnv_run_all_tumor_only ${params.ssnv_run_all_tumor_only} \
        --use_contamination_tables ${params.use_contamination_tables} \
        --skip_completed_pipelines ${params.skip_completed_pipelines} \
        --skip_completed_any_version ${params.skip_completed_any_version} \
        --metapipeline_version ${shellQuote(workflow.manifest.version)} \
        --metapipeline_output_root ${shellQuote(params.output_dir)} \
        -params-file ${pipeline_params_json} \
        -c ${moduleDir}/config/metapipeline_DNA_base.config
    """ + limiter_wrapper_post
}

process check_process_status {
    cache false
    publishDir path: "${params.log_output_dir}/process-log",
        mode: "copy",
        pattern: ".command.*",
        saveAs: { "${task.process}/${file(work_dir).getParent().getFileName()}-${file(work_dir).getFileName()}/log${file(it).getName()}" },
        failOnError: false

    publishDir path: "${params.final_output_dir}/intermediate/workflow-status",
        mode: 'copy',
        overwrite: true,
        pattern: 'workflow_status.json',
        saveAs: { "${file(work_dir).parent.fileName}-${file(work_dir).fileName}/workflow_status.json" },
        failOnError: false

    input:
        tuple val(work_dir), val(sbatch_ret), val(identifier), val(output_manifest_path)

    debug true

    output:
    path(".command.*")
    tuple val(identifier), path('output_manifest.json'), emit: manifest, optional: true
    tuple val(identifier), env('WORKFLOW_STATUS'), path('workflow_status.json'), emit: status

    shell:
    quoted_work_dir = shellQuote(work_dir)
    quoted_sbatch_ret = shellQuote(sbatch_ret)
    quoted_identifier = shellQuote(identifier)
    quoted_output_manifest_path = shellQuote(output_manifest_path)
    quoted_status_checker = shellQuote("${projectDir}/templates/check_workflow_status.py")
    template 'status_check.sh'
}

workflow {
    List input_data = [];
    params.input.each { patient, patient_data ->
        patient_data.each {sample, sample_data ->
            if (sample == 'genetic_sex') {
                return;
            }
            input_data.add(['patient': patient, 'sample': sample]);
        }
    }

    ich_individual = Channel.fromList(input_data);

    if (params.sample_mode == 'single') {
        // Group by sample
        ich = ich_individual
            .map{ [it.patient, it.sample] }
    } else {
        ich = ich_individual
            .map{ it.patient }
            .unique()
            .map{ [it, it] }
    }

    create_config_metapipeline_DNA(ich)

    // A patient/sample workflow completed by an earlier run of the same set is
    // not submitted again; the empty Map marks one that must be submitted.
    create_config_metapipeline_DNA.out.metapipeline_dna_input
        .map { patient, pipeline_params_json, identifier ->
            Map completed = params.skip_completed_pipelines
                ? find_completed_workflow(identifier, pipeline_params_json)
                : [:]
            [patient, pipeline_params_json, identifier, completed]
        }
        .branch { patient, pipeline_params_json, identifier, completed ->
            skip: !completed.isEmpty()
            submit: true
        }
        .set { workflows }

    workflows.skip.subscribe { patient, pipeline_params_json, identifier, completed ->
        log.info "${identifier}: completed by an earlier run (${completed.run_id}, metapipeline version ${completed.metapipeline_version}); not submitted."
    }

    call_metapipeline_DNA(
        workflows.submit.map { patient, pipeline_params_json, identifier, completed ->
            // The outputs are about to be overwritten.
            invalidate_workflow_completion(identifier)
            [patient, pipeline_params_json, identifier]
        }
    )

    check_process_status(call_metapipeline_DNA.out.submit_out)

    // Record each verified success so a re-run of the set can skip it.
    check_process_status.out.manifest
        .join(create_config_metapipeline_DNA.out.metapipeline_dna_input
            .map { patient, pipeline_params_json, identifier -> [identifier, pipeline_params_json] })
        .subscribe { identifier, manifest, pipeline_params_json ->
            write_workflow_completion(identifier, pipeline_params_json, manifest)
        }

    // Only verified success enters the channel consumed by finalization. A
    // skipped workflow sends its retained manifest, so that an interrupted
    // finalization is picked up; outputs of another version are left alone.
    check_process_status.out.manifest
        .mix(workflows.skip
            .filter { patient, pipeline_params_json, identifier, completed -> completed.from_current_version }
            .map { patient, pipeline_params_json, identifier, completed -> [identifier, file(completed.output_manifest)] })
        .flatMap { identifier, manifest -> expand_output_manifest(identifier, manifest) }
        .set { finalization_ready }
    finalize_outputs(finalization_ready)
    check_process_status.out.status
        .map { identifier, status, report -> [identifier: identifier, status: status] }
        .mix(workflows.skip.map { patient, pipeline_params_json, identifier, completed ->
            [identifier: identifier, status: 'success', previously_completed: true, metapipeline_version: completed.metapipeline_version]
        })
        .toList()
        .subscribe { results ->
            log.info "Patient/sample outcomes: ${results}"
            if (results.any { it.status != 'success' }) {
                log.warn 'Some patient/sample workflows were unsuccessful or could not be verified; see workflow-status reports.'
            }
        }

    workflow.onComplete = {
        WorkflowFinalizer.completeWorkflow(workflow, params);
    }
}
