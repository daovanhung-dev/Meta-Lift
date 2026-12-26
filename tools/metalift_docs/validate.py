#!/usr/bin/env python3
"""Validate the current Meta Lift documentation inventory without approving business content."""
from __future__ import annotations

import argparse
import json
import re
import subprocess
import sys
import urllib.parse
import xml.etree.ElementTree as ET
from datetime import date
from pathlib import Path

UML = {
    "UC": ("UC", "MetaLift_UseCase"),
    "AC": ("AC", "MetaLift_ActivityDiagram"),
    "SD": ("SD", "MetaLift_SequenceDiagram"),
    "Class": ("Class", "MetaLift_ClassDiagram"),
}
CODE_PATTERNS = {
    "UC": re.compile(r"\bUC-[A-Z]\d{2}\b"),
    "AC": re.compile(r"\bAC-\d{2}\.\d{2}\b"),
    "SD": re.compile(r"\bSD-\d{2}\.\d{2}\b"),
}
LINK_RE = re.compile(r"(?<!!)\[[^\]]*\]\(\s*(<[^>]+>|[^)\s]+)(?:\s+[^)]*)?\s*\)")
ISSUE_RE = re.compile(r"\bOI-[A-Z0-9-]+\b")


def markdown_without_code(text: str) -> str:
    lines: list[str] = []
    in_fence = False
    fence_marker = ""
    tick = chr(96)
    for line in text.splitlines():
        marker = re.match(r"^\s*(§{3,}|~{3,})", line.replace(tick, "§"))
        if marker:
            token = marker.group(1)[0]
            if not in_fence:
                in_fence = True
                fence_marker = token
            elif token == fence_marker:
                in_fence = False
                fence_marker = ""
            lines.append("")
            continue
        lines.append("" if in_fence else line)
    visible = "\n".join(lines)
    inline = re.compile("(" + re.escape(tick) + r"+)[^" + re.escape(tick) + r"\n]*\1")
    return inline.sub("", visible)


def heading_anchors(text: str) -> set[str]:
    anchors: set[str] = set()
    counts: dict[str, int] = {}
    for explicit in re.findall(r"""(?:id|name)=["']([^"']+)["']""", text, flags=re.I):
        anchors.add(urllib.parse.unquote(explicit).casefold())
    tick = chr(96)
    for line in text.splitlines():
        match = re.match(r"^\s{0,3}#{1,6}\s+(.+?)\s*#*\s*$", line)
        if not match:
            continue
        title = re.sub(r"<[^>]+>", "", match.group(1))
        title = re.sub("[" + re.escape(tick) + r"*_~]", "", title).strip().casefold()
        title = re.sub(r"[^\w\- ]", "", title, flags=re.UNICODE)
        base = re.sub(r"\s+", "-", title)
        count = counts.get(base, 0)
        counts[base] = count + 1
        anchors.add(base if count == 0 else f"{base}-{count}")
    return anchors


def check_links(markdown: Path, root: Path) -> list[str]:
    issues: list[str] = []
    try:
        raw = markdown.read_text(encoding="utf-8")
    except (OSError, UnicodeDecodeError) as exc:
        return [f"{markdown.relative_to(root)}: cannot read Markdown: {exc}"]
    visible = markdown_without_code(raw)
    anchors_cache: dict[Path, set[str]] = {}
    for match in LINK_RE.finditer(visible):
        target = match.group(1).strip("<>")
        parts = urllib.parse.urlsplit(target)
        if parts.scheme or parts.netloc:
            continue
        rel_path = urllib.parse.unquote(parts.path)
        candidate = (markdown.parent / rel_path).resolve() if rel_path else markdown.resolve()
        try:
            candidate.relative_to(root.resolve())
        except ValueError:
            issues.append(f"{markdown.relative_to(root)}: link leaves workspace: {target}")
            continue
        if not candidate.exists():
            issues.append(f"{markdown.relative_to(root)}: missing local target {target}")
            continue
        if candidate.is_file() and parts.fragment and candidate.suffix.lower() in {".md", ".markdown"}:
            anchors = anchors_cache.setdefault(
                candidate, heading_anchors(candidate.read_text(encoding="utf-8"))
            )
            fragment = urllib.parse.unquote(parts.fragment).casefold()
            if fragment not in anchors:
                issues.append(f"{markdown.relative_to(root)}: missing anchor {target}")
    return issues


