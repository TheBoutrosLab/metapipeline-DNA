/*
* Main entrypoint for the convert-BAM2FASTQ workflow module
*
* This module is implemented in a ways that each process takes a tuple as input includes the
* patient, sample, state, and also output these values in a tuple. The reason is that we
* need to know the state information in call-gSNP and call-sSNV. Nextflow's channel isn't
* too smart, as samples may mix with the wrong labels otherwise.
*    
* params:
*   params.input_csv (String): The path to the input csv file.
*
* output:
*   A tuple of five elements, patient, sample, state, and the input_csv file for align-DNA 
*/

include { call_convert_BAM2FASTQ } from './call_convert_BAM2FASTQ'
include { extract_read_groups } from './extract_read_groups'
include { create_YAML_convert_BAM2FASTQ } from './create_YAML_BAM2FASTQ'
include { mark_pipeline_complete } from '../pipeline_status'
include { identify_convert_bam2fastq_outputs } from './identify_outputs'
include { record_pipeline_completion; pipeline_restored; complete_restored_pipeline } from '../completion'

workflow convert_BAM2FASTQ {
    main:
        def this_pipeline = 'convert-BAM2FASTQ'
        if (pipeline_restored(this_pipeline)) {
            // Completed by an earlier run: use its published outputs
            Channel.of('done')
                .map{ signal -> complete_restored_pipeline(this_pipeline) }
                .set{ bam2fastq_sample_data_updated }
        } else {
            List samples = [];
            params.sample_data.each { s, s_data ->
                samples << ['patient': s_data.patient, 'sample': s, 'state': s_data.state, 'bam': s_data.original_data.path, 'type': s_data.original_data.type]
            }

            ich = Channel.fromList(samples)
                .map{ tuple(it.patient, it.sample, it.state, file(it.bam), it.type) }

            extract_read_groups(ich.map{ patient, sample, state, bam, input_type -> tuple(patient, sample, state, bam) })
            create_YAML_convert_BAM2FASTQ(ich)
            call_convert_BAM2FASTQ(create_YAML_convert_BAM2FASTQ.out.convert_bam2fastq_yaml)

            data_ch = call_convert_BAM2FASTQ.out[0].map { [it[1], it] } // [sample, pipeline_out_data]
                .join(extract_read_groups.out[0].map { [it[1], it] }) // [sample, pipeline_out_data, extract_rg_data]
                .map { tuple(it[1][0], it[1][1], it[1][2], it[2][3], it[1][4]) } // [patient, sample, state, rg_csv, output dir]

            identify_convert_bam2fastq_outputs(data_ch)

            identify_convert_bam2fastq_outputs.out.och_bam2fastq_outputs_identified
                .mix( call_convert_BAM2FASTQ.out.published.flatten() )
                .collect()
                .map{
                    record_pipeline_completion(this_pipeline, it, false);
                    mark_pipeline_complete(this_pipeline);
                    return 'done'
                }
                .set{ bam2fastq_sample_data_updated }
        }

    emit:
        bam2fastq_sample_data_updated = bam2fastq_sample_data_updated
}
