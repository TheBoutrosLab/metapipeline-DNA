/*
    Main entry point for calling StableLift pipeline
*/
include { create_YAML_StableLift } from "${moduleDir}/create_YAML_StableLift"
include { run_StableLift } from "${moduleDir}/run_StableLift"
include { mark_pipeline_complete; mark_pipeline_exit_code } from "../pipeline_status"
include { record_pipeline_completion; pipeline_restored; complete_restored_pipeline } from '../completion'

/*
* Main workflow for calling the StableLift pipeline
*
* Input:
*   Input is a channel containing the samples split by type
*/
workflow stable_lift {
    take:
        modification_signal
    main:
        def this_pipeline = 'StableLift'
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
                        params.StableLift.lift_modes.each { raw_mode ->
                            def mode = raw_mode.replace('StableLift', '');
                            if (!s_data.containsKey("call-${mode}" as String)) {
                                return;
                            }
                            s_data["call-${mode}"].each { tool, data ->
                                if (['DeepVariant', 'BCFtools-Intersect', 'Manta-gSV', 'Manta-sSV'].contains(tool)) {
                                    return;
                                }
                                samples.add([
                                    'mode': mode,
                                    'tool': tool.replace('MuSE', 'Muse2'),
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
                .set{ input_ch_create_stablelift_yaml }

            create_YAML_StableLift(input_ch_create_stablelift_yaml)

            run_StableLift(create_YAML_StableLift.out.stablelift_input)

            run_StableLift.out.complete
                .collect()
                .map{ it ->
                    mark_pipeline_complete(this_pipeline);
                    return 'done';
                }
                .mix(
                    run_StableLift.out.exit_code
                        .map { it -> (it as Integer) }
                        .sum()
                        .map { exit_code ->
                            mark_pipeline_exit_code(this_pipeline, exit_code);
                            return 'done';
                        }
                )
                .mix( run_StableLift.out.published.flatten() )
                .collect()
                .map { it ->
                    record_pipeline_completion(this_pipeline, it);
                    return 'done';
                }
                .set{ completion_signal }
        }
}