def validate_drawio_file(path: Path) -> list[str]:
    """Validate page, cell, parent, geometry and edge references in one Draw.io file."""
    try:
        root = ET.parse(path).getroot()
    except (ET.ParseError, OSError) as exc:
        return [f"cannot parse XML: {exc}"]
    if root.tag != "mxfile":
        return [f"expected mxfile root, got {root.tag}"]
    pages = root.findall("diagram")
    if not pages:
        return ["mxfile has no diagram pages"]
    issues: list[str] = []
    page_ids = [page.get("id") for page in pages]
    if any(page_id is None for page_id in page_ids):
        issues.append("diagram page without id")
    repeated_pages = sorted({str(item) for item in page_ids if item and page_ids.count(item) > 1})
    if repeated_pages:
        issues.append(f"duplicate page IDs {repeated_pages}")
    for page in pages:
        page_id = page.get("id", "<no-id>")
        cell_root = page.find("mxGraphModel/root")
        if page.find("mxGraphModel") is None or cell_root is None:
            issues.append(f"{page_id}: missing mxGraphModel/root")
            continue
        cells = cell_root.findall("mxCell")
        ids = [cell.get("id") for cell in cells]
        if any(cell_id is None for cell_id in ids):
            issues.append(f"{page_id}: cell without id")
        duplicates = sorted({str(item) for item in ids if item and ids.count(item) > 1})
        if duplicates:
            issues.append(f"{page_id}: duplicate cell IDs {duplicates}")
        by_id = {cell.get("id"): cell for cell in cells}
        for cell in cells:
            cell_id = cell.get("id", "<no-id>")
            parent = cell.get("parent")
            if parent and parent not in by_id:
                issues.append(f"{page_id}/{cell_id}: missing parent {parent}")
            geometry = cell.find("mxGeometry")
            if geometry is not None:
                for node in [geometry, *geometry.findall(".//mxPoint")]:
                    for attr in ("x", "y", "width", "height"):
                        raw = node.get(attr)
                        if raw is None:
                            continue
                        try:
                            number = float(raw)
                        except ValueError:
                            issues.append(f"{page_id}/{cell_id}: nonnumeric geometry {attr}={raw!r}")
                            continue
                        if number != number or number in (float("inf"), float("-inf")):
                            issues.append(f"{page_id}/{cell_id}: nonfinite geometry {attr}={raw!r}")
            if cell.get("edge") == "1":
                source, target = cell.get("source"), cell.get("target")
                if source and source not in by_id:
                    issues.append(f"{page_id}/{cell_id}: dangling edge source {source}")
                if target and target not in by_id:
                    issues.append(f"{page_id}/{cell_id}: dangling edge target {target}")
                if bool(source) != bool(target):
                    issues.append(f"{page_id}/{cell_id}: only one of source/target is set")
                if not source and not target:
                    points = geometry.findall("mxPoint") if geometry is not None else []
                    has_source = any(point.get("as") == "sourcePoint" for point in points)
                    has_target = any(point.get("as") == "targetPoint" for point in points)
                    if not (has_source and has_target):
                        issues.append(f"{page_id}/{cell_id}: coordinate-only edge lacks source/target points")
    return issues


def page_ids(path: Path) -> list[str]:
    return [page.get("id", "") for page in ET.parse(path).getroot().findall("diagram")]


def all_cell_values(path: Path) -> str:
    tree = ET.parse(path)
    return "\n".join(
        cell.get("value", "")
        for page in tree.getroot().findall("diagram")
        for cell in page.findall("mxGraphModel/root/mxCell")
    )


