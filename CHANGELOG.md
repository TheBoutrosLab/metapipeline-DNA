# Changelog

All notable changes to the pipeline-name pipeline.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.0.0/).

This project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

## [11.6.0] - 2026-12-22

### Changed

- Align-DNA: `v12.2.0`
- Call-sCNA: `v3.2.0`
- Annotate-VCF: `v2.2.0`
- Update release action to use GitHub App

### Fixed

- Fix FASTQ lookup in convert-BAM2FASTQ when one read group ID is a prefix of another in the same library

## [11.5.0] - 2026-12-11

### Added

- Add option to skip completed patient/sample jobs and pipelines when a set is re-run (`skip_completed_pipelines`)

### Changed

- Call-sSNV: `v10.2.1`

## [11.4.0] - 2026-12-04

### Changed

- Call-sSNV: `v10.2.0`
- Convert-BAM2FASTQ: `v2.2.1`
- Align-DNA: `v12.1.1`
- Generate-SQC-BAM: `v2.1.1`
- Recalibrate-BAM: `v3.1.1`
- Call-gSNP: `v13.1.1`
- Call-mtSNV: `v7.1.1`
- Call-gSV: `v6.1.1`
- Call-sSV: `v9.1.1`
- Call-sCNA: `v3.1.1`
- Annotate-VCF: `v2.1.1`
- Calculate-mtDNA-CopyNumber: `v2.1.1`
- Calculate-targeted-coverage: `v3.1.1`
- StableLift: `v3.1.1`
- Trigger Nextflow configuration tests with `pull_request` instead of `pull_request_target`

## [11.3.1] - 2026-12-01

### Fixed

- Identify targeted output files in generate-SQC-BAM properly with suffix

## [11.3.0] - 2026-11-25

### Changed

- Call-sSNV: `v10.1.1`

## [11.2.0] - 2026-11-20

### Changed

- Convert-BAM2FASTQ: `v2.2.0`
- Align-DNA: `v12.1.0`
- Generate-SQC-BAM: `v2.1.0`
- Recalibrate-BAM: `v3.1.0`
- Call-gSNP: `v13.1.0`
- Call-sSNV: `v10.1.0`
- Call-mtSNV: `v7.1.0`
- Call-gSV: `v6.1.0`
- Call-sSV: `v9.1.0`
- Call-sCNA: `v3.1.0`
- Annotate-VCF: `v2.1.0`
- Calculate-mtDNA-CopyNumber: `v2.1.0`
- Calculate-targeted-coverage: `v3.1.0`
- StableLift: `v3.1.0`

## [11.1.1] - 2026-11-02

### Fixed

- Keep call-sSNV multi-sample metadata as a single map when grouping tumor samples

## [11.1.0] - 2026-11-02

### Changed

- Support Nextflow `25.10.5`
- Convert-BAM2FASTQ: `v2.0.0`
- Align-DNA: `v12.0.0`
- Generate-SQC-BAM: `v2.0.0`
- Recalibrate-BAM: `v3.0.0`
- Call-gSNP: `v13.0.0`
- Call-sSNV: `v10.0.0`
- Call-mtSNV: `v7.0.0`
- Call-gSV: `v6.0.0`
- Call-sSV: `v9.0.0`
- Call-sCNA: `v3.0.0`
- Annotate-VCF: `v2.0.0`
- Calculate-mtDNA-CopyNumber: `v2.0.0`
- Calculate-targeted-coverage: `v3.0.0`
- StableLift: `v3.0.0`
- Nextflow-config: `v2.0.0`
- Nextflow-module: `v2.0.0`

## [11.0.0] - 2026-10-22

### Changed

- Align-DNA: `v11.7.1`

### Fixed

- Update documentation to match state of implementation

## [11.0.0-rc.1] - 2026-10-20

### Added

- Add finalization workflow with options to remove align-DNA BAMs post-completion and CRAM recalibrate-BAM BAMs

## [10.7.0] - 2026-10-19

### Added

- Support `BWA-MEM3` aligner

### Changed

- Recalibrate-BAM: `v2.6.0`
- Align-DNA: `v11.7.0`

## [10.6.0] - 2026-10-09

### Changed

