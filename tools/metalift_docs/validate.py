#!/usr/bin/env python3
"""Structural and semantic checks for the Meta Lift V1.1 diagram set."""
from __future__ import annotations

import argparse
import json
import math
import re
import subprocess
import sys
import xml.etree.ElementTree as ET
from datetime import date
from pathlib import Path


SPECS = {
    "UC": ("UC", "MetaLift_UseCase_v1.1"),
    "AC": ("AC", "MetaLift_ActivityDiagram_v1.1"),
    "Class": ("Class", "MetaLift_ClassDiagram_v1.1"),
    "SD": ("SD", "MetaLift_SequenceDiagram_v1.1"),
}
EXPECTED_PAGES = {"UC": 9, "AC": 10, "Class": 11, "SD": 11}
EXPECTED_HASHES = {
    "docs/bd.md": "fd79ffd1ce8d326b7dee61c2dc543da975463accfb15e96d61d92196e795ddd7",
    "docs/diagrams/UC/MetaLift_UseCase_v1.0.drawio": "ec7db7498e6317b29b69bf69172be411986528aae004174cea2b9e57c66c77b3",
    "docs/diagrams/UC/MetaLift_UseCase_v1.0.md": "ccd979d9d8870958ee4712a0df130416ddb020a511447ed52970a7c69096d2d1",
    "docs/diagrams/AC/MetaLift_ActivityDiagram_v1.0.drawio": "e289cd3eca6a8c55f8ca08a7cfe0998b71be9494057b0ef339dd9f4950efa4dc",
    "docs/diagrams/AC/MetaLift_ActivityDiagram_v1.0.md": "e84b1a9541b5698ec041eaa22a362b75058ac8de811cab05e990098e723a2abf",
    "docs/diagrams/Class/MetaLift_ClassDiagram_v1.0.drawio": "a9fe3809343c7e6f91c917701d5a66714569b1ae731f40c48cd046d1baee8dc6",
    "docs/diagrams/Class/MetaLift_ClassDiagram_v1.0.md": "c00d7e6b38ef0c7cb75f9667e5848190ade92c27ba668e212abdfc1c2d579422",
    "docs/diagrams/SD/MetaLift_SequenceDiagram_v1.0.drawio": "3ab852299aaab7da775c979bb17582a3fe29d3ba49c07317994901a8da02580b",
    "docs/diagrams/SD/MetaLift_SequenceDiagram_v1.0.md": "c73fd4d1bb4bcfbfdf4857646e491ec76c4b08856e406a64e86c534bc429fe00",
}


def validate_drawio_file(path: Path) -> list[str]:
    """Return structural XML issues for one Draw.io mxfile."""
    try:
        root = ET.parse(path).getroot()
    except (ET.ParseError, OSError) as exc:
        return [f"cannot parse XML: {exc}"]
    issues: list[str] = []
    pages = root.findall("diagram")
    if not pages:
        return ["mxfile has no diagram pages"]
    for page in pages:
        page_id = page.get("id", "<no-id>")
        graph = page.find("mxGraphModel")
        cell_root = page.find("mxGraphModel/root")
        if graph is None or cell_root is None:
            issues.append(f"{page_id}: missing mxGraphModel/root")
            continue
        cells = cell_root.findall("mxCell")
        ids = [cell.get("id") for cell in cells]
        if any(cell_id is None for cell_id in ids):
            issues.append(f"{page_id}: cell without id")
        seen: set[str] = set()
        duplicates: set[str] = set()
        for cell_id in ids:
            if cell_id in seen:
                duplicates.add(str(cell_id))
            seen.add(str(cell_id))
        if duplicates:
            issues.append(f"{page_id}: duplicate cell IDs {sorted(duplicates)}")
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
                            value = float(raw)
                        except ValueError:
                            issues.append(f"{page_id}/{cell_id}: nonnumeric geometry {attr}={raw!r}")
                            continue
                        if not math.isfinite(value):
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


def page_cells(path: Path, page_id: str) -> dict[str, ET.Element]:
    root = ET.parse(path).getroot()
    page = next(page for page in root.findall("diagram") if page.get("id") == page_id)
    return {cell.get("id", ""): cell for cell in page.findall("mxGraphModel/root/mxCell")}