def diagram_inventory(path: Path, category: str) -> dict[str, set[str]]:
    tree = ET.parse(path)
    values = all_cell_values(path)
    inventory: dict[str, set[str]] = {category: set()}
    if category in CODE_PATTERNS:
        inventory[category] = set(CODE_PATTERNS[category].findall(values))
    if category == "Class":
        cells = [
            cell for page in tree.getroot().findall("diagram")
            for cell in page.findall("mxGraphModel/root/mxCell")
        ]
        inventory["Class"] = {
            cell.get("id", "") for cell in cells
            if cell.get("vertex") == "1" and re.fullmatch(r"CL-\d{2}", cell.get("id", ""))
        }
        inventory["Relation"] = {
            cell.get("id", "") for cell in cells
            if cell.get("edge") == "1" and re.fullmatch(r"R-\d{2}", cell.get("id", ""))
        }
    if category == "SD":
        tree_root = tree.getroot()
        cells = [
            cell for page in tree_root.findall("diagram")
            for cell in page.findall("mxGraphModel/root/mxCell")
        ]
        inventory["Message"] = {
            cell.get("id", "") for cell in cells
            if cell.get("edge") == "1" and re.fullmatch(r"SD-\d{2}\.\d{2}", cell.get("id", ""))
        }
        inventory["Fragment"] = {
            f"{page.get('id')}:{match.group(1)}"
            for page in tree_root.findall("diagram")
            for cell in page.findall("mxGraphModel/root/mxCell")
            if cell.get("vertex") == "1"
            for match in [re.search(r"\b(?:par|opt|alt|loop) (F\d{2})\b", cell.get("value", ""))]
            if match
        }
    return inventory


def collect_markdown(root: Path) -> list[Path]:
    candidates = list((root / "docs").rglob("*.md"))
    candidates.extend([
        root / "AGENTS.md",
        root / ".agents/INDEX.md",
        root / ".agents/workflows/project-workflow.md",
        root / "tools/metalift_docs/README.md",
    ])
    return sorted({path.resolve() for path in candidates if path.is_file()})


def ensure_render_review(root: Path) -> Path:
    path = root / "docs/verification/RenderReview.md"
    if path.exists():
        return path
    rows = []
    diagram_paths = [
        *(f"docs/diagrams/{folder}/{stem}_v1.2.drawio" for folder, stem in UML.values()),
        "docs/diagrams/State/MetaLift_StateMachine_v1.2.drawio",
    ]
    for rel in diagram_paths:
        diagram = root / rel
        if diagram.is_file():
            for page in ET.parse(diagram).getroot().findall("diagram"):
                rows.append(
                    f"| {rel} | {page.get('id', '')} | {page.get('name', '')} | BLOCKED | "
                    "Workspace chưa có bằng chứng render trực quan. |"
                )
    content = [
        "# Review Trực quan Draw.io", "",
        "**Trạng thái tổng thể:** BLOCKED", "",
        "Kiểm tra XML không chứng minh được khả năng đọc bố cục. Chưa có bằng chứng review bằng renderer tại thời điểm tạo hồ sơ này.",
        "", "| File | Page ID | Tên trang | Trạng thái | Bằng chứng / giới hạn |",
        "|---|---|---|---|---|", *rows, "",
    ]
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text("\n".join(content), encoding="utf-8")
    return path


def requirement_ids(path: Path) -> set[str]:
    return set(re.findall(r"(?m)^\|\s*(REQ-[A-Z]\d{2})\s*\|", path.read_text(encoding="utf-8")))


def trace_reference_issues(root: Path, trace_path: Path, test_path: Path) -> tuple[list[str], dict[str, int]]:
    trace = trace_path.read_text(encoding="utf-8")
    definitions: dict[str, set[str]] = {}
    for category, (folder, stem) in UML.items():
        path = root / f"docs/diagrams/{folder}/{stem}_v1.2.drawio"
        if not path.is_file():
            continue
        inventory = diagram_inventory(path, category)
        if category == "UC":
            definitions["UC"] = inventory["UC"]
        elif category == "AC":
            definitions["AC"] = inventory["AC"]
            definitions["AC_PAGE"] = {
                f"AC-{page_id[-2:]}" for page_id in page_ids(path)
                if re.fullmatch(r"ac-\d{2}", page_id)
            }
        elif category == "Class":
            definitions["CL"] = inventory["Class"]
        elif category == "SD":
            definitions["SD_PAGE"] = {
                page_id.upper() for page_id in page_ids(path)
                if re.fullmatch(r"SD-\d{2}", page_id, flags=re.I)
            }
    br_path = root / "docs/business/BusinessRules.md"
    definitions["BR"] = (
        set(re.findall(r"(?m)^\|\s*(BR-\d{2})\s*\|", br_path.read_text(encoding="utf-8")))
        if br_path.is_file() else set()
    )
    definitions["TC"] = (
        set(re.findall(r"(?m)^\|\s*(TC-[A-Z]\d{2})\s*\|", test_path.read_text(encoding="utf-8")))
        if test_path.is_file() else set()
    )
    referenced = {
        "UC": set(re.findall(r"\bUC-[A-Z]\d{2}\b", trace)),
        "BR": set(re.findall(r"\bBR-\d{2}\b", trace)),
        "AC": set(re.findall(r"\bAC-\d{2}\.\d{2}\b", trace)),
        "AC_PAGE": set(re.findall(r"\bAC-\d{2}\b", trace)),
        "SD_PAGE": set(re.findall(r"\bSD-\d{2}\b", trace)),
        "CL": set(re.findall(r"\bCL-\d{2}\b", trace)),
        "TC": set(re.findall(r"\bTC-[A-Z]\d{2}\b", trace)),
    }
    issues = []
    for kind, refs in referenced.items():
        missing = sorted(refs - definitions.get(kind, set()))
        if missing:
            issues.append(f"{kind}: undefined references {missing}")
    counts = {f"{kind.lower()}_references": len(refs) for kind, refs in referenced.items()}
    return issues, counts


