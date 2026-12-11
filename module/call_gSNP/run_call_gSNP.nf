include { combine_input_with_params; generate_graceful_error_controller; generate_weblog_args } from '../common.nf'
/*
* Call the call-gSNP pipeline
*
* Input:
*   A tuple containing:
      @param sample_id_for_call_gsnp (String): Sample ID.
*     @param sample_ids_for_call_gsnp (List): Sample IDs included in this run.
*     @param input_yaml (file): The input YAML file for call-gSNP pipeline.
*
* Output:
*   @return A Map...
*/
process run_call_gSNP {
    cpus params.call_gSNP.subworkflow_cpus

    label 'graceful_failure'

    publishDir path: "${params.metapipeline_log_output_dir}/process-log",
        mode: "copy",
        pattern: ".command.*",
        saveAs: { "${task.process.replace(':', '/')}-${sample_id_for_call_gsnp}/log${file(it).getName()}" },
        failOnError: false

    publishDir "${params.output_dir}/output",
        mode: "copy",
        pattern: "call-gSNP-*/*",
        failOnError: false

    input:
        tuple(
            val(sample_id_for_call_gsnp),
            val(sample_ids_for_call_gsnp),
            path(input_yaml)
        )

    output:
        tuple val(sample_id_for_call_gsnp), val(sample_ids_for_call_gsnp), path(output_directory), emit: identify_call_gsnp_out, optional: true
        path "call-gSNP-*/*", emit: published, optional: true
        path ".command.*"
        val('done'), emit: complete
        env('EXIT_CODE'), emit: exit_code

    script:
    output_directory = "call-gSNP-*/${sample_id_for_call_gsnp}"
    String params_to_dump = combine_input_with_params(params.call_gSNP.metapipeline_arg_map, new File(input_yaml.toRealPath().toString()))
    String setup_commands = generate_graceful_error_controller(task.ext)
    String weblog_args = generate_weblog_args()
    """
    set -euo pipefail

    WORK_DIR=${params.work_dir}/work-call-gSNP-${sample_id_for_call_gsnp}
    mkdir \$WORK_DIR && chmod 2777 \$WORK_DIR

    printf "${params_to_dump}" > combined_call_gsnp_params.yaml

    ${setup_commands}
    \$DISABLE_FAIL

    nextflow run \
        ${moduleDir}/../../external/pipeline-call-gSNP/main.nf \
        -params-file combined_call_gsnp_params.yaml \
        --work_dir \$WORK_DIR \
        --output_dir \$(pwd) \
        --dataset_id ${params.project_id} \
        -profile "${params.containerization_system}" \
        -c ${moduleDir}/default.config ${weblog_args}

    capture_exit_code
    \$ENABLE_FAIL

    rm -r \$WORK_DIR
    """
}
