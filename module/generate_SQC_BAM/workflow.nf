/*
    Main entry point for generating BAM SQC
*/
include { create_YAML_generate_SQC_BAM } from "${moduleDir}/create_YAML_generate_SQC_BAM"
include { run_generate_SQC_BAM } from "${moduleDir}/run_generate_SQC_BAM"
include { mark_pipeline_complete; mark_pipeline_exit_code } from "../pipeline_status"
include { identify_generate_sqc_bam_outputs } from "./identify_outputs"
include { record_pipeline_completion; pipeline_restored; complete_restored_pipeline } from '../completion'

/*
* Main workflow for generating BAM SQC
*
* Input:
*   Input is a channel containing the samples split by type
*/
workflow generate_SQC_BAM {
    take:
        modification_signal
    main:
        def this_pipeline = 'generate-SQC-BAM'
        if (pipeline_restored(this_pipeline)) {
            // Completed by an earlier run: use its published outputs
            modification_signal.until{ signal -> signal == 'done' }.ifEmpty('done')
                .map{ signal -> complete_restored_pipeline(this_pipeline) }
                .set{ completion_signal }
        } else if (!params.generate_SQC_BAM.is_pipeline_enabled) {
            modification_signal.until{ it == 'done' }.ifEmpty('done')
                .map{ it ->
                    mark_pipeline_complete(this_pipeline);
                    mark_pipeline_exit_code(this_pipeline, 0);
                    return 'done';
                }
                .set{ completion_signal }
        } else {
            // Watch for pipeline ordering
            Channel.watchPath( "${params.pipeline_status_directory}/*.ready" )
                .until{ it -> it.name == "${this_pipeline}.ready" }
                .ifEmpty('done')
                .collect()
                .map{ 'done' }
                .set{ pipeline_predecessor_complete }

            // Extract inputs from data structure
            modification_signal.until{ it == 'done' }.ifEmpty('done')
                .mix(pipeline_predecessor_complete)
                .collect()
                .map{ it ->
                    def samples = [];
                    params.sample_data.each { s, s_data ->
                        samples.add(['patient': s_data['patient'], 'sample': s, 'state': s_data['state'], 'bam': s_data['recalibrate-BAM']['BAM']]);
                    };
                    return samples
                }
                .flatten()
                .reduce(['normal': [] as Set, 'tumor': [] as Set]) { a, b ->
                    a[b.state] += b;
                    return a
                }
                .set{ ich }

            create_YAML_generate_SQC_BAM(ich)

            run_generate_SQC_BAM(create_YAML_generate_SQC_BAM.out)

            identify_generate_sqc_bam_outputs(
                modification_signal.until{ it == 'done' }
                    .mix( run_generate_SQC_BAM.out.identify_generate_sqc_bam_out )
            )

            run_generate_SQC_BAM.out.complete
                .mix( identify_generate_sqc_bam_outputs.out.och_generate_sqc_bam_identified )
                .mix( pipeline_predecessor_complete )
                .collect()
                .map{ it ->
                    mark_pipeline_complete(this_pipeline);
                    return 'done';
                }
                .mix(
                    run_generate_SQC_BAM.out.exit_code
                        .map{ it -> (it as Integer) }
                        .sum()
                        .map { exit_code ->
                            mark_pipeline_exit_code(this_pipeline, exit_code);
                            return 'done';
                        }
                )
                .mix( run_generate_SQC_BAM.out.published.flatten() )
                .collect()
                .map { it ->
                    record_pipeline_completion(this_pipeline, it);
                    return 'done';
                }
                .set{ completion_signal }
        }

    emit:
        completion_signal = completion_signal
}