def uml_markdown_mapping_issues(root: Path) -> tuple[list[str], dict[str, int]]:
    issues: list[str] = []
    counts: dict[str, int] = {}
    paths = {
        category: root / f"docs/diagrams/{folder}/{stem}_v1.2"
        for category, (folder, stem) in UML.items()
    }
    md = {category: Path(str(path) + ".md").read_text(encoding="utf-8")
          for category, path in paths.items()}
    xml = {category: diagram_inventory(Path(str(path) + ".drawio"), category)
           for category, path in paths.items()}

    md_codes = {
        "UC": set(CODE_PATTERNS["UC"].findall(md["UC"])),
        "AC": set(CODE_PATTERNS["AC"].findall(md["AC"])),
        "SD": set(CODE_PATTERNS["SD"].findall(md["SD"])),
        "Class": set(re.findall(r"\bCL-\d{2}\b", md["Class"])),
        "Relation": set(re.findall(r"\bR-\d{2}\b", md["Class"])),
    }
    xml_codes = {
        "UC": xml["UC"]["UC"],
        "AC": xml["AC"]["AC"],
        "SD": xml["SD"]["Message"],
        "Class": xml["Class"]["Class"],
        "Relation": xml["Class"]["Relation"],
    }
    for kind, defined in xml_codes.items():
        if md_codes[kind] != defined:
            issues.append(
                f"{kind}: Markdown/Draw.io ID mismatch; "
                f"missing in Markdown={sorted(defined - md_codes[kind])}, "
                f"missing in Draw.io={sorted(md_codes[kind] - defined)}"
            )
        counts[f"{kind.lower()}_markdown_ids"] = len(md_codes[kind])

    uc_codes = xml_codes["UC"]
    uc_refs_in_sd = set(CODE_PATTERNS["UC"].findall(md["SD"]))
    uc_refs_in_class = set(CODE_PATTERNS["UC"].findall(md["Class"]))
    if uc_refs_in_sd != uc_codes:
        issues.append(f"Sequence UC mapping differs: {sorted(uc_codes ^ uc_refs_in_sd)}")
    if uc_refs_in_class != uc_codes:
        issues.append(f"Class UC mapping differs: {sorted(uc_codes ^ uc_refs_in_class)}")
    counts["use_cases_mapped_to_sequence"] = len(uc_refs_in_sd)
    counts["use_cases_mapped_to_class"] = len(uc_refs_in_class)

    mapped_ucs: set[str] = set()
    mapped_actions: set[str] = set()
    for line in md["AC"].splitlines():
        if not line.startswith("| UC-"):
            continue
        columns = [column.strip() for column in line.strip("|").split("|")]
        if len(columns) < 3:
            continue
        mapped_ucs.add(columns[0])
        mapped_actions.update(CODE_PATTERNS["AC"].findall(columns[2]))
    detailed_actions = {
        code for code in xml_codes["AC"] if not code.startswith("AC-01.")
    }
    if mapped_ucs != uc_codes:
        issues.append(f"Activity Use Case map differs: {sorted(uc_codes ^ mapped_ucs)}")
    if mapped_actions != detailed_actions:
        issues.append(
            f"Activity detailed action map differs; "
            f"unmapped={sorted(detailed_actions - mapped_actions)}, "
            f"unknown={sorted(mapped_actions - detailed_actions)}"
        )
    counts["detailed_actions_mapped_to_use_case"] = len(mapped_actions)
    return issues, counts


