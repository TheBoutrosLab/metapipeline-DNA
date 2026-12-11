# Skipping completed work on a re-run

This guide shows how to re-run a set without repeating pipelines that already succeeded. The rules and limitations are in the README under [Re-running a set](../README.md#re-running-a-set).

## Setup

Submit the set again with the same `output_dir`, `project_id` and input, and add this to the config:

```Nextflow
params {
    skip_completed_pipelines = true
}
```

Nothing has to be enabled on the first run. Completion is recorded on every run, so the option can be turned on for the re-run only.

Do not start a re-run while an earlier run of the same set is still going.

## Common cases

| Goal | What to change | What happens |
|---|---|---|
| Re-run after some pipelines failed | Nothing else | Jobs that succeeded are not submitted. In the other jobs, only the pipelines that did not complete are run. |
| Add a pipeline to a finished set | Add it to `requested_pipelines` | Jobs are submitted and run the new pipeline. If the BAMs were removed or converted to CRAM by output finalization and the new pipeline needs them, align-DNA and recalibrate-BAM run again first. |
| Change a pipeline's parameters | Edit the parameters | That pipeline and every pipeline that depends on it run again. The rest are reused. |
| Run a pipeline again with no configuration change | `force_rerun_pipelines = ['call-sSNV']` | The listed pipelines and every pipeline that depends on them run again. All jobs are submitted. |
| Reuse results from another metapipeline or pipeline version | `skip_completed_any_version = true` | Results under any `metapipeline-DNA-<version>` directory of the same `output_dir` and `project_id` are accepted. They are read from where they are. |

Clear `force_rerun_pipelines` once the forced run has succeeded. While it is set, no job is skipped.

## Checking what was skipped

The log of the leading run has one line for each job that was considered:

| Message | Meaning |
|---|---|
| `<id>: completed by an earlier run (...); not submitted.` | The job was skipped. It is reported as `success` with `previously_completed:true` in the outcome summary. |
| `<id>: configuration differs from the completed run recorded in ...; submitting.` | A parameter, the requested pipelines or a version changed since the job completed. |
| `<id>: outputs of <pipeline> from the completed run are no longer in place; submitting.` | A published file of that pipeline is missing or has a different size. |
| `<id>: the completion record of <pipeline> is missing or was replaced since the completed run; submitting.` | The record was deleted, or the pipeline was run again by a run under another version. |
| `<id>: output manifest ... of the completed run no longer exists; submitting.` | The manifest kept under `intermediate/output-manifests` was removed. |
| `<id>: force_rerun_pipelines is set (...); submitting.` | The force list is not empty. |

A job with no line has no earlier successful run.

The log of each submitted job then lists what it reuses and what it runs:

```
INFO - Pipelines restored from an earlier run: [call-gSNP, call-sSV]
INFO - Pipelines to run: [align-DNA, call-mtSNV, recalibrate-BAM]
INFO - call-gSNP restored from <record> (run <run id>, metapipeline version X.Y.Z)
```

## When a pipeline runs again unexpectedly

A pipeline is reused only if all of these hold. Check them in this order:

1. It is not in `force_rerun_pipelines` and does not depend on a pipeline that is.
2. Its parameters, and those of every pipeline it depends on, are unchanged. This includes the samples and the options that affect results, such as `sample_mode`.
3. Its version and the metapipeline version are unchanged, unless `skip_completed_any_version` is enabled.
4. Every file it published is still present at its original size. BAMs removed by output finalization are the exception.
5. It completed. A pipeline that failed, or whose job was killed before it finished, has no record.

align-DNA and recalibrate-BAM also run again when their BAMs are gone and a pipeline that has to run needs them.

## Where the records are

Both are under `<output_dir>/metapipeline-DNA-<version>/<project_id>/main_workflow/intermediate/`:

- `pipeline-completion/<identifier>/<pipeline>.json`: one record per completed pipeline.
- `workflow-completion/<identifier>.json`: one file per job that was verified successful.

Deleting a record makes the pipeline run again on the next re-run. `force_rerun_pipelines` does the same without touching files.
