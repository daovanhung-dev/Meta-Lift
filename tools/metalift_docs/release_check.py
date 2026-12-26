#!/usr/bin/env python3
"""Report documentation review gates without granting release approval."""
from __future__ import annotations

import argparse
import json
from pathlib import Path

from tools.metalift_docs.build_manifest import collect_files, sha256
from tools.metalift_docs.validate import validate_workspace


def check_manifest(root: Path, manifest_path: Path) -> dict:
    try:
        manifest = json.loads(manifest_path.read_text(encoding="utf-8"))
    except (OSError, json.JSONDecodeError) as exc:
        return {"status": "FAIL", "issues": [f"cannot read manifest: {exc}"]}
    expected = {item.get("path"): item for item in manifest.get("files", [])}
    actual_paths = {
        path.relative_to(root).as_posix() for path in collect_files(root)
    }
    issues = []
    if set(expected) != actual_paths:
        issues.append(
            f"file inventory differs: missing={sorted(actual_paths - set(expected))}, "
            f"stale={sorted(set(expected) - actual_paths)}"
        )
    for rel, item in expected.items():
        path = root / rel
        if not path.is_file():
            issues.append(f"missing file: {rel}")
        elif path.stat().st_size != item.get("size_bytes") or sha256(path) != item.get("sha256"):
            issues.append(f"content changed after manifest: {rel}")
    return {"status": "PASS" if not issues else "FAIL", "issues": issues}


def run_release_check(root: Path) -> dict:
    root = root.resolve()
    validation = validate_workspace(root)
    manifest_path = root / "docs/verification/BaselineManifest.json"
    manifest = check_manifest(root, manifest_path)
    blockers = []
    if validation["overall_status"] != "PASS":
        blockers.append("documentation validation failed")
    if manifest["status"] != "PASS":
        blockers.append("manifest is missing, stale or inconsistent")
    if validation["p0_open_issue_count"]:
        blockers.append(f"{validation['p0_open_issue_count']} P0 issue(s) remain open")
    if validation["render_status"] != "PASS":
        blockers.append("visual render review is not PASS")
    blockers.append("authorized business approval is not recorded")
    status = "NOT_READY" if blockers else "REVIEW_REQUIRED"
    return {
        "status": status,
        "candidate": "V1.2",
        "approval_status": "NOT_RECORDED",
        "validation_status": validation["overall_status"],
        "render_status": validation["render_status"],
        "manifest_status": manifest["status"],
        "open_p0_issues": validation["p0_open_issue_count"],
        "blockers": blockers,
        "manifest_issues": manifest["issues"],
        "validation": validation,
    }


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--root", type=Path, default=Path(__file__).resolve().parents[2])
    args = parser.parse_args()
    result = run_release_check(args.root)
    print(json.dumps(result, ensure_ascii=False, indent=2))
    return 0 if result["status"] == "REVIEW_REQUIRED" else 2


if __name__ == "__main__":
    raise SystemExit(main())
