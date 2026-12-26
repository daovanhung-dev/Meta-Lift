from __future__ import annotations

import tempfile
import unittest
from pathlib import Path

from tools.metalift_docs.build_manifest import collect_files
from tools.metalift_docs.release_check import run_release_check
from tools.metalift_docs.validate import (
    check_links,
    heading_anchors,
    validate_drawio_file,
    validate_workspace,
)


VALID_COORDINATE_EDGE = """<?xml version="1.0"?>
<mxfile><diagram id="p"><mxGraphModel><root>
<mxCell id="0"/><mxCell id="1" parent="0"/>
<mxCell id="actor" value="A" vertex="1" parent="1"><mxGeometry x="0" y="0" width="20" height="20" as="geometry"/></mxCell>
<mxCell id="msg" value="" edge="1" parent="1"><mxGeometry relative="1" as="geometry"><mxPoint x="10" y="30" as="sourcePoint"/><mxPoint x="40" y="30" as="targetPoint"/></mxGeometry></mxCell>
</root></mxGraphModel></diagram></mxfile>
"""


class ValidateDrawioTests(unittest.TestCase):
    def run_xml(self, xml: str) -> list[str]:
        with tempfile.TemporaryDirectory() as directory:
            path = Path(directory) / "fixture.drawio"
            path.write_text(xml, encoding="utf-8")
            return validate_drawio_file(path)

    def test_accepts_coordinate_only_sequence_message(self) -> None:
        self.assertEqual([], self.run_xml(VALID_COORDINATE_EDGE))

    def test_rejects_malformed_xml(self) -> None:
        issues = self.run_xml("<mxfile><diagram>")
        self.assertTrue(any("cannot parse XML" in issue for issue in issues))

    def test_rejects_duplicate_cell_ids(self) -> None:
        xml = VALID_COORDINATE_EDGE.replace(
            '<mxCell id="actor" value="A" vertex="1" parent="1">',
            '<mxCell id="1" value="A" vertex="1" parent="0">',
        )
        self.assertTrue(any("duplicate cell IDs" in issue for issue in self.run_xml(xml)))

    def test_rejects_dangling_edge_endpoint(self) -> None:
        xml = VALID_COORDINATE_EDGE.replace(
            '<mxCell id="msg" value="" edge="1" parent="1">',
            '<mxCell id="msg" value="" edge="1" parent="1" source="missing" target="actor">',
        )
        self.assertTrue(any("dangling edge source" in issue for issue in self.run_xml(xml)))


class MarkdownLinkTests(unittest.TestCase):
    def test_checks_files_and_heading_anchors(self) -> None:
        with tempfile.TemporaryDirectory() as directory:
            root = Path(directory)
            source = root / "source.md"
            target = root / "target.md"
            target.write_text("# Section One\n", encoding="utf-8")
            source.write_text(
                "[good](target.md#section-one) [bad](missing.md)\n",
                encoding="utf-8",
            )
            issues = check_links(source, root)
            self.assertEqual(1, len(issues))
            self.assertIn("missing local target", issues[0])

    def test_ignores_links_inside_code_samples(self) -> None:
        with tempfile.TemporaryDirectory() as directory:
            root = Path(directory)
            source = root / "source.md"
            fence = chr(96) * 3
            source.write_text(
                "Example:\n\n" + fence + "md\n[not a link](missing.md)\n" +
                fence + "\n\n[real](missing.md)\n",
                encoding="utf-8",
            )
            issues = check_links(source, root)
            self.assertEqual(1, len(issues))

    def test_extracts_explicit_and_heading_anchors(self) -> None:
        anchors = heading_anchors('# Section One\n<a id="oi-q03"></a>\n')
        self.assertIn("section-one", anchors)
        self.assertIn("oi-q03", anchors)


class WorkspaceGateTests(unittest.TestCase):
    def test_current_document_inventory_and_traceability_validate(self) -> None:
        root = Path(__file__).resolve().parents[2]
        result = validate_workspace(root)
        self.assertEqual("PASS", result["overall_status"])
        self.assertEqual(0, result["counts"]["broken_local_links"])
        self.assertEqual(
            result["counts"]["requirements_defined"],
            result["counts"]["requirements_traceable"],
        )
        self.assertEqual(
            result["counts"]["requirements_defined"],
            result["counts"]["requirements_with_test_case"],
        )

    def test_manifest_excludes_generated_control_records(self) -> None:
        root = Path(__file__).resolve().parents[2]
        names = {path.relative_to(root).as_posix() for path in collect_files(root)}
        self.assertIn(".agents/INDEX.md", names)
        self.assertNotIn("docs/verification/BaselineManifest.json", names)
        self.assertNotIn("docs/verification/VerificationResults.json", names)
        self.assertNotIn("docs/verification/QAReport.md", names)

    def test_release_gate_stays_blocked_without_decisions_and_render_evidence(self) -> None:
        root = Path(__file__).resolve().parents[2]
        result = run_release_check(root)
        self.assertEqual("NOT_READY", result["status"])
        self.assertEqual("BLOCKED", result["render_status"])
        self.assertEqual("NOT_RECORDED", result["approval_status"])
        self.assertGreater(result["open_p0_issues"], 0)


if __name__ == "__main__":
    unittest.main()
