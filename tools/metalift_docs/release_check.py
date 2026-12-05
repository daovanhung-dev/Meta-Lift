#!/usr/bin/env python3
"""Report whether the Meta Lift candidate meets official-release gates."""
from __future__ import annotations

import json
import argparse
import re
import sys
from pathlib import Path

from tools.metalift_docs.build_manifest import sha256
from tools.metalift_docs.validate import EXPECTED_HASHES, validate_workspace


def _table_row(text: str, label: str) -> str:
    return next(
        (line for line in text.splitlines() if line.startswith(f"| {label} |")),
        "",
    )


def check_approval_manifest_digest(approval_text: str, actual_manifest_sha256: str | None) -> dict:
    """Compare the digest explicitly recorded for approval with manifest bytes."""
    row = _table_row(approval_text, "SHA-256 manifest")
    cells = [cell.strip() for cell in row.split("|")]
    recorded = cells[2].strip("`").lower() if len(cells) >= 4 else ""
    if not re.fullmatch(r"[0-9a-f]{64}", recorded):
        recorded = None
    actual = actual_manifest_sha256.lower() if actual_manifest_sha256 else None
    return {
        "status": "PASS" if recorded is not None and actual is not None and recorded == actual else "FAIL",
        "recorded_sha256": recorded,
        "actual_sha256": actual,
    }


def run_release_check(root: Path, target: str = "approved-baseline") -> dict:
    if target not in {"controlled-reference", "approved-baseline"}:
        raise ValueError(f"unsupported release target: {target}")
    root = root.resolve()
    structure = validate_workspace(root)
    source_checks = []
    for rel, expected in EXPECTED_HASHES.items():
        path = root / rel
        exists = path.is_file()
        actual = sha256(path) if exists else None
        source_checks.append({
            "path": rel,
            "status": "PASS" if actual == expected else "FAIL",
            "expected_sha256": expected,
            "actual_sha256": actual,
        })

    verification_path = root / "docs/diagrams/verification/VerificationResults.json"
    try:
        verification = json.loads(verification_path.read_text(encoding="utf-8"))
    except (OSError, json.JSONDecodeError):
        verification = {}
    verification_pass = (
        verification.get("overall_status") == "PASS"
        and verification.get("self_tests", {}).get("status") == "PASS"
    )

    manifest_path = root / "docs/diagrams/verification/BaselineManifest.json"
    manifest_issues = []
    try:
        manifest = json.loads(manifest_path.read_text(encoding="utf-8"))
        for item in manifest["files"]:
            path = root / item["path"]
            if not path.is_file() or sha256(path) != item["sha256"] or path.stat().st_size != item["size_bytes"]:
                manifest_issues.append(item["path"])
        manifest_pass = not manifest_issues
    except (OSError, KeyError, TypeError, json.JSONDecodeError):
        manifest = {}
        manifest_pass = False

    render_path = root / "docs/diagrams/verification/RenderReview.md"
    render_text = render_path.read_text(encoding="utf-8") if render_path.is_file() else ""
    approval_path = root / "docs/diagrams/ApprovalRecord.md"
    approval_text = approval_path.read_text(encoding="utf-8") if approval_path.is_file() else ""
    approval_digest_check = check_approval_manifest_digest(
        approval_text,
        sha256(manifest_path) if manifest_path.is_file() else None,
    )
    approval_digest_pass = approval_digest_check["status"] == "PASS"
    render_pass = "**Trạng thái tổng thể:** PASS" in render_text
    internal_release_line = _table_row(approval_text, "Cho phép phát hành tham chiếu nội bộ")
    internal_release_allowed = "| `APPROVED` |" in internal_release_line
    baseline_approval_line = _table_row(approval_text, "Phê duyệt baseline")
    baseline_approved = "| `APPROVED_BASELINE` |" in baseline_approval_line
    structural_status = structure.get("overall_status", structure.get("status", "UNKNOWN"))
    structural_pass = structural_status == "PASS" and verification_pass
    preservation_pass = all(item["status"] == "PASS" for item in source_checks)
    common_ready = structural_pass and preservation_pass and manifest_pass and approval_digest_pass and render_pass
    if target == "controlled-reference":
        approval_ready = internal_release_allowed
        approval_status = "APPROVED" if internal_release_allowed else "PENDING"
    else:
        approval_ready = baseline_approved
        approval_status = "APPROVED_BASELINE" if baseline_approved else "PENDING"
    release_ready = common_ready and approval_ready
    blockers = []
    if not structural_pass:
        blockers.append("structural validation failed")
    if not preservation_pass:
        blockers.append("protected source hash mismatch")
    if not verification_pass:
        blockers.append("current validator and self-test evidence is missing or failing")
    if not manifest_pass:
        blockers.append("baseline manifest is missing or does not match current files")
    if not approval_digest_pass:
        blockers.append("ApprovalRecord manifest digest is missing or does not match current manifest bytes")
    if not render_pass:
        blockers.append("visual review is not PASS")
    if target == "controlled-reference" and not internal_release_allowed:
        blockers.append("internal controlled-reference authorization is pending")
    if target == "approved-baseline" and not baseline_approved:
        blockers.append("baseline approval is pending")
    return {
        "status": "READY" if release_ready else "NOT READY",
        "target": target,
        "structural_status": structural_status,
        "source_preservation": "PASS" if preservation_pass else "FAIL",
        "render_review": "PASS" if render_pass else "BLOCKED/PENDING",
        "approval": approval_status,
        "manifest": "PASS" if manifest_pass else "FAIL",
        "approval_manifest_digest": approval_digest_check,
        "manifest_issues": manifest_issues,
        "blockers": blockers,
        "source_checks": source_checks,
        "validation": structure,
    }


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--root", type=Path, default=Path(__file__).resolve().parents[2],
                        help="Workspace root containing docs/diagrams and tools/metalift_docs")
    parser.add_argument("--target", choices=("controlled-reference", "approved-baseline"),
                        default="approved-baseline")
    args = parser.parse_args()
    result = run_release_check(args.root, args.target)
    print(json.dumps(result, indent=2, ensure_ascii=False))
    return 0 if result["status"] == "READY" else 2


if __name__ == "__main__":
    raise SystemExit(main())
