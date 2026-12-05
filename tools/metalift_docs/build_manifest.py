#!/usr/bin/env python3
"""Create the Meta Lift documentation baseline manifest."""
from __future__ import annotations

import argparse
import hashlib
import json
import xml.etree.ElementTree as ET
from datetime import datetime
from pathlib import Path
from zoneinfo import ZoneInfo


EXCLUDED = {
    "docs/diagrams/verification/BaselineManifest.json",
    "docs/diagrams/verification/VerificationResults.json",
    # Dynamic control records remain outside the frozen content digest.
    "docs/diagrams/ApprovalRecord.md",
    "docs/diagrams/verification/AcceptanceChecklist.md",
}


def sha256(path: Path) -> str:
    digest = hashlib.sha256()
    with path.open("rb") as source:
        for chunk in iter(lambda: source.read(1024 * 1024), b""):
            digest.update(chunk)
    return digest.hexdigest()


def collect_files(root: Path) -> list[Path]:
    candidates = [
        *(root / "docs/diagrams").rglob("*.md"),
        *(root / "docs/diagrams").rglob("*.drawio"),
        *(root / "docs/diagrams").rglob("*.json"),
        root / "docs/bd.md",
        root / "docs/tasks/MetaLift_OpenQuestions_For_Confirmation.md",
        root / "docs/tasks/Responses/Q03.md",
        *(root / "tools/metalift_docs").glob("*.py"),
        root / "tools/metalift_docs/README.md",
    ]
    unique = {path.resolve() for path in candidates if path.is_file()}
    return sorted(
        (path for path in unique if path.relative_to(root.resolve()).as_posix() not in EXCLUDED),
        key=lambda path: path.relative_to(root.resolve()).as_posix(),
    )


def build_manifest(root: Path) -> dict:
    root = root.resolve()
    files = collect_files(root)
    protected = [
        root / "docs/bd.md",
        *(root / f"docs/diagrams/{folder}/{stem}_v1.0.{suffix}"
          for folder, stem in (
              ("UC", "MetaLift_UseCase"),
              ("AC", "MetaLift_ActivityDiagram"),
              ("Class", "MetaLift_ClassDiagram"),
              ("SD", "MetaLift_SequenceDiagram"),
          )
          for suffix in ("md", "drawio")),
    ]
    protected_entries = []
    included = {path.relative_to(root).as_posix(): path for path in files}
    for path in protected:
        rel = path.relative_to(root).as_posix()
        protected_entries.append({
            "path": rel,
            "sha256": sha256(path) if path.is_file() else None,
            "included": rel in included,
            "exists": path.is_file(),
        })
    verification_path = root / "docs/diagrams/verification/VerificationResults.json"
    verification = {}
    if verification_path.is_file():
        try:
            verification = json.loads(verification_path.read_text(encoding="utf-8"))
        except json.JSONDecodeError:
            verification = {}

    diagram_pages = {}
    for category, folder, stem in (
        ("UC", "UC", "MetaLift_UseCase_v1.1"),
        ("AC", "AC", "MetaLift_ActivityDiagram_v1.1"),
        ("Class", "Class", "MetaLift_ClassDiagram_v1.1"),
        ("SD", "SD", "MetaLift_SequenceDiagram_v1.1"),
    ):
        path = root / "docs/diagrams" / folder / f"{stem}.drawio"
        try:
            diagram_pages[category] = len(ET.parse(path).getroot().findall("diagram"))
        except (OSError, ET.ParseError):
            diagram_pages[category] = None

    structural_state = (
        "PASS"
        if verification.get("overall_status") == "PASS" and verification.get("self_tests", {}).get("status") == "PASS"
        else "RUN REQUIRED"
    )
    render_state = verification.get("render_status", "NOT_RUN")
    return {
        "manifest_version": 1,
        "baseline_id": "META-LIFT-DOCS-REVIEW-CANDIDATE-2026-12-05",
        "status": "REVIEW_CANDIDATE",
        "document_version": "1.1",
        "release_scope": "logical-design",
        "generated_at": datetime.now(ZoneInfo("Asia/Ho_Chi_Minh")).isoformat(timespec="seconds"),
        "source_of_truth": "docs/bd.md",
        "document_ids": {
            "BD": "ML-BD-01",
            "UC": "ML-UC-01",
            "AC": "ML-AC-01",
            "Class": "ML-CD-01",
            "SD": "ML-SD-01",
        },
        "diagram_pages": diagram_pages,
        "release_gates": {
            "structural_validation": structural_state,
            "visual_review": render_state,
            "approval_record": "docs/diagrams/ApprovalRecord.md (control record, outside content digest)",
        },
        "validation": {
            "checked_on": verification.get("checked_on"),
            "overall_status": verification.get("overall_status", "NOT_RUN"),
            "render_status": verification.get("render_status", "NOT_RUN"),
            "counts": verification.get("counts", {}),
            "self_tests": verification.get("self_tests", {}),
        },
        "source_hashes": {item["path"]: item["sha256"] for item in protected_entries},
        "protected_sources": protected_entries,
        "files": [
            {"path": path.relative_to(root).as_posix(), "size_bytes": path.stat().st_size, "sha256": sha256(path)}
            for path in files
        ],
    }


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--root", type=Path, default=Path(__file__).resolve().parents[2])
    parser.add_argument(
        "--output",
        type=Path,
        default=Path("docs/diagrams/verification/BaselineManifest.json"),
    )
    args = parser.parse_args()
    root = args.root.resolve()
    output = args.output if args.output.is_absolute() else root / args.output
    output.parent.mkdir(parents=True, exist_ok=True)
    manifest = build_manifest(root)
    output.write_text(json.dumps(manifest, indent=2, ensure_ascii=False) + "\n", encoding="utf-8")
    print(f"Manifest written: {output.relative_to(root)}")
    print(f"Files recorded: {len(manifest['files'])}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
