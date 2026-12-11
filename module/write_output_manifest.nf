import groovy.json.JsonOutput
include { combine_output_manifest_entries } from './output_manifest'
include { completion_prior_manifests; completion_pipeline_records } from './completion'

/*
 * Persist one manifest per nested patient/sample workflow. The first copy is
 * the handoff to the outer status check; the second is retained with results.
 * Neither copy is a workflow-success marker.
 */
process write_output_manifest {
    publishDir path: file(params.output_manifest_path).parent.toString(),
        mode: 'copy',
        pattern: 'output_manifest.json',
        saveAs: { file(params.output_manifest_path).name },
        overwrite: true,
        failOnError: false

    publishDir path: "${params.output_dir}/intermediate/output-manifests/${params.workflow_identifier}/${params.task_hash}",
        mode: 'copy',
        pattern: 'output_manifest.json',
        overwrite: true,
        failOnError: false

    input:
    val(manifest_entries)

    output:
    path('output_manifest.json'), emit: manifest

    exec:
    def metadata = [
        schema_version: 1,
        run_id: params.task_hash.toString(),
        workflow_identifier: params.workflow_identifier.toString(),
        patient: params.patient.toString(),
        publish_root: file("${params.output_dir}/output").toAbsolutePath().normalize().toString()
    ]
    def manifest = combine_output_manifest_entries(manifest_entries, metadata)
    // Restored BAMs are not entries of this run; they are finalized through
    // the manifest of the run that generated them.
    manifest.prior_manifests = completion_prior_manifests()
    // Lets the leading workflow check, on a re-run, that the outputs of every
    // pipeline of this workflow are still in place.
    manifest.pipeline_records = completion_pipeline_records()
    new File("${task.workDir}/output_manifest.json").text = JsonOutput.prettyPrint(JsonOutput.toJson(manifest)) + '\n'
}
