include { combine_input_with_params; generate_weblog_args } from '../common.nf'
include { pipeline_restored } from '../completion'
/*
* Call the recalibrate-BAM pipeline
*
* Input:
*   A tuple that contains 4 items:
*     @param states_to_delete (List): List of states to delete.
      @param sample_id_for_recalibrate (String): Sample ID.
*     @param sample_states (Map): Map of sample IDs organized by state.
*     @param input_yaml (file): The input YAML file for recalibrate-BAM pipeline.
*
* Output:
*   @return A Map...
*/
process run_recalibrate_BAM {
    cpus params.recalibrate_BAM.subworkflow_cpus

    publishDir path: "${params.metapipeline_log_output_dir}/process-log",
        mode: "copy",
        pattern: ".command.*",
        saveAs: { "${task.process.replace(':', '/')}-${sample_id_for_recalibrate}/log${file(it).getName()}" },
        failOnError: false

    publishDir "${params.output_dir}/output",
        mode: "copy",
        pattern: "recalibrate-BAM-*/*",
        failOnError: false

    input:
        tuple(
            val(states_to_delete),
            val(sample_id_for_recalibrate),
            val(sample_states),
            path(input_yaml),
            val(completion_signal)
        )

    output:
        // task.workDir is available when outputs are collected, after script rendering.
        tuple val(sample_states), path(output_directory), path(qc_directory), val({ manifest_context + [task_work_dir: task.workDir.toString()] }), path(resolved_params_json), emit: identify_recalibrate_bam_out
        path "recalibrate-BAM-*/*", emit: published
        path ".command.*"

    script:
    output_directory = "recalibrate-BAM-*/${sample_id_for_recalibrate}/GATK-*/output"
    qc_directory = "recalibrate-BAM-*/${sample_id_for_recalibrate}/GATK-*/QC/contamination_qc/run_CalculateContamination_GATK"
    resolved_params_json = "recalibrate-BAM-*/${sample_id_for_recalibrate}/log-recalibrate-BAM-*/nextflow-log/params.json"
    manifest_context = [
        publish_root: "${params.output_dir}/output".toString(),
        run_id: params.task_hash,
        workflow_identifier: (params.sample_mode == 'single' ? sample_id_for_recalibrate : params.patient)
    ]
    String params_to_dump = combine_input_with_params(params.recalibrate_BAM.metapipeline_arg_map, new File(input_yaml.toRealPath().toString()))
    String weblog_args = generate_weblog_args()
    // Restored align-DNA BAMs are the published copies; removing those is left
    // to output finalization.
    delete_input_bams = pipeline_restored('align-DNA') ? false : params.enable_input_deletion_recalibrate_bam
    """
    set -euo pipefail

    WORK_DIR=${params.work_dir}/work-recalibrate-BAM-${sample_id_for_recalibrate}
    mkdir \$WORK_DIR && chmod 2777 \$WORK_DIR

    printf "${params_to_dump}" > combined_recalibrate_bam_params.yaml

    nextflow run \
        ${moduleDir}/../../external/pipeline-recalibrate-BAM/main.nf \
        -params-file combined_recalibrate_bam_params.yaml \
        --work_dir \$WORK_DIR \
        --metapipeline_final_output_dir "${params.output_dir}/output/align-DNA-*/*/${params.primary_aligner}-*/output" \
        --metapipeline_delete_input_bams ${delete_input_bams} \
        --output_dir \$(pwd) \
        --dataset_id ${params.project_id} \
        -profile "${params.containerization_system}" \
        -c ${moduleDir}/default.config ${weblog_args}

    rm -r \$WORK_DIR
    """
}