def validate_workspace(root: Path) -> dict:
    root = root.resolve()
    checks: list[dict] = []

    def add(name: str, issues: list[str], detail: str) -> None:
        checks.append({"name": name, "status": "PASS" if not issues else "FAIL",
                       "detail": detail, "issues": issues})

    drawio_paths = sorted((root / "docs").rglob("*.drawio"))
    xml_issues = []
    for path in drawio_paths:
        xml_issues.extend(
            f"{path.relative_to(root)}: {issue}" for issue in validate_drawio_file(path)
        )
    add("Draw.io XML structure", xml_issues, f"{len(drawio_paths)} Draw.io files scanned")

    pair_issues = []
    counts: dict[str, int] = {"drawio_files": len(drawio_paths)}
    for category, (folder, stem) in UML.items():
        old_path = root / f"docs/diagrams/{folder}/{stem}_v1.1.drawio"
        md_path = root / f"docs/diagrams/{folder}/{stem}_v1.2.md"
        new_path = root / f"docs/diagrams/{folder}/{stem}_v1.2.drawio"
        if not old_path.is_file() or not md_path.is_file() or not new_path.is_file():
            pair_issues.append(f"{category}: missing V1.1 source or V1.2 Markdown/Draw.io pair")
            continue
        old_pages, new_pages = page_ids(old_path), page_ids(new_path)
        if not new_pages or new_pages[0] != "review-notice":
            pair_issues.append(f"{category}: provenance notice is not the first V1.2 page")
        if new_pages[1:] != old_pages:
            pair_issues.append(f"{category}: inherited V1.1 page order/IDs changed")
        text = md_path.read_text(encoding="utf-8")
        for required in ("1.2 ứng viên rà soát", "OI-QA-001", f"{stem}_v1.2.drawio"):
            if required not in text:
                pair_issues.append(f"{category}: Markdown omits required marker {required}")
        notice_text = all_cell_values(new_path).casefold()
        if "nguồn chưa xác minh" not in notice_text or "không phải phê duyệt" not in notice_text:
            pair_issues.append(f"{category}: Draw.io provenance warning missing")
        old_codes, new_codes = diagram_inventory(old_path, category), diagram_inventory(new_path, category)
        for inventory_name, codes in old_codes.items():
            if new_codes.get(inventory_name) != codes:
                pair_issues.append(f"{category}: inherited {inventory_name} inventory differs from V1.1")
            counts[f"{category.lower()}_{inventory_name.lower()}"] = len(codes)
        counts[f"{category.lower()}_pages_v1_1"] = len(old_pages)
        counts[f"{category.lower()}_pages_v1_2"] = len(new_pages)
    state = root / "docs/diagrams/State/MetaLift_StateMachine_v1.2.drawio"
    if state.is_file():
        counts["state_pages"] = len(page_ids(state))
    else:
        pair_issues.append("State overview Draw.io file is missing")
    add("V1.2 Markdown/Draw.io parity", pair_issues, "Four inherited UML pairs and one state overview checked")

    req_path = root / "docs/business/Requirements.md"
    trace_path = root / "docs/governance/TraceabilityMatrix.md"
    test_path = root / "docs/testing/TestSpecification.md"
    ids_issues = []
    reqs = requirement_ids(req_path) if req_path.is_file() else set()
    trace_reqs = (
        set(re.findall(r"(?m)^\|\s*(REQ-[A-Z]\d{2})\s*\|", trace_path.read_text(encoding="utf-8")))
        if trace_path.is_file() else set()
    )
    tests_reqs = (
        set(re.findall(r"(?m)^\|\s*TC-[A-Z]\d{2}\s*\|\s*(REQ-[A-Z]\d{2})\s*\|",
                       test_path.read_text(encoding="utf-8")))
        if test_path.is_file() else set()
    )
    for name, values in (("traceability", trace_reqs), ("test specification", tests_reqs)):
        missing, extra = sorted(reqs - values), sorted(values - reqs)
        if missing:
            ids_issues.append(f"{name} missing requirements {missing}")
        if extra:
            ids_issues.append(f"{name} has unknown requirements {extra}")
    for rel in ("docs/business/Requirements.md", "docs/business/BusinessRules.md"):
        path = root / rel
        if path.is_file():
            code = "REQ" if "Requirements" in path.name else "BR"
            pattern = rf"(?m)^\|\s*({code}-[A-Z]?\d{{2}})\s*\|"
            found = re.findall(pattern, path.read_text(encoding="utf-8"))
            duplicates = sorted({item for item in found if found.count(item) > 1})
            if duplicates:
                ids_issues.append(f"{rel}: duplicate defined IDs {duplicates}")
    counts["requirements_defined"] = len(reqs)
    counts["requirements_traceable"] = len(reqs & trace_reqs)
    counts["requirements_with_test_case"] = len(reqs & tests_reqs)
    add("Requirement, traceability and test IDs", ids_issues,
        f"{len(reqs)} requirement IDs; trace and case maps checked")

    reference_issues, reference_counts = trace_reference_issues(root, trace_path, test_path)
    counts.update(reference_counts)
    add("Traceability references resolve", reference_issues,
        "BR, UC, Activity, Sequence-page, Class and Test Case references checked")

    uml_issues, uml_counts = uml_markdown_mapping_issues(root)
    counts.update(uml_counts)
    add("Cross-document UML mapping", uml_issues,
        "Markdown IDs match Draw.io; all UC and detailed Activity mappings resolve")

    markdown_paths = collect_markdown(root)
    link_issues = []
    for path in markdown_paths:
        link_issues.extend(check_links(path, root))
    counts["markdown_files_checked"] = len(markdown_paths)
    counts["broken_local_links"] = len(link_issues)
    add("Local Markdown links", link_issues, f"{len(markdown_paths)} Markdown files checked")

    issue_file = root / "docs/governance/OpenIssues.md"
    issue_defs = set()
    if issue_file.is_file():
        issue_defs = set(re.findall(
            r"(?m)^##\s+(OI-[A-Z0-9-]+)\b", issue_file.read_text(encoding="utf-8")
        ))
    issue_refs: set[str] = set()
    for path in markdown_paths:
        issue_refs.update(ISSUE_RE.findall(path.read_text(encoding="utf-8")))
    unresolved = sorted(issue_refs - issue_defs)
    add("Open issue references",
        [f"undefined issue references {unresolved}"] if unresolved else [],
        f"{len(issue_defs)} issue records; referenced IDs resolve")
    counts["open_issue_references"] = len(issue_refs)
    counts["open_issues_defined"] = len(issue_defs)

    render_path = ensure_render_review(root)
    render_text = render_path.read_text(encoding="utf-8")
    expected_pages = []
    diagram_paths = [
        *(f"docs/diagrams/{folder}/{stem}_v1.2.drawio" for folder, stem in UML.values()),
        "docs/diagrams/State/MetaLift_StateMachine_v1.2.drawio",
    ]
    for rel in diagram_paths:
        path = root / rel
        if path.is_file():
            expected_pages.extend((rel, page.get("id", ""))
                                  for page in ET.parse(path).getroot().findall("diagram"))
    rows = re.findall(
        r"(?m)^\| (docs/[^|]+) \| ([^|]+) \| ([^|]+) \| (PASS|BLOCKED|FAIL) \|",
        render_text,
    )
    actual_page_keys = [(file.strip(), page.strip()) for file, page, _, _ in rows]
    expected_set, actual_set = set(expected_pages), set(actual_page_keys)
    render_issues = []
    if expected_set != actual_set:
        render_issues.append(
            f"render review page inventory mismatch: missing={sorted(expected_set - actual_set)}, "
            f"extra={sorted(actual_set - expected_set)}"
        )
    if any(status == "FAIL" for _, _, _, status in rows):
        render_issues.append("one or more render reviews are marked FAIL")
    visual_status = (
        "PASS" if len(rows) == len(expected_pages) and rows and all(row[3] == "PASS" for row in rows)
        else "BLOCKED"
    )
    counts["render_pages"] = len(expected_pages)
    counts["render_pages_pass"] = sum(1 for row in rows if row[3] == "PASS")
    add("Render review inventory", render_issues, f"{len(rows)}/{len(expected_pages)} current pages recorded")

    p0_count = 0
    if issue_file.is_file():
        p0_count = len(re.findall(
            r"(?m)^\|\s*OI-[A-Z0-9-]+\s*\|\s*P0\s*\|\s*OPEN\s*\|",
            issue_file.read_text(encoding="utf-8"),
        ))
    overall = "PASS" if all(item["status"] == "PASS" for item in checks) else "FAIL"
    release_gate = "BLOCKED" if p0_count or visual_status != "PASS" else "REVIEW_REQUIRED"
    return {
        "project": "Meta Lift",
        "checked_on": date.today().isoformat(),
        "document_candidate": "V1.2",
        "overall_status": overall,
        "release_status": release_gate,
        "render_status": visual_status,
        "p0_open_issue_count": p0_count,
        "counts": counts,
        "checks": checks,
        "limitations": [
            "A structural pass does not verify business decisions or production behavior.",
            "Q01-Q13 source records are not present in this checkout.",
            "No visual renderer evidence or business approval is recorded.",
        ],
    }