def drawio_text(path: Path) -> str:
    """Return all page cell labels for content checks that complement XML checks."""
    root = ET.parse(path).getroot()
    return "\n".join(
        cell.get("value", "")
        for page in root.findall("diagram")
        for cell in page.findall("mxGraphModel/root/mxCell")
    )


def edge_tuples(cells: dict[str, ET.Element]) -> list[tuple[str, str, str, str]]:
    result = []
    for cell in cells.values():
        if cell.get("edge") == "1":
            result.append((cell.get("id", ""), cell.get("source", ""), cell.get("target", ""), cell.get("value", "")))
    return result


def check_links(markdown: Path) -> list[str]:
    issues: list[str] = []
    for target in re.findall(r"(?<!!)\[[^\]]*\]\(([^)]+)\)", markdown.read_text(encoding="utf-8")):
        if target.startswith(("http://", "https://", "mailto:")) or target.startswith("#"):
            continue
        path = target.split("#", 1)[0]
        if not path:
            continue
        resolved = (markdown.parent / path).resolve()
        if not resolved.is_file():
            issues.append(f"{markdown.relative_to(markdown.parents[2])}: broken local link {target}")
    return issues


def check_semantics(root: Path) -> list[str]:
    issues: list[str] = []
    ac = root / "docs/diagrams/AC/MetaLift_ActivityDiagram_v1.1.drawio"
    ac02 = page_cells(ac, "ac-02")
    e02 = edge_tuples(ac02)
    required = {
        ("save", "fork"), ("fork", "score"), ("fork", "pot"), ("fork", "emotion"), ("fork", "q"),
        ("pot", "joinInsight"), ("emotion", "joinInsight"), ("joinInsight", "send"),
        ("q", "end"), ("q", "m"),
    }
    actual = {(src, dst) for _, src, dst, _ in e02}
    for pair in sorted(required - actual):
        issues.append(f"AC-02 missing flow {pair[0]} -> {pair[1]}")
    if not any(src == "q" and dst == "end" and "AC-03" in label for _, src, dst, label in e02):
        issues.append("AC-02 plan-ready branch does not point to AC-03")
    if not any("Sale không chờ" in cell.get("value", "") for cell in ac02.values()):
        issues.append("AC-02 missing nonblocking-analysis note")

    ac03 = page_cells(ac, "ac-03")
    e03 = edge_tuples(ac03)
    if ("photo", "photoValid") not in {(s, t) for _, s, t, _ in e03}:
        issues.append("AC-03 photo action is not followed by validity guard")
    if not any(s == "photoValid" and t == "confirm" and label == "[Có]" for _, s, t, label in e03):
        issues.append("AC-03 valid-photo branch does not reach confirmation")
    if not any(s == "photoValid" and t == "photoInvalidEnd" and "Q04" in label for _, s, t, label in e03):
        issues.append("AC-03 invalid-photo branch/Q04 boundary is missing")

    ac06 = page_cells(ac, "ac-06")
    e06 = edge_tuples(ac06)
    e06_pairs = {(s, t) for _, s, t, _ in e06}
    if not {("support", "assigned"), ("assigned", "view"), ("assigned", "support")} <= e06_pairs:
        issues.append("AC-06 assignment guard/continue-support flow is incomplete")
    if ("support", "view") in e06_pairs:
        issues.append("AC-06 still allows viewing technician info before assignment")

    ac07 = page_cells(ac, "ac-07")
    e07 = edge_tuples(ac07)
    if not {("gps", "gpsValid"), ("gpsValid", "measure"), ("gpsValid", "gpsNotValidEnd")} <= {(s, t) for _, s, t, _ in e07}:
        issues.append("AC-07 GPS validity branches are incomplete")
    if not any("Q08" in c.get("value", "") for c in ac07.values()):
        issues.append("AC-07 missing explicit Q08 boundary")

    ac08 = page_cells(ac, "ac-08")
    if "đã cấu hình" not in ac08["q"].get("value", "").lower() or "Đủ và hợp lệ" not in str(edge_tuples(ac08)):
        issues.append("AC-08 checklist configured/valid guard is missing")

    ac10 = page_cells(ac, "ac-10")
    e10 = edge_tuples(ac10)
    if not any("AC-10.02" in c.get("value", "") for c in ac10.values()):
        issues.append("AC-10 notification action AC-10.02 missing")
    if not any("AC-10.06" in c.get("value", "") for c in ac10.values()):
        issues.append("AC-10 optional request/wait action AC-10.06 missing")
    if not {("needsInstruction", "requestInstruction"), ("needsInstruction", "m")} <= {(s, t) for _, s, t, _ in e10}:
        issues.append("AC-10 does not distinguish notification from optional instruction request")

    sd = root / "docs/diagrams/SD/MetaLift_SequenceDiagram_v1.1.drawio"
    sd08 = page_cells(sd, "SD-08")
    y = {}
    for mid in ("SD-08.02", "SD-08.13", "SD-08.03", "SD-08.04", "SD-08.05"):
        g = sd08[mid].find("mxGeometry")
        points = g.findall("mxPoint") if g is not None else []
        y[mid] = min(float(p.get("y")) for p in points)
    if not y["SD-08.02"] < y["SD-08.13"] < y["SD-08.03"] < y["SD-08.04"] < y["SD-08.05"]:
        issues.append("SD-08.13 context is not before GPS and physical measurement")
    if "recordVisit" not in (root / "docs/diagrams/SD/MetaLift_SequenceDiagram_v1.1.md").read_text(encoding="utf-8"):
        issues.append("SD Markdown does not trace SD-08.13 to recordVisit")
    if "recordMeasurements" not in (root / "docs/diagrams/SD/MetaLift_SequenceDiagram_v1.1.md").read_text(encoding="utf-8"):
        issues.append("SD Markdown does not preserve physical measurement action")

    class_md = (root / "docs/diagrams/Class/MetaLift_ClassDiagram_v1.1.md").read_text(encoding="utf-8")
    if "ML-AC-01 V1.1: 56 hành động chi tiết" not in class_md:
        issues.append("Class trace does not identify the AC V1.1 baseline")
    if not re.search(r"\| UC-G01 \|[^\n]*AC-10\.01, AC-10\.02, AC-10\.03, AC-10\.06", class_md):
        issues.append("Class trace omits conditional UC-G01 action AC-10.06")

    sd_md = (root / "docs/diagrams/SD/MetaLift_SequenceDiagram_v1.1.md").read_text(encoding="utf-8")
    if "quyết định Sale không chờ phân tích" not in sd_md:
        issues.append("SD-02 does not state that the Sale decision is independent of analysis")
    trace_md = (root / "docs/diagrams/RequirementsTraceability.md").read_text(encoding="utf-8")
    if "trong mỗi kịch bản sd-07/08, một lịch kiểm tra đang xét chỉ có một chuỗi nhắc" not in trace_md.casefold():
        issues.append("Traceability does not state the reminder-series boundary per schedule")

    # Confirm the decisions recorded after the original V1.1 model was created
    # remain visible in both the readable specification and its Draw.io source.
    decision_artifacts = {
        "UC": (
            root / "docs/diagrams/UC/MetaLift_UseCase_v1.1.md",
            root / "docs/diagrams/UC/MetaLift_UseCase_v1.1.drawio",
        ),
        "AC": (
            root / "docs/diagrams/AC/MetaLift_ActivityDiagram_v1.1.md",
            root / "docs/diagrams/AC/MetaLift_ActivityDiagram_v1.1.drawio",
        ),
        "Class": (
            root / "docs/diagrams/Class/MetaLift_ClassDiagram_v1.1.md",
            root / "docs/diagrams/Class/MetaLift_ClassDiagram_v1.1.drawio",
        ),
        "SD": (
            root / "docs/diagrams/SD/MetaLift_SequenceDiagram_v1.1.md",
            root / "docs/diagrams/SD/MetaLift_SequenceDiagram_v1.1.drawio",
        ),
    }
    contents = {
        name: (md.read_text(encoding="utf-8"), drawio_text(diagram))
        for name, (md, diagram) in decision_artifacts.items()
    }
    for name, required_text in {
        "UC": ("Q01", "Admin Sale quản lý Sale cấp dưới", "Q04", "chụp/gửi lại", "Q05", "Admin duyệt", "đổi/hủy", "Admin đặt lịch mới"),
        "AC": ("Q04", "chưa duyệt", "chụp và gửi lại", "CCCD", "Q07", "đổi/hủy", "Admin đặt lịch mới", "≤50 m"),
        "Class": ("Q01", "Admin Sale quản lý Sale cấp dưới", "Q05", "một dự án tương ứng một hợp đồng", "0..*", "Admin đặt lịch mới", "nhật ký kiểm toán", "thời điểm, tài khoản, vai trò"),
        "SD": ("Q05", "Admin duyệt", "Q07", "Admin đặt lịch mới", "50 m", "nhật ký kiểm toán"),
    }.items():
        for representation, content in zip(("Markdown", "Draw.io"), contents[name]):
            normalized_content = content.casefold()
            for required in required_text:
                if required.casefold() not in normalized_content:
                    issues.append(f"{name} {representation} omits confirmed decision text: {required}")

    questions = (root / "docs/tasks/MetaLift_OpenQuestions_For_Confirmation.md").read_text(encoding="utf-8")
    decisions = (root / "docs/diagrams/DecisionLog.md").read_text(encoding="utf-8")
    for qid, did in (("Q11", "D-21"), ("Q12", "D-22")):
        question_row = next((line for line in questions.splitlines() if line.startswith(f"| {qid} |")), "")
        decision_row = next((line for line in decisions.splitlines() if line.startswith(f"| {did} |")), "")
        if "`PARTIAL`" not in question_row:
            issues.append(f"{qid} status must reflect its confirmed partial decision")
        if "| PARTIAL |" not in decision_row:
            issues.append(f"{did} status does not match {qid}")

    project_relations = page_cells(root / "docs/diagrams/Class/MetaLift_ClassDiagram_v1.1.drawio", "CD-01")
    if project_relations.get("R-27-target", ET.Element("mxCell")).get("value") != "0..*":
        issues.append("Q05 project-to-site multiplicity is not 0..* in the overview diagram")
    return issues


