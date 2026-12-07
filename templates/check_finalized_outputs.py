#!/usr/bin/env python3
"""Report whether the files finalization may remove for a stage are accounted for.

Prints one JSON object and never writes or deletes anything. Used when a
patient/sample workflow is re-run, to decide whether a completed stage's
outputs are still in place.
"""
import argparse
import json
from pathlib import Path

from finalization_records import RecordError, verify_publication


def check_stage(manifest_path, stage):
    """Verify every manifest entry of the stage against its files or finalization record."""
    try:
        manifest = json.loads(manifest_path.read_text(encoding="utf-8"))
    except (OSError, ValueError) as error:
        return {"stage_ok": False, "reason": f"Cannot read manifest {manifest_path}: {error}"}
    try:
        entries = [entry for entry in manifest["entries"] if entry.get("stage") == stage]
        states = {entry["entry_id"]: verify_publication(manifest, entry) for entry in entries}
    except RecordError as error:
        return {"stage_ok": False, "reason": str(error)}
    # A malformed manifest must be reported as data, not as a crash.
    except (AttributeError, KeyError, TypeError) as error:
        return {"stage_ok": False, "reason": f"Invalid manifest {manifest_path}: {error!r}"}
    return {"stage_ok": True, "entries": states}


def main():
    """Print the answer for the requested manifest and stage."""
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--manifest", type=Path, required=True)
    parser.add_argument("--stage", required=True, choices=("align-DNA", "recalibrate-BAM"))
    args = parser.parse_args()
    print(json.dumps(check_stage(args.manifest, args.stage)))


if __name__ == "__main__":
    main()
