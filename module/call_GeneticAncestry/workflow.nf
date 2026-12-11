/*
    Main entry point for annotating variants
*/
include { create_YAML_call_GeneticAncestry } from "${moduleDir}/create_YAML_call_GeneticAncestry"
include { run_call_GeneticAncestry } from "${moduleDir}/run_call_GeneticAncestry"
include { mark_pipeline_complete; mark_pipeline_exit_code } from "../pipeline_status"
include { record_pipeline_completion; pipeline_restored; complete_restored_pipeline } from '../completion'

/*
*   Main workflow for annotating variants
*/
workflow call_GeneticAncestry {
    take:
        modification_signal
    main:
        def this_pipeline = 'call-GeneticAncestry'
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
                        if (!s_data.containsKey("call-gSNP")) {
                            return;
                        }
                        s_data["call-gSNP"].each { tool, data ->
                            samples.add([
                                'tool': tool,
                                'path': data,
                                'sample': s,
                                'patient': s_data['patient']
                            ]);
                        };
                    };
                    return samples;
                }
                .flatten()
                .set{ input_ch_create_call_geneticancestry_yaml }

            create_YAML_call_GeneticAncestry(input_ch_create_call_geneticancestry_yaml)

            run_call_GeneticAncestry(create_YAML_call_GeneticAncestry.out.call_geneticancestry_input)

            run_call_GeneticAncestry.out.complete
                .collect()
                .map{ it ->
                    mark_pipeline_complete(this_pipeline);
                    return 'done';
                }
                .mix(
                    run_call_GeneticAncestry.out.exit_code
                        .map{ it -> (it as Integer) }
                        .sum()
                        .map { exit_code ->
                            mark_pipeline_exit_code(this_pipeline, exit_code);
                            return 'done';
                        }
                )
                .mix( run_call_GeneticAncestry.out.published.flatten() )
                .collect()
                .map { it ->
                    record_pipeline_completion(this_pipeline, it);
                    return 'done';
                }
                .set{ completion_signal }
        }
}
