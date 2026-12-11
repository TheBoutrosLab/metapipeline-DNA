/*
    Main entry point for calling call-sSNV pipeline
*/
include { create_YAML_call_sSNV } from "${moduleDir}/create_YAML_call_sSNV"
include { run_call_sSNV } from "${moduleDir}/run_call_sSNV"
include { mark_pipeline_complete; mark_pipeline_exit_code } from "../pipeline_status"
include { identify_call_ssnv_outputs } from './identify_outputs'
include { record_pipeline_completion; pipeline_restored; complete_restored_pipeline } from '../completion'

/*
* Main workflow for calling the call-sSNV pipeline
*
* Input:
*   Input is a channel containing the samples split by type
*/
workflow call_sSNV {
    take:
        modification_signal
    main:
        def this_pipeline = 'call-sSNV'
        if (pipeline_restored(this_pipeline)) {
            // Completed by an earlier run: use its published outputs
            modification_signal.until{ signal -> signal == 'done' }.ifEmpty('done')
                .map{ signal -> complete_restored_pipeline(this_pipeline) }
                .set{ completion_signal }
        } else if (!params.call_sSNV.is_pipeline_enabled) {
            modification_signal.until{ it == 'done' }.ifEmpty('done')
                .map{ it ->
                    if (params.call_SRC.is_pipeline_enabled) {
                        params.sample_data.each { s, s_data ->
                            s_data['original_src_data'].each { src_data ->
                                if (src_data['src_input_type'] == 'SNV') {
                                    s_data[this_pipeline][src_data['algorithm']] = src_data['path'];
                                }
                            };
                        };
                    } else {
                        def tools_to_move = ['Mutect2', 'DeepSomatic', 'MuSE', 'SomaticSniper', 'Strelka2', 'BCFtools-Intersect'];
                        params.sample_data.each { s, s_data ->
                            if (!(s_data["original_data"] instanceof Map)) {
                                return;
                            }
                            s_data["original_data"].getOrDefault("VCF", []).each { vcf_data ->
                                if (tools_to_move.contains(vcf_data['tool'])) {
                                    s_data[this_pipeline][vcf_data['tool']] = vcf_data['vcf_path'];
                                }
                            }
                        };
                        System.out.println(params.sample_data);
                    }
                    sleep(5000);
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
                        samples.add([
                            'patient': s_data['patient'],
                            'sample': s,
                            'state': s_data['state'],
                            'bam': s_data['recalibrate-BAM']['BAM'],
                            'sample_alone_contamination': params.use_contamination_tables ? s_data['recalibrate-BAM']['sample_alone_contamination'] : 'NO_TABLE.table',
                            'matched_normal_contamination': params.use_contamination_tables ? s_data['recalibrate-BAM']['matched_normal_contamination'] : 'NO_TABLE.table'
                        ]);
                    };
                    return samples
                }
                .flatten()
                .reduce(['normal': [] as Set, 'tumor': [] as Set]) { a, b ->
                    a[b.state] += b;
                    return a
                }
                .set{ ich }

            ich.map{ it -> it.normal }.flatten().unique{ [it.patient, it.sample, it.state] }.set{ input_ch_normal }
            ich.map{ it -> it.tumor }.flatten().unique{ [it.patient, it.sample, it.state] }.set{ input_ch_tumor }

            input_ch_create_ssnv_yaml = Channel.empty()

            // Handle input generation for normal-only Mutect2 if requested
            if (params.ssnv_run_normal_only_mutect2) {
                input_ch_normal
                    .map{[
                        ['param_force_normal_only': true, 'param_force_tumor_only': false, 'param_single_sample_type': 'normal'],
                        it['sample'],
                        [[it['sample'], file(it['bam']).toRealPath(), 'NO_TABLE.table']],
                        [['NO_ID', 'NO_BAM.bam', 'NO_TABLE.table']],
                        ['mutect2']
                    ]}
                    .set{ input_ch_normal_only }

                input_ch_create_ssnv_yaml
                    .mix( input_ch_normal_only )
                    .set{ input_ch_create_ssnv_yaml }
            }

            // Handle input generation to run of tumor samples in tumor-only mode if requested
            if (params.ssnv_run_all_tumor_only && params.sample_mode != 'single') {
                input_ch_tumor
                    .map{[
                        ['param_force_normal_only': false, 'param_force_tumor_only': true, 'param_single_sample_type': 'tumor'],
                        it['sample'],
                        [['NO_ID', 'NO_BAM.bam', 'NO_TABLE.table']],
                        [[it['sample'], file(it['bam']).toRealPath(), it['sample_alone_contamination'] ?: 'NO_TABLE.table']],
                        ['mutect2'] + params.call_sSNV.algorithm.findAll{ it == 'deepsomatic' }.unique()
                    ]}
                    .set{ input_ch_all_tumor_only }

                input_ch_create_ssnv_yaml
                    .mix( input_ch_all_tumor_only )
                    .set{ input_ch_create_ssnv_yaml }
            }

            if (params.sample_mode == 'single') {
                // Only Mutect2 and DeepSomatic support tumor-only calling
                if ('mutect2' in params.call_sSNV.algorithm || 'deepsomatic' in params.call_sSNV.algorithm) {
                    input_ch_tumor
                        .map{[
                            ['param_force_normal_only': false, 'param_force_tumor_only': false, 'param_single_sample_type': 'tumor'],
                            it['sample'],
                            [['NO_ID', 'NO_BAM.bam', 'NO_TABLE.table']],
                            [[it['sample'], file(it['bam']).toRealPath(), it['sample_alone_contamination'] ?: 'NO_TABLE.table']],
                            params.call_sSNV.algorithm.findAll{ it == 'mutect2' || it == 'deepsomatic' }.unique()
                        ]}
                        .set{ input_ch_tumor_only }
                } else {
                    Channel.empty().set{ input_ch_tumor_only }
                }

                input_ch_create_ssnv_yaml
                    .mix( input_ch_tumor_only )
                    .set{ input_ch_create_ssnv_yaml }
            } else {
                // [patient, [normal_ID,normal_BAM], [tumor_ID,tumor_BAM]]
                input_ch_normal.combine(input_ch_tumor).map{ it ->
                    ['normal': it[0], 'tumor': it[1]]
                }.map{ it ->
                    [
                        ['param_force_normal_only': false, 'param_force_tumor_only': false, 'param_single_sample_type': null],
                        params.patient,
                        [[it['normal']['sample'], file(it['normal']['bam']).toRealPath(), 'NO_TABLE.table']],
                        [
                            it['tumor']['sample'],
                            file(it['tumor']['bam']).toRealPath(),
                            it['tumor']['matched_normal_contamination'] ?: it['tumor']['sample_alone_contamination'] ?: 'NO_TABLE.table'
                        ]
                    ]
                }.groupTuple(by: [0,1,2])
                .set{ input_ch_create_ssnv_yaml_multisample }

                input_ch_normal.combine(input_ch_tumor).map{ it ->
                    ['normal': it[0], 'tumor': it[1]]
                }.map{ it ->
                    [
                        ['param_force_normal_only': false, 'param_force_tumor_only': false, 'param_single_sample_type': null],
                        it['tumor']['sample'],
                        [[it['normal']['sample'], file(it['normal']['bam']).toRealPath(), 'NO_TABLE.table']],
                        [[
                            it['tumor']['sample'],
                            file(it['tumor']['bam']).toRealPath(),
                            it['tumor']['matched_normal_contamination'] ?: it['tumor']['sample_alone_contamination'] ?: 'NO_TABLE.table'
                        ]]
                    ]
                }.set{ input_ch_create_ssnv_yaml_pairedsample }

                requested_ssnv_algorithms = params.call_sSNV.algorithm.unique(false)

                if ( params.sample_mode == 'multi' &&
                    'mutect2' in requested_ssnv_algorithms &&
                    (params.normal_sample_count > 1 || params.tumor_sample_count > 1) ) {
                    input_ch_create_ssnv_yaml = input_ch_create_ssnv_yaml_multisample
                        .combine( Channel.of( ['mutect2'] ) )
                        .mix( input_ch_create_ssnv_yaml )

                    // With multiple algorithms requested, run Mutect2 twice (in multi and paired mode)
                    // to include Mutect2 in intersection results
                    if (requested_ssnv_algorithms.size() == 1) {
                        requested_ssnv_algorithms.removeAll{ it == 'mutect2' }
                    }
                }

                if ( !requested_ssnv_algorithms.isEmpty() ) {
                    input_ch_create_ssnv_yaml = input_ch_create_ssnv_yaml_pairedsample
                        .combine( Channel.of( [requested_ssnv_algorithms] ) )
                        .mix( input_ch_create_ssnv_yaml )
                }
            }

            create_YAML_call_sSNV(input_ch_create_ssnv_yaml)

            run_call_sSNV(create_YAML_call_sSNV.out)

            identify_call_ssnv_outputs(
                modification_signal.until{ it == 'done' }
                    .mix(
                        run_call_sSNV.out.identify_call_ssnv_out
                            .filter{ raw_output -> raw_output[3] } // Don't identify outputs from forced tumor-only mode
                            .map{ raw_output -> raw_output[0..2] }
                    )
            )

            run_call_sSNV.out.complete
                .mix( identify_call_ssnv_outputs.out.och_call_ssnv_identified )
                .mix( pipeline_predecessor_complete )
                .collect()
                .map{ it ->
                    mark_pipeline_complete(this_pipeline);
                    return 'done';
                }
                .mix(
                    run_call_sSNV.out.exit_code
                        .map{ it -> (it as Integer) }
                        .sum()
                        .map { exit_code ->
                            mark_pipeline_exit_code(this_pipeline, exit_code);
                            return 'done';
                        }
                )
                .mix( run_call_sSNV.out.published.flatten() )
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