def validate_workspace(root: Path) -> dict:
    checks: list[dict] = []
    def add(name: str, issues: list[str], detail: str) -> None:
        checks.append({"name": name, "status": "PASS" if not issues else "FAIL", "detail": detail, "issues": issues})

    xml_paths: dict[str, Path] = {}
    all_page_count = 0
    count_results: dict[str, int] = {}
    for category, (folder, stem) in SPECS.items():
        path = root / "docs/diagrams" / folder / f"{stem}.drawio"
        xml_paths[category] = path
        issues = validate_drawio_file(path)
        if not issues:
            pages = ET.parse(path).getroot().findall("diagram")
            if len(pages) != EXPECTED_PAGES[category]:
                issues.append(f"expected {EXPECTED_PAGES[category]} pages, found {len(pages)}")
            all_page_count += len(pages)
        add(f"{category} Draw.io XML", issues, f"{path.relative_to(root)}")

    total_issues = []
    for path in xml_paths.values():
        total_issues.extend(validate_drawio_file(path))
    add("All page structures", total_issues, f"{all_page_count}/41 pages parsed")

    # Stable code inventories: count the actual V1.1 diagram cells, not source claims.
    uc_codes = set()
    for page in ET.parse(xml_paths["UC"]).getroot().findall("diagram"):
        for cell in page.findall("mxGraphModel/root/mxCell"):
            uc_codes.update(re.findall(r"UC-[A-Z]\d{2}", cell.get("value", "")))
    br_codes = set(re.findall(r"(?m)^\| (BR-\d{2}) \|", (root/"docs/diagrams/UC/MetaLift_UseCase_v1.1.md").read_text(encoding="utf-8")))
    ac_overview, ac_detail = set(), set()
    for page in ET.parse(xml_paths["AC"]).getroot().findall("diagram"):
        for cell in page.findall("mxGraphModel/root/mxCell"):
            for group, number in re.findall(r"AC-(\d{2})\.(\d{2})", cell.get("value", "")):
                (ac_overview if group == "01" else ac_detail).add(f"AC-{group}.{number}")
    class_codes, relation_codes = set(), set()
    for page in ET.parse(xml_paths["Class"]).getroot().findall("diagram"):
        for cell in page.findall("mxGraphModel/root/mxCell"):
            if cell.get("vertex") == "1" and re.fullmatch(r"CL-\d{2}", cell.get("id", "")):
                class_codes.add(cell.get("id"))
            if cell.get("edge") == "1" and re.fullmatch(r"R-\d{2}", cell.get("id", "")):
                relation_codes.add(cell.get("id"))
    message_codes, fragment_codes = set(), set()
    for page in ET.parse(xml_paths["SD"]).getroot().findall("diagram"):
        for cell in page.findall("mxGraphModel/root/mxCell"):
            if cell.get("edge") == "1" and re.fullmatch(r"SD-\d{2}\.\d{2}", cell.get("id", "")):
                message_codes.add(cell.get("id"))
            if cell.get("vertex") == "1":
                match = re.search(r"\b(?:par|opt|alt|loop) (F\d{2})\b", cell.get("value", ""))
                if match:
                    fragment_codes.add(f"{page.get('id')}:{match.group(1)}")
    expected_counts = {"UC":36,"BR":15,"AC detail":56,"AC overview":7,"CL":35,"R":64,"SD message":88,"SD fragment":24}
    actual_counts = {"UC":len(uc_codes),"BR":len(br_codes),"AC detail":len(ac_detail),"AC overview":len(ac_overview),
                     "CL":len(class_codes),"R":len(relation_codes),"SD message":len(message_codes),"SD fragment":len(fragment_codes)}
    count_issues = [f"{key}: expected {expected_counts[key]}, got {value}" for key,value in actual_counts.items() if value != expected_counts[key]]
    count_results.update(actual_counts)
    add("Diagram/code counts", count_issues, json.dumps(actual_counts, ensure_ascii=False, sort_keys=True))

    inv_path = root / "docs/diagrams/verification/source_inventory.json"
    hash_issues = []
    try:
        inventory = json.loads(inv_path.read_text(encoding="utf-8"))
        inventoried = {item["path"]:item["sha256"] for item in inventory["inputs"]}
        for rel, expected in EXPECTED_HASHES.items():
            path = root / rel
            if not path.is_file():
                hash_issues.append(f"missing source {rel}")
                continue
            import hashlib
            live = hashlib.sha256(path.read_bytes()).hexdigest()
            if live != expected:
                hash_issues.append(f"source changed: {rel}")
            if inventoried.get(rel) != expected:
                hash_issues.append(f"inventory hash mismatch: {rel}")
        if inventory.get("bd_txt", {}).get("present") is not False:
            hash_issues.append("inventory must record bd.txt as absent")
    except (OSError, KeyError, json.JSONDecodeError) as exc:
        hash_issues.append(f"cannot read source inventory: {exc}")
    add("Source preservation", hash_issues, f"{len(EXPECTED_HASHES)} source hashes checked")

    semantic_issues = check_semantics(root)
    add("Semantic regression checks", semantic_issues, "Đồng bộ quyết định Q04/Q05/Q07/Q08/Q13 và guard phân công, ảnh, GPS, checklist, AI, SiteVisit")

    link_paths = sorted(
        {
            *(path for path in (root / "docs/diagrams").rglob("*.md") if "_v1.0" not in path.name),
            root / "docs/tasks/MetaLift_OpenQuestions_For_Confirmation.md",
            root / "docs/tasks/Responses/Q03.md",
            root / "tools/metalift_docs/README.md",
        },
        key=lambda path: path.as_posix(),
    )
    link_issues=[]
    for md in link_paths:
        if not md.is_file():
            link_issues.append(f"missing Markdown artifact {md.relative_to(root)}")
        else:
            link_issues.extend(check_links(md))
    add("Local Markdown links", link_issues, f"{len(link_paths)} Markdown files checked")

    render_path = root/"docs/diagrams/verification/RenderReview.md"
    render_rows = len(re.findall(r"(?m)^\| (?:UC|AC|Class|SD) \| .*\| BLOCKED \|", render_path.read_text(encoding="utf-8"))) if render_path.is_file() else 0
    render_status = "BLOCKED" if render_rows == 41 else "FAIL"
    overall = "PASS" if all(x["status"] == "PASS" for x in checks) else "FAIL"
    result = {
        "project":"Meta Lift", "checked_on":date.today().isoformat(),
        "scope":"Kiểm định cấu trúc và truy vết bộ biểu đồ V1.1",
        "overall_status":overall,
        "render_status":render_status,
        "render_pages_blocked":render_rows,
        "approval_status":"PENDING",
        "counts":count_results,
        "checks":checks,
        "limitations":["Không có bd.txt; chưa thể đối chiếu tính tương đương với docs/bd.md.","Rà soát trực quan Draw.io bị chặn; 0/41 trang đã được xem.","Q03 được ghi nhận đã duyệt; phê duyệt toàn bộ baseline vẫn đang chờ."],
    }
    return result