- Include run identifier in job name and in status check messages
- Call-sCNA: `v2.0.2`
- Annotate-VCF: `v1.1.2`
- Call-sSV: `v8.7.2`
- Calculate-targeted-coverage: `v2.3.2`
- Call-gSV: `v5.11.2`
- Call-mtSNV: `v6.4.3`
- Call-sSNV: `v9.7.2`
- Generate-SQC-BAM: `v1.5.2`
- Align-DNA: `v11.5.2`
- StableLift: `v2.3.2`
- Call-gSNP: `v12.3.2`
- Recalibrate-BAM: `v2.5.2`
- Calculate-mtDNA-CopyNumber: `v1.4.2`
- Convert-BAM2FASTQ: `v1.4.1`

## [10.5.0] - 2026-10-02

### Changed

- Call-sSNV: `v9.7.0`
- Convert-BAM2FASTQ: `v1.3.1`

## [10.4.0] - 2026-09-18

### Added

- Annotate-VCF: `v1.1.0`
- Add support for annotating gSNPs and sSNVs

## [10.3.0] - 2026-09-09

### Changed

- Calculate-mtDNA-CopyNumer: `v1.4.0`
- Call-sCNA: `v2.0.0`
- Call-mtSNV: `v6.4.0`
- Pass `genetic_sex` to call-sCNA for Battenberg

### Fixed

- Use correct param name for generate-SQC-BAM `algorithm` in template config
- Include `DeepSomatic` in template config

## [10.2.0] - 2026-08-28

### Added

- Add genetic sex `unknown` as a valid value

### Changed

- Align-DNA: `v11.5.0`
- Calculate-targeted-coverage: `v2.3.0`
- Call-gSNP: `v12.3.0`
- Call-gSV: `v5.10.0`
- Call-mtSNV: `v6.3.0`
- Call-sCNA: `v1.1.0`
- Call-sSNV: `v9.6.0`
- Call-sSV: `v8.6.0`
- Convert-BAM2FASTQ: `v1.3.0`
- Generate-SQC-BAM: `v1.5.0`
- Recalibrate-BAM: `v2.5.0`
- StableLift: `v2.3.0`
- Calculate-mtDNA-CopyNumber: `v1.3.0`
- Tar process logs on success

## [10.1.0] - 2026-08-19

### Added

- Use contamination estimates from recalibrate-BAM in call-sSNV for Mutect2

### Changed

- Call-sSV: `v8.5.0`
- Call-gSV: `v5.9.0`

### Removed

- Remove test configs and paths

### Fixed

- Fix labeling of read group in read group extraction

## [10.0.0] - 2026-07-30

### Added

- Call-sCNA: `v1.0.0`

## [9.4.1] - 2026-07-22

### Changed

- Call-gSNP: `v12.1.3`

### Fixed

- Fix output identification for call-gSNP to identify all output VCFs

## [9.4.0] - 2026-07-21

### Added

- Support `minibwa` aligner
- Support selection of primary aligner through configuration

### Changed

- align-DNA: `v11.3.1`
- recalibrate-BAM: `v2.3.0`

## [9.3.0] - 2026-07-13

### Added

- Detect resource allocations set through `pipeline_cpus` and `pipeline_memory` params for subworkflow allocation
- Support setting Singularity cache and library directories for metapipeline runner-level processes

### Changed

- align-DNA: `v11.2.0`
- calculate-mtDNA-CopyNumber: `v1.2.0`
- calculate-targeted-coverage: `v2.2.1`
- call-gSNP: `v12.1.2`
- call-gSV: `v5.8.0`
- call-mtSNV: `v6.2.0`
- call-sSNV: `v9.4.1`
- call-sSV: `v8.4.0`
- convert-BAM2FASTQ: `v1.2.0`
- generate-SQC-BAM: `v1.4.0`
- recalibrate-BAM: `v2.2.0`
- StableLift: `v2.1.0`

## [9.2.0] - 2026-07-07

### Changed

- Call-sSV: `v8.3.0`
- Call-gSV: `v5.7.0`

## [9.1.0] - 2026-06-22

### Changed

- Streamline run mode handling with call-sSNV
- Call-gSV: `v5.6.0`
- Call-sSV: `v8.2.0`

## [9.0.0] - 2026-06-10

### Added

- Option to always run Mutect2 in single-sample mode on normal sample to generate calls for Panel of Normals
- Option to always run Mutect2 (and DeepSomatic if requested) in tumor-only mode regardless of run mode

