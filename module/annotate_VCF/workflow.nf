/*
    Main entry point for annotating variants
*/
include { create_YAML_annotate_VCF } from "${moduleDir}/create_YAML_annotate_VCF"
include { run_annotate_VCF } from "${moduleDir}/run_annotate_VCF"
include { mark_pipeline_complete; mark_pipeline_exit_code } from "../pipeline_status"
include { record_pipeline_completion; pipeline_restored; complete_restored_pipeline } from '../completion'

/*
*   Main workflow for annotating variants
*/
workflow annotate_VCF {
    take:
        modification_signal
    main:
        def this_pipeline = 'annotate-VCF'
        if (pipeline_restored(this_pipeline)) {
            // Completed by an earlier run: use its published outputs
            modification_signal.until{ signal -> signal == 'done' }.ifEmpty('done')
                .map{ signal -> complete_restored_pipeline(this_pipeline) }
                .set{ completion_signal }
        } else {
            // Extract inputs from data structure
            modification_signal.until{ it == 'done' }.ifEmpty('done')
                .collect()
                .map{ it ->
                    def samples = [];
                    params.sample_data.each { s, s_data ->
                        params.annotate_VCF.pipelines_to_annotate.each { raw_mode ->
                            def mode = raw_mode.replace('annotate-', '');
                            if (!s_data.containsKey("call-${mode}" as String)) {
                                return;
                            }
                            s_data["call-${mode}"].each { tool, data ->
                                if (['DeepVariant', 'DeepSomatic'].contains(tool)) {
                                    // DeepVariant and DeepSomatic variants cause errors with annotation
                                    // so skip them until post-processing to fix annotation for their variant calls
                                    return;
                                }
                                samples.add([
                                    'mode': mode,
                                    'tool': tool,
                                    'path': data,
                                    'sample': s,
                                    'patient': s_data['patient']
                                ]);
                            };
                        };
                    };
                    return samples;
                }
                .flatten()
                .set{ input_ch_create_annotate_vcf_yaml }

            create_YAML_annotate_VCF(input_ch_create_annotate_vcf_yaml)

            run_annotate_VCF(create_YAML_annotate_VCF.out.annotate_vcf_input)

            run_annotate_VCF.out.complete
                .collect()
                .map{ it ->
                    mark_pipeline_complete(this_pipeline);
                    return 'done';
                }
                .mix(
                    run_annotate_VCF.out.exit_code
                        .map{ it -> (it as Integer) }
                        .sum()
                        .map { exit_code ->
                            mark_pipeline_exit_code(this_pipeline, exit_code);
                            return 'done';
                        }
                )
                .mix( run_annotate_VCF.out.published.flatten() )
                .collect()
                .map { it ->
                    record_pipeline_completion(this_pipeline, it);
                    return 'done';
                }
                .set{ completion_signal }
        }
}