def write_qa_report(root: Path, result: dict) -> None:
    checks = {item["name"]: item["status"] for item in result["checks"]}
    details = {item["name"]: item["detail"] for item in result["checks"]}
    test = result["self_tests"]
    counts = result["counts"]
    lines = [
        "# Báo cáo QA — Meta Lift V1.1",
        "",
        f"**Ngày kiểm tra:** {result['checked_on']} · **Trạng thái phát hành:** chưa phê duyệt.",
        "",
        "## Phạm vi",
        "",
        "Kiểm tra cấu trúc XML, mã định danh, số trang, truy vết, liên kết nội bộ và mã băm nguồn. Rà soát trực quan và phê duyệt nghiệp vụ là các cổng riêng.",
        "",
        "## Kết quả",
        "",
        "| Cổng | Trạng thái | Bằng chứng / giới hạn |",
        "|---|---|---|",
        f"| XML từng cặp | {checks.get('UC Draw.io XML')}/{checks.get('AC Draw.io XML')}/{checks.get('Class Draw.io XML')}/{checks.get('SD Draw.io XML')} | VerificationResults.json |",
        f"| Số trang/mã định danh | {checks.get('Diagram/code counts')} | {json.dumps(counts, ensure_ascii=False, sort_keys=True)} |",
        f"| Bảo toàn nguồn | {checks.get('Source preservation')} | Đối chiếu {len(EXPECTED_HASHES)} mã SHA-256 của tài liệu V1.0 và docs/bd.md |",
        f"| Liên kết Markdown nội bộ | {checks.get('Local Markdown links')} | {details.get('Local Markdown links')} |",
        "| Rà soát toàn bộ tài liệu | REVIEWED WITH OPEN ITEMS | [DocumentReview.md](DocumentReview.md); M-01/M-02 và các phần Q01–Q13 còn mở được ghi riêng. |",
        f"| Kiểm thử validator | {test['status']} | {test['tests_run']} kiểm thử; xem kết quả trong VerificationResults.json |",
        "| Render 41 trang | BLOCKED | 0/41 trang đã xem trực quan; [RenderReview.md](RenderReview.md). |",
        "| Phê duyệt nghiệp vụ baseline | PENDING | Q03 được ghi nhận đã duyệt; chưa có bằng chứng phê duyệt toàn bộ baseline. Xem ApprovalRecord.md. |",
        "",
        f"**Trạng thái kiểm định cấu trúc:** {result['overall_status']}. **Rà soát trực quan:** BLOCKED. **Phê duyệt baseline:** PENDING.",
        "",
        "Đây là kết quả kiểm định tài liệu thiết kế logic. Không tuyên bố biểu đồ đã được xem trực quan, baseline đã phát hành hoặc tài liệu sẵn sàng triển khai.",
    ]
    (root/"docs/diagrams/verification/QAReport.md").write_text("\n".join(lines)+"\n", encoding="utf-8")