### Changed

- StableLift: `v2.0.0`
- convert-BAM2FASTQ: `v1.1.0`
- align-DNA: `v11.1.0`
- recalibrate-BAM: `v2.1.0`
- generate-SQC-BAM: `v1.3.0`
- calculate-targeted-coverage: `v2.1.0`
- call-gSNP: `v12.0.0`
- call-sSNV: `v9.3.0`
- call-mtSNV: `v6.1.0`
- call-gSV: `v5.5.0`
- call-sSV: `v8.1.0`
- calculate-mtDNA-CopyNumber: `v1.1.0`

### Removed

- Usage of `addParams`

### Fixed

- Convert assertions to exceptions

## [8.1.0] - 2026-05-05

### Added

- Support setting Apptainer cache and library directories for metapipeline runner-level processes

### Changed

- convert-BAM2FASTQ: `v1.0.0`

## [8.0.0] - 2026-04-30

### Added

- Support for profiles

### Changed

- align-DNA: `v11.0.0`
- recalibrate-BAM: `v2.0.0`
- call-gSNP:: `v11.1.0`
- generate-SQC-BAM: `v1.2.0`
- calculate-targeted-coverage: `v2.0.0`
- calculate-mtDNA-CopyNumber: `latest`
- StableLift: `latest`
- call-mtSNV: `v6.0.0`
- call-sSNV: `v9.0.0`
- call-sSV: `v8.0.0`
- call-gSV: `v5.4.0`

### Fixed

- Stalling point in targeted coverage module
- Stalling point in recalibrate-BAM when running normal-only datasets

## [7.0.0] - 2025-08-29

### Fixed

- Validation of StableLift models to only validate when StableLift is selected to run

## [7.0.0-rc.4] - 2025-06-18

### Added

- Calculate-mtDNA-CopyNumber pipeline

### Changed

- recalibrate-BAM: `1.0.1` -> `1.0.2`
- call-sCNA: `3.2.0` -> `4.0.0-rc.2`
- call-mtSNV: `4.0.0` -> `6.0.0-rc.1`

## [7.0.0-rc.3] - 2025-04-04

### Fixed

- Fix check for VCF input to handle case of FASTQ original input

## [7.0.0-rc.1] - 2025-03-05

### Added

- StableLift for sSNV liftover
- StableLift for SV liftover
- StableLift for gSNP liftover
- Annotate-VCF for gSNP
- GeneticAncestry pipeline
- VCF Entrypoint

### Changed

- Update module and config submodules

## [6.2.0] - 2024-11-22

### Changed

- Convert-BAM2FASTQ: `2.0.0-rc.2` -> `2.0.0`

## [6.1.0] - 2024-11-08

### Added

- Additional tests at the configuration level

### Changed

- Update README
- Add sanitization to sample IDs to account for standardized filenames

## [6.0.0] - 2024-07-10

### Changed

- Call-SRC: `2.0.0-rc.1` -> `2.0.0`
- Align-DNA: `10.0.0` -> `10.1.0`
- Recalibrate-BAM: `1.0.0` -> `1.0.1`
- Call-sSNV: `8.0.0` -> `8.1.0`
- Call-gSV: `5.0.0` -> `5.2.0`
- Call-sCNA: `3.1.0` -> `3.2.0`

### Fixed

- Issue with empty email addresses resulting in argument errors

## [6.0.0-rc.6] - 2024-06-12

### Added

- Support for inputs to be given through a CSV
- Nextflow wrapper script to capture and consolidate all pipeline logs for a sample
- `status_email_address` parameter to send started/completed emails for child pipelines

### Fixed

- Bug with bad params being loaded from default configs
- Bug with call-SRC pipeline getting stuck with DPClust run

## [6.0.0-rc.5] - 2024-05-29

### Fixed

- Issue with identifier used in WGS mode

## [6.0.0-rc.5] - 2024-05-23 - YANKED

### Added

- Call-SRC pipeline

### Changed

- Input format update to only YAML and to support combinations or BAM/CRAM/FASTQ/SRC inputs

### Fixed

- Issue with status check automatically skipping checks when Slurm commands fail

## [6.0.0-rc.4] - 2024-05-15

### Fixed

