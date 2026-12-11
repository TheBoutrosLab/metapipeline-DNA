# metapipeline-DNA

[![GitHub release](https://img.shields.io/github/v/release/theboutroslab/metapipeline-DNA)](https://github.com/theboutroslab/metapipeline-DNA/actions/workflows/prepare-release.yaml)

- [metapipeline-DNA](#metapipeline-dna)
  - [Overview](#overview)
  - [How To Run](#how-to-run)
  - [Flow Diagram](#flow-diagram)
  - [Pipeline Steps](#pipeline-steps)
    - [1. convert-BAM2FASTQ](#1-convert-bam2fastq)
    - [2. align-DNA](#2-align-dna)
    - [3. calculate-targeted-coverage](#3-calculate-targeted-coverage)
    - [4. recalibrate-BAM](#4-recalibrate-bam)
    - [5. generate-SQC-BAM](#5-generate-sqc-bam)
    - [6. call-gSNP](#6-call-gsnp)
    - [7. call-sSNV](#7-call-ssnv)
    - [8. call-mtSNV](#8-call-mtsnv)
    - [9. call-gSV](#9-call-gsv)
    - [10. call-sSV](#10-call-ssv)
    - [11. call-sCNA](#11-call-scna)
    - [12. call-SRC](#12-call-src)
    - [13. StableLift](#13-stablelift)
    - [14. annotate-VCF](#14-annotate-vcf)
    - [15. call-GeneticAncestry](#15-call-geneticancestry)
    - [16. calculate-mtDNA-CopyNumber](#16-calculate-mtdna-copynumber)
  - [Configuration](#configuration)
    - [Output finalization](#output-finalization)
    - [WGS global job submission params - UCLAHS-CDS](#uclahs-cds-wgs-global-sample-job-submission-parameters)
    - [Pipeline selection](#pipeline-selection)
    - [Pipeline-specific params](#pipeline-specific-params)
    - [Intervals](#intervals)
    - [Sample modes](#sample-modes)
      - [Single](#single-sample-mode)
      - [Paired](#paired-sample-mode)
      - [Multi](#multi-sample-mode)
      - [Additional sSNV calling](#additional-ssnv-calling)
  - [Inputs](#inputs)
    - [Input BAM](#input-bam)
    - [Input FASTQ](#input-fastq)
    - [Input SRC](#input-src)
    - [Mixed input](#mixed-input)
      - [CNA](#cna-calls-available)
      - [SNV](#snv-calls-available)
    - [Input VCF](#input-vcf)
  - [Outputs](#outputs)
  - [Discussions](#discussions)
  - [Contributors](#contributors)
  - [References](#references)
  - [License](#license)

## Overview

Metapipeline-DNA is a DNA sequencing processing pipeline that accepts sequencing data as input. The data may be in FASTQ format or in aligned format (BAM/CRAM - <u>**BETA FEATURE**</u>), with options for re-alignment with back-conversion to FASTQ format. The FASTQs are aligned to the reference genome and recalibrated with insertion-deletion (INDEL) realignment and base quality score recalibration, followed by quality control steps including targeted coverage calculation and whole genome sequencing (WGS) metrics. Various calling steps are performed to identify germline single-nucleotide polymorphisms (SNPs), somatic single-nucleotide variants (SNVs), mitochondrial SNVs, germline structural variants (SVs), somatic SVs, and somatic copy-number aberrations (CNAs). The processing culminates with subclonal reconstruction (SRC). Additional downstream steps include liftover of variant calls between GRCh37 and GRCh38 with StableLift, variant annotation, genetic ancestry inference, and mitochondrial DNA copy number estimation.

---

## How To Run

**Requirements**: Currently supported Nextflow versions: `25.10.5` (requires Java 17 or later)

1. Create a config file using the [`template`](config/template.config), which takes the input samples along with general parameters, with a section defining the parameters, reference files, and resources configurations for each run and each pipeline. See [configuration](#configuration) for details on available options and configurations.

2. Create an `input.csv` or an `input.yaml` file (following the descriptions [here](#inputs)) to provide input files for each sample. If using an input CSV, add the path to the CSV to the config generated in step 1.


3. Launch the pipeline using:
```Bash
# YAML input
nextflow run \
    /path/to/metapipeline-dna/main.nf \
    -c /path/to/generated/config \
    -profile <docker|apptainer|singularity> \
    -params-file /path/to/generated/input.yaml

# CSV input
nextflow run \
    /path/to/metapipeline-dna/main.nf \
    -c /path/to/generated/config \
    -profile <docker|apptainer|singularity>
```

The `-profile` option selects the containerization system, which is also used by every child pipeline. Options: `docker`, `apptainer`, `singularity`. Without `-profile`, the `standard` profile is used, which is equivalent to `docker`.

**Note**: UCLAHS-CDS users, submit the pipeline using the [submission script](https://github.com/theboutroslab/tool-submit-nf).

> **warning**: A low-resource partition (*e.g* F2 with 2 CPUs and 4GB of memory) is sufficient for the leading job.

---

## Flow Diagram

The general execution of metapipeline-DNA follows these steps, with job submission managed with Slurm:

![submitter](img/submitter.png)

Each worker node performs the following steps:

![metapipeline_dna](img/metapipeline_dna.png)

---

## Pipeline Steps

### 1. convert-BAM2FASTQ
*Optional*: Only run when BAM or CRAM are provided as input and realignment is not overridden.

Aligned data is back-converted to FASTQ using [pipeline-convert-BAM2FASTQ](https://theboutroslab.github.io/pipeline-convert-BAM2FASTQ/).

### 2. align-DNA

FASTQ data is (re)aligned to the genome on a per-sample basis using [pipeline-align-DNA](https://theboutroslab.github.io/pipeline-align-DNA/).

### 3. calculate-targeted-coverage

For targeted or exome sequencing, depth for the target regions is assessed along with off-target coverage enrichment using [pipeline-calculate-targeted-coverage](https://theboutroslab.github.io/pipeline-calculate-targeted-coverage/).

### 4. recalibrate-BAM

The aligned BAM undergoes INDEL realignment and base quality score recalibration using [pipeline-recalibrate-BAM](https://theboutroslab.github.io/pipeline-recalibrate-BAM/).

### 5. generate-SQC-BAM

Quality control is performed on the recalibrated BAM using [pipeline-generate-SQC-BAM](https://theboutroslab.github.io/pipeline-generate-SQC-BAM/).

### 6. call-gSNP

Germline SNPs are called using [pipeline-call-gSNP](https://theboutroslab.github.io/pipeline-call-gSNP/).

### 7. call-sSNV

Somatic SNVs are called using [pipeline-call-sSNV](https://theboutroslab.github.io/pipeline-call-sSNV/).

### 8. call-mtSNV

Mitochondrial SNVs are called using [pipeline-call-mtSNV](https://theboutroslab.github.io/pipeline-call-mtSNV/).

### 9. call-gSV

Germline SVs are called using [pipeline-call-gSV](https://theboutroslab.github.io/pipeline-call-gSV/).

### 10. call-sSV

Somatic SVs are called using [pipeline-call-sSV](https://theboutroslab.github.io/pipeline-call-sSV/).

### 11. call-sCNA

Somatic CNAs are called using [pipeline-call-sCNA](https://theboutroslab.github.io/pipeline-call-sCNA/).

### 12. call-SRC

Subclonal reconstruction is performed using [pipeline-call-SRC](https://theboutroslab.github.io/pipeline-call-SRC/).

### 13. StableLift
*Optional*: Requested with `StableLiftsSNV` and/or `StableLiftgSNP`.

Somatic SNVs and germline SNPs are lifted over between GRCh37 and GRCh38 and filtered on predicted cross-build stability using [pipeline-StableLift](https://theboutroslab.github.io/pipeline-StableLift/).

### 14. annotate-VCF
*Optional*: Requested with `annotate-gSNP` and/or `annotate-sSNV`.

Germline SNPs and somatic SNVs are annotated with SnpEff/SnpSift, GATK Funcotator, and VEP using [pipeline-annotate-VCF](https://theboutroslab.github.io/pipeline-annotate-VCF/).

### 15. call-GeneticAncestry

Genetic ancestry is inferred from the germline SNP calls using [pipeline-call-GeneticAncestry](https://theboutroslab.github.io/pipeline-call-GeneticAncestry/).

### 16. calculate-mtDNA-CopyNumber

Mitochondrial DNA copy number is estimated from the contig-level coverage generated by generate-SQC-BAM using [pipeline-calculate-mtDNA-CopyNumber](https://theboutroslab.github.io/pipeline-calculate-mtDNA-CopyNumber/).

## Configuration

The following parameters are available at the metapipeline level:

| Parameter | Type | Required | Description |
| :---: | :--: | :------: | :---------: |
| `output_dir` | path | yes | Absolute path to directory where output files will be saved |
| `leading_work_dir` | path | yes | Absolute path to **common** working directory (under `/hot` for example for access across all nodes). **Cannot** be `/scratch` or any node-specific directory. |
| `pipeline_work_dir` | path | yes | Absolute path to outputs from each individual pipeline before copying to `output_dir`. Suggested: `/scratch` |
| `project_id` | string | yes | Project identifier used to name the main output directory of the run |
| `save_intermediate_files` | boolean | yes | Whether to save intermediate files. Default: `false` |
| `partition` | string | yes | Partition type for submitting each processing jobs |
| `clusterOptions` | string | yes | Additional `slurm` submission options |
| `executor` | string | no | Executor used to submit each processing job when `uclahs_cds_wgs` is disabled. Default: `slurm` |
| `max_parallel_jobs` | integer | yes | Number of jobs to submit at once. Not applied when `uclahs_cds_wgs` is enabled. Default: 5 |
| `cluster_submission_interval` | integer | yes | Time in minutes to wait between job submissions. Default: 90 |
| `sample_mode` | string | yes | Mode for sample calling. Options: `paired`, `single`, `multi`. No default; the template uses `paired` |
| `requested_pipelines` | list | yes | List of pipelines requested. See [pipeline selection](#pipeline-selection) for options and the default. |
| `use_original_intervals` | boolean | yes | Whether original intervals should be used with pipelines rather than expanded intervals generated by calculate-targeted-coverage. Default: `false` |
| `pipeline_params` | namespace | yes | Namespace containing parameters for each individual pipeline. Parameters for the requested pipelines must be given. |
| `override_realignment` | boolean | yes | Whether to override conversion to FASTQ and realignment when given BAM input. Default: `false` |
| `override_recalibrate_bam` | boolean | yes | Whether to override recalibrate-BAM pipeline when given BAM input. Default: `false` |
| `use_contamination_tables` | boolean | no | Whether to pass available contamination tables to call-sSNV. Default: `true` |
| `primary_aligner` | string | no | Aligner whose BAM is passed to downstream pipelines. Options: `BWA-MEM2`, `BWA-MEM3`, `minibwa`, `HISAT2`. Must be one of the configured align-DNA aligners. Defaults to `BWA-MEM2` when selected, otherwise the first configured aligner. |
| `ssnv_run_normal_only_mutect2` | boolean | yes | Whether to also run Mutect2 on each normal sample alone, regardless of `sample_mode`, for example to generate calls for a panel of normals. Default: `false` |
| `ssnv_run_all_tumor_only` | boolean | yes | Whether to also run each tumor sample through Mutect2, and DeepSomatic if requested, in tumor-only mode in `paired` and `multi` modes. Default: `false` |
| `src_snv_tool` | string | yes | Which SNV tool's output to use for SRC. Options: `BCFtools-Intersect`, `Mutect2`, `SomaticSniper`, `Strelka2`, `MuSE`. Default: `BCFtools-Intersect` |
| `src_cna_tool` | string | yes | Which CNA tool's output to use for SRC. Options: `Battenberg`, `FACETS`. Default: `Battenberg` |
| `override_src_precursor_disable` | boolean | yes | Whether to override the automatic disabling of either call-sSNV or call-sCNA when the respective outputs are provided in the input. Default: `false` |
| `src_run_all_combinations` | boolean | yes | **TO-DO**: Whether to run SRC using all combinations of SNV tool and CNA tool. Default: `false` |
| `stablelift_models` | map | yes | Paths to the StableLift models, keyed by liftover direction (`GRCh37ToGRCh38`, `GRCh38ToGRCh37`) and then by caller (`HaplotypeCaller`, `Muse2`, `Mutect2`, `SomaticSniper`, `Strelka2`, `Delly2-gSV`, `Delly2-sSV`). Only validated when StableLift is requested. Default: set in [default.config](config/default.config) |
| `run_downstream_pipelines_serially` | boolean | no | Whether to run pipelines downstream of recalibrate-BAM sequentially. Note: if this option is used in conjunction with `downstream_pipeline_order`, any pipelines with a given ordering will be run sequentially regardless of the value of this parameter. Default: `false` |
| `downstream_pipeline_order` | list | no | List indicating specific order in which to run pipelines downstream of recalibrate-BAM. Options: `generate-SQC-BAM`, `call-gSNP`, `call-gSV`, `call-mtSNV`, `call-sSNV`, `call-sSV`, `call-sCNA`. Default: no order |
| `skip_completed_pipelines` | boolean | yes | Whether to skip patient/sample jobs and pipelines that an earlier run of the same set already completed. See [re-running a set](#re-running-a-set). Default: `false` |
| `skip_completed_any_version` | boolean | yes | Whether to accept completed results from any metapipeline or pipeline version. Only used when `skip_completed_pipelines` is enabled. Default: `false` |
| `force_rerun_pipelines` | list | no | Pipelines to run again even if they completed, along with every pipeline that depends on them. See [re-running a set](#re-running-a-set) for options. Default: `[]` |
| `input_csv` | path | no | Absolute path to input CSV when using CSV input |
| `status_email_address` | string | no | Email address to notify when child pipelines start and complete. Default: `` |
| `ucla_cds` | boolean | no | Whether to apply UCLAHS-CDS cluster checks: `leading_work_dir` must be under `/hot`, and a `pipeline_work_dir` of `/scratch` resolves to the job-specific `/scratch/$SLURM_JOB_ID`. Default: `true` |
| `pipeline_cpus` | integer | no | CPUs available to each processing job. Used for resource allocation when CPUs and memory can't be inferred from an F- or M-series `partition` name. |
| `pipeline_memory` | memory | no | Memory available to each processing job, for example `'64.G'`. Used together with `pipeline_cpus`. |
| `resource_allocation_profile_tag` | string | no | Resource allocation profile tag passed to each pipeline, for example `'f32'`. Pipelines use the tag when available and fall back to `pipeline_cpus` and `pipeline_memory` otherwise. |
| `apptainer_library` / `apptainer_cache` | path | no | Apptainer library and cache directories when using the `apptainer` profile |
| `singularity_library` / `singularity_cache` | path | no | Singularity library and cache directories when using the `singularity` profile |

> [!NOTE]
> **Container image pulling (`ociAutoPull`)**: The `apptainer` and `singularity` profiles enable `ociAutoPull` by default, so Nextflow pulls each OCI image directly. If the library or cache parameter for the selected profile is set (`apptainer_library` or `apptainer_cache` for `apptainer`, `singularity_library` or `singularity_cache` for `singularity`), `ociAutoPull` is disabled. Nextflow then looks for each image in the library directory, then the cache directory, and pulls it only if it is not found in either. These parameters are passed to every child pipeline, so the same behavior applies throughout the run. The `docker` profile is not affected.


### Output finalization

| Parameter | Type | Required | Description |
| :---: | :--: | :------: | :---------: |
| `finalization_cram_recalibrated_bams` | boolean | yes | Convert each generated recalibrate-BAM BAM to CRAM, with a CRAI index and SHA-512 checksum files for both outputs. Default: `true`. |
| `finalization_delete_recalibrated_bams` | boolean | yes | Delete the recalibrated BAM and its index/checksum sidecars in the conversion task after successful conversion, checksum generation, and matching BAM/CRAM flagstats. Set to `false` to retain the BAM alongside the CRAM. Default: `true`. |
| `finalization_delete_alignment_bams` | boolean | yes | Delete generated align-DNA BAMs and their index/checksum sidecars, independently of recalibrated BAM conversion. Default: `true`. |
| `finalization_executor` | string | yes | Executor for conversion and alignment deletion tasks. Default: `slurm`; use `local` for local testing. |
| `finalization_queue` | string | yes | Scheduler partition for finalization tasks. Must be nonempty; no default. The template uses `F72`. |
| `finalization_cluster_options` | string | yes | Additional scheduler options for finalization tasks, configured separately from `clusterOptions`. May be an empty string; no default. The template uses `''`. |
| `finalization_max_conversions` | positive integer | yes | Maximum concurrent conversion tasks per metapipeline run, with one task per recalibrated BAM. No default; the template uses `1`. |
| `finalization_max_alignment_deletions` | positive integer | yes | Maximum concurrent alignment deletion tasks per metapipeline run, with one task per patient/sample workflow. No default; the template uses `1`. |

The defaults above come from [default.config](config/default.config) and the [schema](config/schema.yaml). The [template](config/template.config) also enables all three action flags. Set all three to `false` to disable finalization. The queue, cluster options, and both concurrency limits must still be supplied when finalization is disabled.

For a new BAM, enable conversion when requesting recalibrated BAM deletion. Deletion with conversion disabled is only supported when resuming an existing validated conversion with the same deletion policy. To convert while retaining the recalibrated BAM, enable `finalization_cram_recalibrated_bams` and disable `finalization_delete_recalibrated_bams` from the start.


### Re-running a set

When the same set is submitted again with the same `output_dir` and `project_id`, enable `skip_completed_pipelines` to avoid repeating work that already succeeded. A typical use is re-running a set after one pipeline failed for a few patients. For common cases and how to check what was skipped, see the [guide](docs/completion-detection-guide.md).

What is skipped:
- **Patient/sample jobs.** A job that was verified as successful is not submitted again if its configuration is unchanged and the outputs of all its pipelines are still in place. It is reported as successful in the outcome summary, and its [output finalization](#output-finalization) is picked up again if it had been interrupted.
- **Pipelines within a job.** In a job that is submitted, a pipeline that completed successfully with the same configuration, and whose outputs are still in place, is not run again. Downstream pipelines read its published outputs.

A result counts as completed with the same configuration when the parameters of the pipeline and of every pipeline it depends on, the samples and the options that affect results are all unchanged. Changing an align-DNA parameter, for example, runs everything downstream of it again.

BAMs removed by output finalization are regenerated only when needed. If a job has been finalized and a newly requested pipeline needs the recalibrated BAM, alignment and recalibration run again for that job and the regenerated BAM is finalized as usual, replacing the earlier CRAM. Pipelines that already completed for the job are not run again.

Versions:
- By default a completed result only counts if it came from the same metapipeline version and the same versions of the pipeline and the pipelines it depends on.
- With `skip_completed_any_version`, results under any `metapipeline-DNA-<version>` directory of the same `output_dir` and `project_id` are accepted regardless of version. They are read from where they are and are not copied into the current version's directory.

To run a pipeline again regardless, list it in `force_rerun_pipelines`. Every pipeline that depends on it runs again too. Options: `convert-BAM2FASTQ`, `align-DNA`, `calculate-targeted-coverage`, `recalibrate-BAM`, `generate-SQC-BAM`, `call-gSNP`, `call-sSNV`, `call-mtSNV`, `call-gSV`, `call-sSV`, `call-sCNA`, `call-SRC`, `StableLift`, `annotate-VCF`, `call-GeneticAncestry`, `calculate-mtDNA-CopyNumber`. No patient/sample job is skipped while this list is not empty.

Completion is recorded on every run, whether or not `skip_completed_pipelines` is enabled, so the option can be turned on for a re-run of a set that was first run without it.

Limitations:
- A pipeline is skipped or run as a whole for a patient/sample job. If one tumor of several failed in a pipeline, that pipeline runs again for all of them.
- Input files are compared by path only. If an input file was replaced at the same path, use `force_rerun_pipelines`.
- A skipped pipeline has no process logs in the new log directory; they are in the log directory of the run that completed it.
- Files left behind by a failed attempt are overwritten by the re-run, but leftover files that the re-run does not produce are not removed.
- With `skip_completed_any_version`, the results of one patient can be spread over several version directories, and BAMs left in an older version's directory are not finalized by the new run.
- With `skip_completed_any_version`, a pipeline that completed under the current version but has since lost outputs is run again, even if an older version's directory still holds a complete result for it.
- If a job stopped before writing its output manifest, for example because recalibrate-BAM failed, the align-DNA BAMs it generated are reused by the re-run but are not removed by output finalization.
- Two runs of the same set must not overlap in time.


### UCLAHS-CDS WGS global sample job submission parameters

The following parameters are intended to control the global number and rate of WGS jobs. By default, these parameters are enabled; in the case of non-WGS samples or non-UCLAHS-CDS environment, disable `uclahs_cds_wgs` in the config file params.

| Input Parameter | Type | Required | Description |
| :---: | :--: | :------: | :---------: |
| `uclahs_cds_wgs` | boolean | yes | Whether global job number and submission limits should be applied. Default: `true` |
| `global_rate_limit` | integer | yes | Time in minutes between submission of any WGS jobs. Default: 90 |

When `uclahs_cds_wgs` is enabled, jobs are submitted one at a time with `sbatch`, and `max_parallel_jobs` is not applied. The time between submissions is the larger of `cluster_submission_interval` and `global_rate_limit`.

### Pipeline selection

Pipeline selection is controlled by the `requested_pipelines` parameter. Given the list of requested pipelines, metapipeline-DNA will automatically identify any necessary dependencies and enable them for the run.

Options: `align-DNA`, `recalibrate-BAM`, `calculate-targeted-coverage`, `generate-SQC-BAM`, `call-gSNP`, `call-gSV`, `call-mtSNV`, `call-sSNV`, `call-sSV`, `call-sCNA`, `call-SRC`, `StableLiftsSNV`, `StableLiftgSNP`, `annotate-gSNP`, `annotate-sSNV`, `call-GeneticAncestry`, `calculate-mtDNA-CopyNumber`.

Default: all of the above except `calculate-targeted-coverage`, `StableLiftsSNV`, `StableLiftgSNP`, and `annotate-sSNV`.

Requesting a pipeline also enables the pipelines it depends on:

| Pipeline | Requires |
| :---: | :---: |
| `align-DNA` | `convert-BAM2FASTQ` (BAM/CRAM input only) |
| `recalibrate-BAM`, `calculate-targeted-coverage` | `align-DNA` |
| `generate-SQC-BAM`, `call-gSNP`, `call-sSNV`, `call-mtSNV`, `call-gSV`, `call-sSV`, `call-sCNA` | `recalibrate-BAM` |
| `call-SRC` | `call-sSNV`, `call-sCNA` |
| `StableLiftsSNV`, `annotate-sSNV` | `call-sSNV` |
| `StableLiftgSNP`, `annotate-gSNP`, `call-GeneticAncestry` | `call-gSNP` |
| `calculate-mtDNA-CopyNumber` | `generate-SQC-BAM` |

Pipeline selection follows some default behaviors:

- When given BAM input, the default pipeline selector will perform conversion to FASTQ, re-align the FASTQs, and perform recalibration. This default behavior can be disabled with the `override_realignment` and `override_recalibrate_bam` parameters. With `override_realignment`, the back-conversion to FASTQ and re-alignment will be disabled. With `override_recalibrate_bam`, recalibration of the BAM using recalibrate-BAM will be disabled.
- When multiple aligners are configured, `primary_aligner` selects which aligned BAM is passed downstream. When align-DNA runs, the corresponding `<aligner>-<version>` value is automatically passed to recalibrate-BAM for output provenance. When realignment is skipped, `pipeline_params.recalibrate_BAM.aligner` must describe the original BAM using that format, for example `minibwa-0.4`.
- When SNV or CNA calls are given as inputs, metapipeline-DNA will automatically disable the call-sSNV and call-sCNA pipelines, respectively, and use the given inputs for call-SRC. This behavior can be controlled by `override_src_precursor_disable` to let metapipeline-DNA run the call-sSNV and call-sCNA pipelines to generate inputs for call-SRC using the BAM or FASTQ inputs. **Note**: This option only has an effect in the case of mixed inputs being provided as the call-sSNV and call-sCNA pipelines require sequencing data as inputs.
- When `use_contamination_tables` is enabled, the contamination tables generated by recalibrate-BAM are passed to call-sSNV. If recalibrate-BAM is skipped, the tables given with the BAM/CRAM input are used instead. Tumor-normal calling uses the tumor's matched-normal table, falling back to its sample-alone table; tumor-only calling uses the sample-alone table.

### Pipeline-specific params

Each pipeline has a set of parameters that must be provided. The available parameters for each pipeline are documented in the links in the [steps](#pipeline-steps). Additionally, the default [template.config](config/template.config) contains the default set of parameters that need to be defined for each pipeline. Any additional supported parameters can be added as needed. The following keys are used as the pipeline names in this namespace:

| Pipeline | Key |
| :---: | :---: |
| `convert-BAM2FASTQ` | `convert_BAM2FASTQ` |
| `align-DNA` | `align_DNA` |
| `recalibrate-BAM` | `recalibrate_BAM` |
| `calculate-targeted-coverage` | `calculate_targeted_coverage` |
| `generate-SQC-BAM` | `generate_SQC_BAM` |
| `call-gSNP` | `call_gSNP` |
| `call-sSNV` | `call_sSNV` |
| `call-mtSNV` | `call_mtSNV` |
| `call-gSV` | `call_gSV` |
| `call-sSV` | `call_sSV` |
| `call-sCNA` | `call_sCNA` |
| `call-SRC` | `call_SRC` |
| `StableLift` | `StableLift` |
| `annotate-VCF` | `annotate_VCF` |
| `call-GeneticAncestry` | `call_GeneticAncestry` |
| `calculate-mtDNA-CopyNumber` | `calculate_mtDNA_CopyNumber` |

Each pipeline also defines a set of resources per process to run. These resources can be modified if necessary on a per-process per-pipeline basis by using the `base_resource_update` functionality for the specific pipeline (this functionality is defined in each pipeline's README). For example, to double the base memory of all processes in the call-sSNV pipeline:

```Nextflow
params {
    ...
    pipeline_params {
        ...
        call_sSNV {
            ...
            base_resource_update {
                memory = [
                    [[], 2]
                ]
            }
        }
        ...
    }
}
```

### Intervals

For targeted or exome sequencing, target intervals can be provided in BED format to some of the steps to control processing. The following steps accept intervals:

| Step/pipeline | Parameter name |
| :---: | :---: |
| `call-sSNV` | `intersect_regions` |
| `call-gSNP` | `intervals` |
| `recalibrate-BAM` | `intervals` |
| `calculate-targeted-coverage` | `target_bed` |
| `generate-SQC-BAM` | `intervals_bed` |
| `call-sCNA` | `target_bed` |

When calculate-targeted-coverage runs, the expanded intervals it generates replace the intervals given to call-sSNV, call-gSNP, and recalibrate-BAM, unless `use_original_intervals` is enabled.

For the respective pipeline params, provide the full path to the intervals file in the generated config to make use of the targets. For example:

```Nextflow
params {
    ...
    pipeline_params {
        ...
        call_sSNV {
            ...
            intersect_regions = "/full/path/to/intervals"
            ...
        }
        ...
    }
}
```

### Sample modes

The metapipeline supports running samples in three modes: `single`, `paired`, and `multi`. This is controlled by the `sample_mode` parameter. In `paired` or `multi` sample modes, each patient is expected to have exactly one normal sample and one or more tumor samples.

Given the set of input patients and samples, grouping of samples is controlled based on the run mode as follows:

#### Single sample mode
All samples are processed individually, regardless of patient, as separate jobs.
- Normal samples will go through germline calling (`call-gSNP`, `call-gSV`). Somatic SNV calling with `Mutect2`'s normal-only mode only runs when `ssnv_run_normal_only_mutect2` is enabled.
- Tumor samples will go through germline calling (`call-gSNP`) and tumor-only somatic SNV calling with `Mutect2` and/or `DeepSomatic`, if requested.

#### Paired sample mode
All samples from the same patient are submitted as a single job, with each normal-tumor pair processed separately in the same job.
- Individual samples will go through the `convert-BAM2FASTQ` and `align-DNA` pipelines.
- The normal sample will then be paired with each tumor sample and each pair will go through recalibration and the somatic calling pipelines.
- The normal sample will go through `call-gSV`.

#### Multi sample mode
All samples from the same patient are processed as a single job.
- Individual samples will go through the `convert-BAM2FASTQ` and `align-DNA` pipelines.
- The recalibration and germline SNP calling will then proceed on the entire set of samples together.
- Somatic SNV calling will proceed in two ways:
    1. The normal sample will be paired with each tumor sample and run through the `call-sSNV` pipeline
    2. If `Mutect2` was requested, the entire set of samples will go through multi-sample calling with just `Mutect2` in `call-sSNV`. If `Mutect2` is the only requested tool, it runs only in multi-sample mode.
- The normal sample will be paired with each tumor sample and each pair will go through `call-mtSNV`, `call-sSV`, and `call-sCNA`.
- The normal sample will go through `call-gSV`.

#### Additional sSNV calling
Two options add extra `call-sSNV` runs on top of the calling described for each mode:
- `ssnv_run_normal_only_mutect2`: Each normal sample is also run through `Mutect2` alone, regardless of `sample_mode`, for example to generate calls for a panel of normals.
- `ssnv_run_all_tumor_only`: In `paired` and `multi` modes, each tumor sample is also run through `Mutect2`, and `DeepSomatic` if requested, in tumor-only mode.

Calls from the extra tumor-only runs are saved with the call-sSNV outputs but aren't passed to downstream pipelines such as call-SRC, StableLift, or annotate-VCF.

---

## Inputs

Inputs can be provided in either CSV or YAML format.

For CSV inputs, identify the fields needed for each input type below and include the respective fields. For mixed inputs, use empty cell values - see [template CSVs](input) for examples.

For YAML inputs, see [template YAMLs](input). In each template YAML, any key or value in `<>` needs to be filled in and the `<>` removed, ex. `<patient1>` should be filled in with the actual patient ID, e.g. `PRAD0001`. Other keys not in `<>` must be kept as they are.
```YAML
---
input:
    <patient1>:
...
```
should be filled in to become:
```YAML
---
input:
    PRAD0001:
...
```

Every input type requires the genetic sex of each patient (`XX`, `XY`, or `unknown`). With CSV input, give it on every row in the `genetic_sex` column; all rows for a patient must match. With YAML input, set `genetic_sex` once under each patient key. Battenberg in call-sCNA requires `XX` or `XY` for all patients.

### Input BAM

| Field | Type | Required | Description |
| :---: | :--: | :------: | :---------: |
| patient | string | yes | Identifier for the patient |
| genetic_sex | string | yes | Genetic sex of the patient. Must be "XX", "XY", or "unknown" |
| sample | string | yes | Identifier for the sample |
| state | string | yes | Must be either "tumor" or "normal" |
| path | path | yes | Absolute path to the sample BAM or CRAM file |
| sample_alone_contamination | path | no | Absolute path to a sample-alone contamination table, passed to call-sSNV when `use_contamination_tables` is enabled |
| matched_normal_contamination | path | no | Absolute path to a matched-normal contamination table, passed to call-sSNV when `use_contamination_tables` is enabled. Tumor samples only; ignored for normal samples |

See this [template](input/template-input-BAM.csv) for CSV format and this [template](input/template-input-BAM.yaml) for YAML format.

For CSV input, the alignment type is inferred from the `.bam` or `.cram` file extension, case-insensitively. Other extensions are rejected. BAM and CRAM samples can be included in the same CSV, but each sample must have only one alignment input. See the [CRAM CSV template](input/template-input-CRAM.csv) for an example. YAML input uses the declared `BAM` or `CRAM` key instead of the filename.

### Input FASTQ

| Field | Type | Required | Description |
| :---: | :--: | :------: | :---------: |
| patient | string | yes | Identifier for the patient |
| genetic_sex | string | yes | Genetic sex of the patient. Must be "XX", "XY", or "unknown" |
| sample | string | yes | Identifier for the sample |
| state | string | yes | Must be either "tumor" or "normal" |
| read_group_identifier | string | yes | Read group ID |
| sequencing_center | string | yes | Center where sequencing was performed |
| library_identifier | string | yes | Library used for sample |
| platform_technology | string | yes | Technology used for sequencing |
| platform_unit | string | yes | Name of specific platform unit |
| bam_header_sm | string | yes | Sample name tag for BAM. Must match `sample` |
| lane | string | yes | Lane identifier for sample |
| read1_fastq | path | yes | Absolute path to R1 FASTQ |
| read2_fastq | path | yes | Absolute path to R2 FASTQ |

See this [template](input/template-input-FASTQ.csv) for CSV format and this [template](input/template-input-FASTQ.yaml) for YAML format.

### Input SRC

For SRC input, only `call-SRC` can be run. In this case, for each tumor sample, SNV calls and CNA calls must be provided.

| Field | Type | Required | Description |
| :---: | :--: | :------: | :---------: |
| patient | string | yes | Identifier for the patient |
| genetic_sex | string | yes | Genetic sex of the patient. Must be "XX", "XY", or "unknown" |
| sample | string | yes | Identifier for the sample |
| state | string | yes | Must be either "tumor" or "normal" |
| src_input_type | string | yes | The type of input, must be either "CNA" or "SNV" |
| src_input_algorithm | string | yes | Algorithm used to generate the input. SNV options: `BCFtools-Intersect`, `Mutect2`, `SomaticSniper`, `Strelka2`, `MuSE`. CNA options: `Battenberg`, `FACETS` |
| src_path | string | yes | Full path to the file |

See this [template](input/template-input-SRC.csv) for CSV format and this [template](input/template-input-SRC.yaml) for YAML format. In YAML input, each entry under `SRC` uses the keys `src_input_type`, `algorithm`, and `path`.

### Mixed input

A mix of SRC and sequencing inputs can also be provided, in cases where for example CNA calling has already been done and SNV calling needs to be performed.

#### CNA calls available

If CNA calls are already available, provide the CNA calls as SRC input and provide the sequencing data (either FASTQ or BAM/CRAM) as FASTQ or BAM/CRAM input. With CSV input, keep all columns and leave fields blank per row as needed. See [template CSV](./input/template-input-mix-SRC-CNA.csv) for the CSV format and [template YAML](./input/template-input-mix-SRC-CNA.yaml) for the YAML format.

#### SNV calls available

If SNV calls are already available, provide the SNV calls as SRC input and provide the sequencing data (either FASTQ or BAM/CRAM) as FASTQ or BAM/CRAM input. With CSV input, keep all columns and leave fields blank per row as needed. See [template CSV](./input/template-input-mix-SRC-SNV.csv) for the CSV format and [template YAML](./input/template-input-mix-SRC-SNV.yaml) for the YAML format.

### Input VCF

Existing variant calls can be provided as VCFs to run only the pipelines that operate on calls: `StableLiftsSNV`, `StableLiftgSNP`, `annotate-gSNP`, `annotate-sSNV`, and `call-GeneticAncestry`. VCF input cannot be combined with other input types, and `override_realignment` and `override_recalibrate_bam` are automatically enabled.

| Field | Type | Required | Description |
| :---: | :--: | :------: | :---------: |
| patient | string | yes | Identifier for the patient |
| genetic_sex | string | yes | Genetic sex of the patient. Must be "XX", "XY", or "unknown" |
| sample | string | yes | Identifier for the sample |
| state | string | yes | Must be either "tumor" or "normal" |
| vcf_tool | string | yes | Tool used to generate the calls. Options: `HaplotypeCaller`, `DeepVariant`, `Mutect2`, `DeepSomatic`, `MuSE`, `Strelka2`, `SomaticSniper`, `BCFtools-Intersect`, `Manta-gSV`, `Manta-sSV`, `Delly2-gSV`, `Delly2-sSV` |
| vcf_path | path | yes | Absolute path to the VCF |

Each tool can be given only once per sample. See this [template](input/template-input-VCF.csv) for CSV format and this [template](input/template-input-VCF.yaml) for YAML format. In YAML input, each entry under `VCF` uses the keys `tool` and `vcf_path`.

---

## Outputs

Outputs will be placed under `<params.output_dir>/metapipeline-DNA-<version>/<params.project_id>/`:

| Path | Contents |
| :---: | :---: |
| `main_workflow/output/` | Outputs from each pipeline, organized by pipeline. See individual pipeline documentation for specific outputs generated per pipeline. |
| `main_workflow/intermediate/` | Generated pipeline inputs and params, `workflow-status/` reports for each patient/sample job, `output-manifests/`, `output-finalization-plans/`, and the `pipeline-completion/` and `workflow-completion/` records used when [re-running a set](#re-running-a-set) |
| `log-metapipeline-DNA-<timestamp>/` | Nextflow logs (`nextflow-log/`) and per-process logs (`process-log/`) for the leading job and each patient/sample job |

Each patient/sample job writes an `output_manifest.json` under `main_workflow/intermediate/output-manifests/<identifier>/<run>/`. It records the align-DNA and recalibrate-BAM BAMs generated by that job, along with their indexes and checksums. Once the job is verified as successful, [output finalization](#output-finalization) uses the manifest to:
- Convert each recalibrated BAM to a CRAM, with a `.crai` index and `.sha512` checksums, next to the original BAM. The BAM is then deleted unless `finalization_delete_recalibrated_bams` is disabled.
- Delete the align-DNA BAMs, along with their indexes and checksums, if `finalization_delete_alignment_bams` is enabled.

Finalization records are kept in a `finalization/` folder next to each manifest, so an interrupted run can resume without redoing completed conversions or deletions. Jobs that fail or can't be verified are not finalized, and their BAMs are left in place.

---

## Discussions

- [Issue tracker](https://github.com/theboutroslab/metapipeline-DNA/issues) to report errors and enhancement ideas.
- Discussions can take place in [metapipeline-DNA Discussions](https://github.com/theboutroslab/metapipeline-DNA/discussions)
- [metapipeline-DNA pull requests](https://github.com/theboutroslab/metapipeline-DNA/pulls) are also open for discussion

---

## Contributors

Please see list of [Contributors](https://github.com/theboutroslab/metapipeline-DNA/graphs/contributors) at GitHub.

---

## References
- Yash Patel, Arpi Beshlikyan, Madison Jordan, Gina Kim, Aaron Holmes, Takafumi N Yamaguchi, Paul C Boutros, PipeVal: light-weight extensible tool for file validation, Bioinformatics, Volume 40, Issue 2, February 2024, btae079, https://doi.org/10.1093/bioinformatics/btae079
- Yash Patel, Chenghao Zhu, Takafumi N Yamaguchi, Yuan Zhe Bugh, Mao Tian, Aaron Holmes, Sorel T Fitz-Gibbon, Paul C Boutros, NFTest: automated testing of Nextflow pipelines, Bioinformatics, Volume 40, Issue 2, February 2024, btae081, https://doi.org/10.1093/bioinformatics/btae081

## License

metapipeline-DNA is licensed under the GNU General Public License version 2. See the file LICENSE for the terms of the GNU GPL license.

Metapipeline-DNA is a Nextflow pipeline to convert BAM to FASTQ, align, perform QC, assess targeted coverage, call gSNP, call sSNV, call mtSNV, call SVs, call sCNA, and perform subclonal reconstruction.

Copyright (C) 2021-2025 University of California Los Angeles ("Boutros Lab")
Copyright (C) 2026 Sanford Burnham Prebys Medical Discovery Institute ("Boutros Lab")

This program is free software; you can redistribute it and/or modify it under the terms of the GNU General Public License as published by the Free Software Foundation; either version 2 of the License, or (at your option) any later version.

This program is distributed in the hope that it will be useful, but WITHOUT ANY WARRANTY; without even the implied warranty of MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE. See the GNU General Public License for more details.
