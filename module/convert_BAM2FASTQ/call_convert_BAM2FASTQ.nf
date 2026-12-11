include { combine_input_with_params; generate_weblog_args } from '../common.nf'

/*
    Process to call the convert-BAM2FASTQ pipeline.
*/
process call_convert_BAM2FASTQ {
    cpus params.convert_BAM2FASTQ.subworkflow_cpus
    
    publishDir "${params.output_dir}/output",
        mode: 'copy',
        pattern: 'convert-BAM2FASTQ-*/*',
        failOnError: false

    publishDir path: "${params.metapipeline_log_output_dir}/process-log",
        mode: "copy",
        pattern: ".command.*",
        saveAs: { "${task.process.replace(':', '/')}-${sample}/log${file(it).getName()}" },
        failOnError: false

    input:
        tuple(
            val(patient),
            val(sample),
            val(state),
            path(input_yaml)
        )

    output:
        tuple(
            val(patient),
            val(sample),
            val(state),
            path("convert-BAM2FASTQ-*/*/*/output/*/*.fastq.gz"),
            path(output_directory)
        )
        path "convert-BAM2FASTQ-*/*", emit: published
        path ".command.*"

    script:
    output_directory = "convert-BAM2FASTQ-*/${sample}/SAMtools-*/output"
    String params_to_dump = combine_input_with_params(params.convert_BAM2FASTQ.metapipeline_arg_map, new File(input_yaml.toRealPath().toString()))
    String weblog_args = generate_weblog_args()
    """
    set -euo pipefail

    printf "${params_to_dump}" > combined_bam2fastq_params.yaml

    WORK_DIR=${params.work_dir}/work-bam2fastq-${sample}
    mkdir \$WORK_DIR && chmod 2777 \$WORK_DIR
    nextflow run \
        ${moduleDir}/../../external/pipeline-convert-BAM2FASTQ/main.nf \
        -params-file combined_bam2fastq_params.yaml \
        --output_dir \$(pwd) \
        --dataset_id ${params.project_id} \
        -profile "${params.containerization_system}" \
        --work_dir \$WORK_DIR \
        -c ${moduleDir}/default.config ${weblog_args}

    rm -r \$WORK_DIR
    """
}