- Task hash properly handled between WGS and non-WGS modes
- Job submission properly restricted when Slurm query fails

## [6.0.0-rc.3] - 2024-05-13

### Added

- More descriptive error messages on failure to identify output files
- Add call-sCNA to `requested_pipelines` in `template.config`
- Handling for SRC inputs
- Save nextflow logs sample/patient-specific metapipeline. #187

### Changed

- Use GitHub container registry CI/CD check
- Calculate-targeted-coverage: `1.0.0-rc.2` -> `1.1.0`
- Call-gSNP: `10.0.0` -> `10.0.1`
- Align-DNA: `10.0.0-rc.1` -> `10.0.0`
- Call-mtSNV: `4.0.0-rc.1` -> `4.0.0`
- Call-gSV: `5.0.0-rc.1` -> `5.0.0`
- Call-sCNA: `3.0.0` -> `3.1.0`
- Require parameters only for pipelines being run
- Validate parameters only for pipelines being run

### Fixed

- Issue with status check function not properly detecting and reporting pipeline failures
- Issue with pipeline-specific `default.config` overriding parameter settings in metapipeline config

## [6.0.0-rc.2] - 2024-03-22

### Added

- BAM sample QC pipeline `v1.0.0`

### Changed

- Call-sSNV: `8.0.0-rc.1` -> `8.0.0`
- Call-gSNP: `10.0.0-rc.3` -> `10.0.0`
- Call-mtSNV: `3.0.0` -> `4.0.0-rc.1`
- Call-gSV: `4.0.1` -> `5.0.0-rc.1`
- Recalibrate-BAM: `1.0.0-rc.4` -> `1.0.0`
- call-sSV: `6.0.0-rc.1` -> `6.1.0`
- Allow downstream pipelines to fail gracefully without affecting failure of other pipelines
- Allow waiting on multiple dependencies per pipeline before submission

### Fixed

- Recalibrate-BAM no longer runs automatically when not requested

## [6.0.0-rc.1] - 2024-03-11

### Added

- pipeline-call-sCNA `v3.0.0` and its NFTest
- Targeted coverage pipeline
- Option to skip recalibrate-BAM independent of alignment

### Changed

- Convert-BAM2FASTQ: 2.0.0-rc.1 -> 2.0.0-rc.2
- Align-DNA: 9.0.0 -> 10.0.0-rc.1
- Sanitize metadata passed to align-DNA
- Calculate-targeted-coverage: update name from targeted-coverage
- Save logs and input files for all pipelines
- Update test samples

## [5.3.1] - 2024-01-10

### Added

- Pipeline ordering option for pipelines downstream of recalibrate-BAM
- Parameter to run pipelines sequentially

### Changed

- Call-sSNV: 7.0.0-rc.2 -> 8.0.0-rc.1

## [5.2.1] - 2023-12-07

### Removed

- Remove validation of pipeline-level parameter from metapipeline level validation

## [5.2.0] - 2023-11-17

### Added

- Deletion step for normal BAMs when running multi-sample patients in paired mode

### Changed

- Default to alt-aware reference for align-DNA
- Re-order FASTQ CSV to match order in align-DNA

## [5.1.0] - 2023-10-30

### Changed

- Make WGS limits dynamically configurable

## [5.0.0] - 2023-10-25

### Changed

- Use data structure in params to pass outputs between pipelines
- Update tests
- Update README with current status and parameters

## [5.0.0-rc.10] - 2023-10-10

### Changed

