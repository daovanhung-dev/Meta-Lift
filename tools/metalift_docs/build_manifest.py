#!/usr/bin/env python3
"""Build a review-candidate inventory manifest for the current Meta Lift documentation."""
from __future__ import annotations

import argparse
import hashlib
import json
import re
import xml.etree.ElementTree as ET
from datetime import datetime
from pathlib import Path
from zoneinfo import ZoneInfo


EXCLUDED = {
    "docs/verification/BaselineManifest.json",
    "docs/verification/VerificationResults.json",
    "docs/verification/QAReport.md",
    "docs/verification/RenderReview.md",
}


def sha256(path: Path) -> str:
    digest = hashlib.sha256()
    with path.open("rb") as stream:
        for chunk in iter(lambda: stream.read(1024 * 1024), b""):
            digest.update(chunk)
    return digest.hexdigest()


def collect_files(root: Path) -> list[Path]:
    root = root.resolve()
    candidates = [
        root / ".agents/INDEX.md",
        *root.joinpath("docs").rglob("*.md"),
        *root.joinpath("docs").rglob("*.drawio"),
        *root.joinpath("tools/metalift_docs").glob("*.py"),
        root / "tools/metalift_docs/README.md",
    ]
    unique = {path.resolve() for path in candidates if path.is_file()}
    return sorted(
        (path for path in unique if path.relative_to(root).as_posix() not in EXCLUDED),
        key=lambda path: path.relative_to(root).as_posix(),
    )


def build_manifest(root: Path) -> dict:
    root = root.resolve()
    files = collect_files(root)
    verification_path = root / "docs/verification/VerificationResults.json"
    try:
        verification = json.loads(verification_path.read_text(encoding="utf-8"))
    except (OSError, json.JSONDecodeError):
        verification = {}
    diagram_pages = {}
    for path in sorted((root / "docs/diagrams").rglob("*.drawio")):
        try:
            diagram_pages[path.relative_to(root).as_posix()] = len(
                ET.parse(path).getroot().findall("diagram")
            )
        except (OSError, ET.ParseError):
            diagram_pages[path.relative_to(root).as_posix()] = None
    issue_path = root / "docs/governance/OpenIssues.md"
    issue_text = issue_path.read_text(encoding="utf-8") if issue_path.is_file() else ""
    open_p0 = len(re.findall(
        r"(?m)^\|\s*OI-[A-Z0-9-]+\s*\|\s*P0\s*\|\s*OPEN\s*\|", issue_text
    ))
    entries = [
        {
            "path": path.relative_to(root).as_posix(),
            "size_bytes": path.stat().st_size,
            "sha256": sha256(path),
        }
        for path in files
    ]
    return {
        "manifest_version": 2,
        "candidate_id": "META-LIFT-DOCS-V1.2-REVIEW",
        "document_version": "1.2",
        "status": "REVIEW_REQUIRED",
        "approval_status": "NOT_RECORDED",
        "generated_at": datetime.now(ZoneInfo("Asia/Ho_Chi_Minh")).isoformat(timespec="seconds"),
        "source_of_truth": "docs/bd/0.bd.md",
        "control_records_excluded_from_content_digest": sorted(EXCLUDED),
        "validation_snapshot": {
            "overall_status": verification.get("overall_status", "NOT_RUN"),
            "render_status": verification.get("render_status", "NOT_RUN"),
            "release_status": verification.get("release_status", "NOT_RUN"),
            "counts": verification.get("counts", {}),
            "open_p0_issues": open_p0,
        },
        "diagram_pages": diagram_pages,
        "files": entries,
    }


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--root", type=Path, default=Path(__file__).resolve().parents[2])
    parser.add_argument("--output", type=Path, default=Path("docs/verification/BaselineManifest.json"))
    args = parser.parse_args()
    root = args.root.resolve()
    output = args.output if args.output.is_absolute() else root / args.output
    output.parent.mkdir(parents=True, exist_ok=True)
    manifest = build_manifest(root)
    output.write_text(json.dumps(manifest, indent=2, ensure_ascii=False) + "\n", encoding="utf-8")
    print(f"Manifest written: {output.relative_to(root)}")
    print(f"Files recorded: {len(manifest['files'])}")
    print(f"Status: {manifest['status']}; approval is not recorded.")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