def main() -> int:
    parser=argparse.ArgumentParser()
    parser.add_argument("--root",type=Path,default=Path(__file__).resolve().parents[2])
    parser.add_argument("--json",type=Path)
    args=parser.parse_args()
    root=args.root.resolve()
    result=validate_workspace(root)
    test_run=subprocess.run(
        [sys.executable,"-m","unittest","tools.metalift_docs.test_validate"],
        cwd=root,capture_output=True,text=True
    )
    test_text=(test_run.stdout+"\n"+test_run.stderr).strip()
    match=re.search(r"Ran (\d+) tests?",test_text)
    tests_run=int(match.group(1)) if match else 0
    result["self_tests"]={
        "status":"PASS" if test_run.returncode==0 and tests_run>0 else "FAIL",
        "tests_run":tests_run,
        "command":"python -m unittest tools.metalift_docs.test_validate",
        "output":test_text,
    }
    if result["self_tests"]["status"]!="PASS":
        result["overall_status"]="FAIL"
    output=args.json or root/"docs/diagrams/verification/VerificationResults.json"
    output.parent.mkdir(parents=True,exist_ok=True)
    output.write_text(json.dumps(result,ensure_ascii=False,indent=2)+"\n",encoding="utf-8")
    write_qa_report(root,result)
    print(json.dumps({"overall_status":result["overall_status"],"render_status":result["render_status"],"counts":result["counts"]},ensure_ascii=False,indent=2))
    return 0 if result["overall_status"]=="PASS" else 1


if __name__=="__main__":
    sys.exit(main())