- Update call-sSV `actual` paths in `nftest.yaml`
- Update input structure for call-sSV `6.0.0-rc.1`
- Update call-sSV `6.0.0-rc.1`
- Update tests to conform to pipeline and [nftest](https://github.com/uclahs-cds/tool-NFTest) updates.
- Call-sSNV: 5.0.0 -> 7.0.0-rc.2

## [5.0.0-rc.9] - 2023-08-24

### Changed

- Split call-gSNP into recalibrate-BAM and call-gSNP
- Call-sSNV: 5.0.0 -> 7.0.0-rc.1

## [5.0.0-rc.8] - 2023-08-11

### Changed

- Pass pipeline-specific params through a YAML instead of commandline string

### Fixed

- Call-sSNV outputs no longer overwritten when encountering paired samples in `multi` mode
- Allow pipelines to run under job-specific work_dir

## [5.0.0-rc.7] - 2023-08-03

### Added

- Incorporate user-defined sample-name for "SM" tags when starting from BAM2FASTQ

## [5.0.0-rc.6] - 2023-07-13

### Added

- Working directory hashes to global limiter job names
- Separate WGS vs non-WGS queues

## [5.0.0-rc.5] - 2023-06-16

### Added

- Global job volume and submission rate limiter

### Changed

- Handle pipeline-specific params without a hard-coded list per pipeline
- Update tests for current pipeline versions
- Update handling of `output_dir` param to avoid modifications

### Fixed

- BAM SM tag handling for call-gSNP output filenames
- Empty intervals parameters

## [5.0.0-rc.4] - 2023-05-04

### Added

- Parameter validation
- Custom schema types with parameter validation

### Changed

- Standardize process and script names
- Automatically detect CPU and memory for specified partition type
- Automate setting of subworkflow CPUs
- Divide `/scratch` into pipeline-specific directories for deletion once pipeline ends
- Slurm job name to include work directory path

### Removed

- Unnecessary `index` field in FASTQ input

## [5.0.0-rc.3] - 2023-02-08

### Added

- Option for intermediate file saving per pipeline

## [5.0.0-rc.2] - 2023-02-06

### Changed

- align-DNA: 8.1.0 -> 9.0.0
- call-gSNP: 9.2.0 -> 9.2.1
- call-sSV: 4.0.0 -> 5.0.0

### Fixed

- Output tuple emission syntax
- Pipeline selection with FASTQ input

## [5.0.0-rc.1] - 2023-01-30

### Added

- Pipeline selection options
- Default BAM read group tag values

### Changed

- Replace tuples with Maps for clarity

## [4.0.0] - 2022-12-19

### Added

- call-gSV v4.0.0
- call-sSV v4.0.0

### Changed

- Parameterize time interval between job submissions
- call-gSV: 4.0.0 -> 4.0.1

## [3.0.0] - 2022-11-23

### Changed

- call-sSNV: 4.0.1 -> 5.0.0
- call-gSNP: 9.1.0 -> 9.2.0

## [3.0.0-rc.1] - 2022-11-08

### Added

- Support for single-sample mode (single normal and single tumor samples)

### Changed

- convert-BAM2FASTQ: v2.0.0-rc.1

## [2.0.0] - 2022-10-13

### Added

- Additional call-gSNP params

### Changed

- Extract submodule version from `nextflow.config`
- Identify gSNP `sample_id` based on run mode

## [2.0.0-rc.1] - 2022-09-30

### Added

- Pipeline selection module
- Option for multi-sample gSNP calling
- Option for multi-sample sSNV Mutect2 calling

### Changed

- Merge configs into one config
- call-mtSNV: 3.0.0-rc.1 -> 3.0.0
- call-gSNP: 9.0.1 -> 9.1.0
- align-DNA: 8.0.0 -> 8.1.0
- Standardize directories to use singular form

## [1.0.0] - 2022-07-29

### Changed

- Use `executor` rate limit to limit job submission rate rather than custom sleep command

## [1.0.0-rc.1] - 2022-07-15

### Added

- Main pipelines, including convert-BAM2FASTQ, align-DNA, call-gSNP, call-sSNV, and call-mtSNV.
- "Unit tests" with a downsampled CPTAC WGS sample.
- Nextflow testing module
- Checks for working directories
- YAML input
- GPL2 license

### Changed

- Standardize output directory
- Reduce number of temp files in /hot
- align-DNA: 7.3.1 -> 8.0.0
- call-gSNP: 7.2.1 -> 9.0.1
- call-sSNV: 3.0.0-rc.1 -> 4.0.1
- Automatically set the work_dir parameter for ucla_cds
- Update README
- Main process `errorStrategy` set to `ignore`
- call-mtSNV: 2.0.0 -> 3.0.0-rc.1
- Standardize output directory

### Removed

- `site` from inputs

### Fixed

- Remove carriage-return/Windows-specific characters from input examples

[1.0.0]: https://github.com/TheBoutrosLab/metapipeline-DNA/compare/v1.0.0-rc.1...v1.0.0
[1.0.0-rc.1]: https://github.com/TheBoutrosLab/metapipeline-DNA/releases/tag/v1.0.0-rc.1
[10.0.0]: https://github.com/TheBoutrosLab/metapipeline-DNA/compare/v9.4.1...v10.0.0
[10.1.0]: https://github.com/TheBoutrosLab/metapipeline-DNA/compare/v10.0.0...v10.1.0
[10.2.0]: https://github.com/TheBoutrosLab/metapipeline-DNA/compare/v10.1.0...v10.2.0
[10.3.0]: https://github.com/TheBoutrosLab/metapipeline-DNA/compare/v10.2.0...v10.3.0
[10.4.0]: https://github.com/TheBoutrosLab/metapipeline-DNA/compare/v10.3.0...v10.4.0
[10.5.0]: https://github.com/TheBoutrosLab/metapipeline-DNA/compare/v10.4.0...v10.5.0
[10.6.0]: https://github.com/TheBoutrosLab/metapipeline-DNA/compare/v10.5.0...v10.6.0
[10.7.0]: https://github.com/TheBoutrosLab/metapipeline-DNA/compare/v10.6.0...v10.7.0
[11.0.0]: https://github.com/TheBoutrosLab/metapipeline-DNA/compare/v11.0.0-rc.1...v11.0.0
[11.0.0-rc.1]: https://github.com/TheBoutrosLab/metapipeline-DNA/compare/v10.7.0...v11.0.0-rc.1
[11.1.0]: https://github.com/TheBoutrosLab/metapipeline-DNA/compare/v11.0.0...v11.1.0
[11.1.1]: https://github.com/TheBoutrosLab/metapipeline-DNA/compare/v11.1.0...v11.1.1
[11.2.0]: https://github.com/TheBoutrosLab/metapipeline-DNA/compare/v11.1.1...v11.2.0
[11.3.0]: https://github.com/TheBoutrosLab/metapipeline-DNA/compare/v11.2.0...v11.3.0
[11.3.1]: https://github.com/TheBoutrosLab/metapipeline-DNA/compare/v11.3.0...v11.3.1
[11.4.0]: https://github.com/TheBoutrosLab/metapipeline-DNA/compare/v11.3.1...v11.4.0
[11.5.0]: https://github.com/TheBoutrosLab/metapipeline-DNA/compare/v11.4.0...v11.5.0
[11.6.0]: https://github.com/TheBoutrosLab/metapipeline-DNA/compare/v11.5.0...v11.6.0
[2.0.0]: https://github.com/TheBoutrosLab/metapipeline-DNA/compare/v2.0.0-rc.1...v2.0.0
[2.0.0-rc.1]: https://github.com/TheBoutrosLab/metapipeline-DNA/compare/v1.0.0...v2.0.0-rc.1
[3.0.0]: https://github.com/TheBoutrosLab/metapipeline-DNA/compare/v3.0.0-rc.1...v3.0.0
[3.0.0-rc.1]: https://github.com/TheBoutrosLab/metapipeline-DNA/compare/v2.0.0...v3.0.0-rc.1
[4.0.0]: https://github.com/TheBoutrosLab/metapipeline-DNA/compare/v3.0.0...v4.0.0
[5.0.0]: https://github.com/TheBoutrosLab/metapipeline-DNA/compare/v5.0.0-rc.10...v5.0.0
[5.0.0-rc.1]: https://github.com/TheBoutrosLab/metapipeline-DNA/compare/v4.0.0...v5.0.0-rc.1
[5.0.0-rc.10]: https://github.com/TheBoutrosLab/metapipeline-DNA/compare/v5.0.0-rc.9...v5.0.0-rc.10
[5.0.0-rc.2]: https://github.com/TheBoutrosLab/metapipeline-DNA/compare/v5.0.0-rc.1...v5.0.0-rc.2
[5.0.0-rc.3]: https://github.com/TheBoutrosLab/metapipeline-DNA/compare/v5.0.0-rc.2...v5.0.0-rc.3
[5.0.0-rc.4]: https://github.com/TheBoutrosLab/metapipeline-DNA/compare/v5.0.0-rc.3...v5.0.0-rc.4
[5.0.0-rc.5]: https://github.com/TheBoutrosLab/metapipeline-DNA/compare/v5.0.0-rc.4...v5.0.0-rc.5
[5.0.0-rc.6]: https://github.com/TheBoutrosLab/metapipeline-DNA/compare/v5.0.0-rc.5...v5.0.0-rc.6
[5.0.0-rc.7]: https://github.com/TheBoutrosLab/metapipeline-DNA/compare/v5.0.0-rc.6...v5.0.0-rc.7
[5.0.0-rc.8]: https://github.com/TheBoutrosLab/metapipeline-DNA/compare/v5.0.0-rc.7...v5.0.0-rc.8
[5.0.0-rc.9]: https://github.com/TheBoutrosLab/metapipeline-DNA/compare/v5.0.0-rc.8...v5.0.0-rc.9
[5.1.0]: https://github.com/TheBoutrosLab/metapipeline-DNA/compare/v5.0.0...v5.1.0
[5.2.0]: https://github.com/TheBoutrosLab/metapipeline-DNA/compare/v5.1.0...v5.2.0
[5.2.1]: https://github.com/TheBoutrosLab/metapipeline-DNA/compare/v5.2.0...v5.2.1
[5.3.1]: https://github.com/TheBoutrosLab/metapipeline-DNA/compare/v5.2.1...v5.3.1
[6.0.0]: https://github.com/TheBoutrosLab/metapipeline-DNA/compare/v6.0.0-rc.6...v6.0.0
[6.0.0-rc.1]: https://github.com/TheBoutrosLab/metapipeline-DNA/compare/v5.3.1...v6.0.0-rc.1
[6.0.0-rc.2]: https://github.com/TheBoutrosLab/metapipeline-DNA/compare/v6.0.0-rc.1...v6.0.0-rc.2
[6.0.0-rc.3]: https://github.com/TheBoutrosLab/metapipeline-DNA/compare/v6.0.0-rc.2...v6.0.0-rc.3
[6.0.0-rc.4]: https://github.com/TheBoutrosLab/metapipeline-DNA/compare/v6.0.0-rc.3...v6.0.0-rc.4
[6.0.0-rc.5]: https://github.com/TheBoutrosLab/metapipeline-DNA/compare/v6.0.0-rc.5...v6.0.0-rc.5
[6.0.0-rc.6]: https://github.com/TheBoutrosLab/metapipeline-DNA/compare/v6.0.0-rc.5...v6.0.0-rc.6
[6.1.0]: https://github.com/TheBoutrosLab/metapipeline-DNA/compare/v6.0.0...v6.1.0
[6.2.0]: https://github.com/TheBoutrosLab/metapipeline-DNA/compare/v6.1.0...v6.2.0
[7.0.0]: https://github.com/TheBoutrosLab/metapipeline-DNA/compare/v7.0.0-rc.4...v7.0.0
[7.0.0-rc.1]: https://github.com/TheBoutrosLab/metapipeline-DNA/compare/v6.2.0...v7.0.0-rc.1
[7.0.0-rc.3]: https://github.com/TheBoutrosLab/metapipeline-DNA/compare/v7.0.0-rc.1...v7.0.0-rc.3
[7.0.0-rc.4]: https://github.com/TheBoutrosLab/metapipeline-DNA/compare/v7.0.0-rc.3...v7.0.0-rc.4
[8.0.0]: https://github.com/TheBoutrosLab/metapipeline-DNA/compare/v7.0.0...v8.0.0
[8.1.0]: https://github.com/TheBoutrosLab/metapipeline-DNA/compare/v8.0.0...v8.1.0
[9.0.0]: https://github.com/TheBoutrosLab/metapipeline-DNA/compare/v8.1.0...v9.0.0
[9.1.0]: https://github.com/TheBoutrosLab/metapipeline-DNA/compare/v9.0.0...v9.1.0
[9.2.0]: https://github.com/TheBoutrosLab/metapipeline-DNA/compare/v9.1.0...v9.2.0
[9.3.0]: https://github.com/TheBoutrosLab/metapipeline-DNA/compare/v9.2.0...v9.3.0
[9.4.0]: https://github.com/TheBoutrosLab/metapipeline-DNA/compare/v9.3.0...v9.4.0
[9.4.1]: https://github.com/TheBoutrosLab/metapipeline-DNA/compare/v9.4.0...v9.4.1
[unreleased]: https://github.com/TheBoutrosLab/metapipeline-DNA/compare/v11.6.0...HEAD
