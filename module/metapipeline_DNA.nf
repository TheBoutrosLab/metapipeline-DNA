
include { convert_BAM2FASTQ } from "${moduleDir}/convert_BAM2FASTQ/workflow"
include { align_DNA } from "${moduleDir}/align_DNA/workflow"
include { recalibrate_BAM } from "${moduleDir}/recalibrate_BAM/workflow"
include { calculate_targeted_coverage } from "${moduleDir}/calculate_targeted_coverage/workflow"
include { generate_SQC_BAM } from "${moduleDir}/generate_SQC_BAM/workflow"
include { call_gSNP } from "${moduleDir}/call_gSNP/workflow"
include { call_sSNV } from "${moduleDir}/call_sSNV/workflow"
include { call_mtSNV } from "${moduleDir}/call_mtSNV/workflow"
include { call_gSV } from "${moduleDir}/call_gSV/workflow"
include { call_sSV } from "${moduleDir}/call_sSV/workflow"
include { call_sCNA } from "${moduleDir}/call_sCNA/workflow"
include { call_SRC } from "${moduleDir}/call_SRC/workflow"
include { stable_lift } from "${moduleDir}/StableLift/workflow"
include { annotate_VCF } from "${moduleDir}/annotate_VCF/workflow"
include { call_GeneticAncestry } from "${moduleDir}/call_GeneticAncestry/workflow"
include { calculate_mtDNA_CopyNumber } from "${moduleDir}/calculate_mtDNA_CopyNumber/workflow"
include { create_directory; mark_pipeline_complete; write_expected_pipeline_statuses } from "${moduleDir}/pipeline_status"
include { write_output_manifest } from "${moduleDir}/write_output_manifest"
include { capture_pipeline_identities; prepare_restored_pipelines } from "${moduleDir}/completion"

workflow {
    // Create a status directory to track when pipelines complete
    create_directory(params.pipeline_status_directory)

    // Create a directory to track pipeline exit codes
    create_directory(params.pipeline_exit_status_directory)
    write_expected_pipeline_statuses()

    // Capture what each pipeline's result depends on before any pipeline runs
    // and modifies its parameters; completion records are written from this.
    capture_pipeline_identities()

    // Decide which completed pipelines are restored instead of run, and discard
    // the completion records of the pipelines that are about to run.
    prepare_restored_pipelines()

    Channel.of('done').set{ bam2fastq_modification_complete }

    // If BAM input and performing realignment, call convert_BAM2FASTQ
    if ( params.input_type == 'BAM' ) {
        if ( !params.override_realignment ) {
            convert_BAM2FASTQ()

            bam2fastq_modification_complete.mix(convert_BAM2FASTQ.out.bam2fastq_sample_data_updated)
                .collect()
                .map{ 'done' }
                .set{ bam2fastq_modification_complete }
        }
    }

    bam2fastq_modification_complete
        .map{ mark_pipeline_complete('convert-BAM2FASTQ'); return 'done' }
        .set{ align_dna_modification_signal }

    align_DNA(align_dna_modification_signal)

    calculate_targeted_coverage(align_DNA.out.alignment_sample_data_updated)

    recalibrate_BAM(calculate_targeted_coverage.out.completion_signal)


    /**
    *   BAM output manifest collection
    */
    // Collect every child invocation, including distinct paired-run normal
    // copies. toList also emits [] when both stages are skipped.
    manifest_entries = align_DNA.out.manifest_entries
        .mix(recalibrate_BAM.out.manifest_entries)
        .toList()

    write_output_manifest(manifest_entries)


    /**
    *   Direct pipeline calls
    */
    generate_SQC_BAM(recalibrate_BAM.out.recalibrate_sample_data_updated)

    if (params.call_mtSNV.is_pipeline_enabled) {
        call_mtSNV(recalibrate_BAM.out.recalibrate_sample_data_updated)
    }

    call_gSNP(recalibrate_BAM.out.recalibrate_sample_data_updated)
    call_sSV(recalibrate_BAM.out.recalibrate_sample_data_updated)
    call_gSV(recalibrate_BAM.out.recalibrate_sample_data_updated)
    call_sSNV(recalibrate_BAM.out.recalibrate_sample_data_updated)
    call_sCNA(recalibrate_BAM.out.recalibrate_sample_data_updated)


    /**
    *   Call-SRC
    */
    call_sSNV.out.completion_signal.mix(call_sCNA.out.completion_signal)
        .collect()
        .map{ 'done' }
        .set{ src_ready }

    if (params.call_SRC.is_pipeline_enabled) {
        call_SRC(src_ready)
    }


    /**
    *   StableLift
    */
    call_sSNV.out.completion_signal
        .mix(call_gSV.out.completion_signal)
        .mix(call_sSV.out.completion_signal)
        .mix(call_gSNP.out.completion_signal)
        .collect()
        .map{ 'done' }
        .set{ stablelift_ready }

    if (params.StableLift.is_pipeline_enabled) {
        stable_lift(stablelift_ready)
    }

    /**
    *   Annotate-VCF
    */
    call_gSNP.out.completion_signal
        .mix(call_sSNV.out.completion_signal)
        .collect()
        .map{ 'done' }
        .set{ annotate_vcf_ready }

    if (params.annotate_VCF.is_pipeline_enabled) {
        annotate_VCF(annotate_vcf_ready)
    }

    /**
    *   Call-GeneticAncestry
    */
    call_gSNP.out.completion_signal
        .collect()
        .map{ 'done' }
        .set{ call_geneticancestry_ready }

    if (params.call_GeneticAncestry.is_pipeline_enabled) {
        call_GeneticAncestry(call_geneticancestry_ready)
    }

    /**
    *   Calculate-mtDNA-CopyNumber
    */
    generate_SQC_BAM.out.completion_signal
        .collect()
        .map{ 'done' }
        .set{ calculate_mtdna_copynumber_ready }

    if (params.calculate_mtDNA_CopyNumber.is_pipeline_enabled) {
        calculate_mtDNA_CopyNumber(calculate_mtdna_copynumber_ready)
    }
}