def write_qa_report(root: Path, result: dict) -> None:
    counts = result["counts"]
    rows = "\n".join(
        f"| {item['name']} | {item['status']} | {item['detail']} |"
        for item in result["checks"]
    )
    content = f"""# Kiểm định Tài liệu — Meta Lift V1.2

**Ngày kiểm tra:** {result['checked_on']} · **Kiểm định cấu trúc:** {result['overall_status']} · **Release status:** {result['release_status']}

| Hạng mục | Trạng thái | Phạm vi bằng chứng |
|---|---|---|
{rows}

## Kiểm kê

- Markdown đã kiểm tra: {counts.get('markdown_files_checked', 0)}
- Draw.io đã kiểm tra: {counts.get('drawio_files', 0)}
- Requirement có mã / được truy vết: {counts.get('requirements_defined', 0)} / {counts.get('requirements_traceable', 0)}
- Requirement có test case record: {counts.get('requirements_with_test_case', 0)}
- Link nội bộ bị hỏng: {counts.get('broken_local_links', 0)}
- Trang được review trực quan PASS: {counts.get('render_pages_pass', 0)} / {counts.get('render_pages', 0)}
- Issue P0 đang OPEN: {result['p0_open_issue_count']}

PASS cấu trúc không có nghĩa đã duyệt nghiệp vụ, nghiệm thu trực quan hoặc sẵn sàng production. Xem [Render Review](RenderReview.md), [Open Issues](../governance/OpenIssues.md) và [Readiness Matrix](../governance/ReadinessMatrix.md).
"""
    (root / "docs/verification/QAReport.md").write_text(content, encoding="utf-8")


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--root", type=Path, default=Path(__file__).resolve().parents[2])
    parser.add_argument("--json", type=Path, help="Optional output path for the verification result")
    parser.add_argument("--skip-self-tests", action="store_true")
    args = parser.parse_args()
    root = args.root.resolve()
    result = validate_workspace(root)
    if not args.skip_self_tests:
        run = subprocess.run(
            [sys.executable, "-m", "unittest", "tools.metalift_docs.test_validate"],
            cwd=root, capture_output=True, text=True,
        )
        output = run.stdout + "\n" + run.stderr
        match = re.search(r"Ran (\d+) tests?", output)
        test_count = int(match.group(1)) if match else 0
        result["self_tests"] = {
            "status": "PASS" if run.returncode == 0 and test_count else "FAIL",
            "tests_run": test_count,
            "command": "python -m unittest tools.metalift_docs.test_validate",
            "output": output.strip(),
        }
        if result["self_tests"]["status"] != "PASS":
            result["overall_status"] = "FAIL"
    output_path = args.json or root / "docs/verification/VerificationResults.json"
    output_path.parent.mkdir(parents=True, exist_ok=True)
    output_path.write_text(json.dumps(result, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
    write_qa_report(root, result)
    print(json.dumps({
        "overall_status": result["overall_status"],
        "release_status": result["release_status"],
        "render_status": result["render_status"],
        "counts": result["counts"],
        "self_tests": result.get("self_tests", {"status": "SKIPPED"}),
    }, ensure_ascii=False, indent=2))
    return 0 if result["overall_status"] == "PASS" else 1


if __name__ == "__main__":
    raise SystemExit(main())
