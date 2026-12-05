from __future__ import annotations

import tempfile
import unittest
from pathlib import Path

from tools.metalift_docs.release_check import check_approval_manifest_digest
from tools.metalift_docs.validate import check_semantics, validate_drawio_file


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
        issues = self.run_xml(xml)
        self.assertTrue(any("duplicate cell IDs" in issue for issue in issues))

    def test_rejects_dangling_edge_endpoint(self) -> None:
        xml = VALID_COORDINATE_EDGE.replace(
            '<mxCell id="msg" value="" edge="1" parent="1">',
            '<mxCell id="msg" value="" edge="1" parent="1" source="missing" target="actor">',
        )
        issues = self.run_xml(xml)
        self.assertTrue(any("dangling edge source" in issue for issue in issues))

    def test_confirmed_decisions_remain_in_active_documents_and_diagrams(self) -> None:
        root = Path(__file__).resolve().parents[2]
        self.assertEqual([], check_semantics(root))

    def test_approval_manifest_digest_matches_exact_manifest_digest(self) -> None:
        digest = "a" * 64
        record = f"| SHA-256 manifest | `{digest}` |"
        self.assertEqual("PASS", check_approval_manifest_digest(record, digest)["status"])

    def test_approval_manifest_digest_rejects_mismatch(self) -> None:
        record = f"| SHA-256 manifest | `{'a' * 64}` |"
        self.assertEqual("FAIL", check_approval_manifest_digest(record, "b" * 64)["status"])

    def test_approval_manifest_digest_rejects_missing_digest(self) -> None:
        record = "| SHA-256 manifest | Pending |"
        self.assertEqual("FAIL", check_approval_manifest_digest(record, "a" * 64)["status"])


if __name__ == "__main__":
    unittest.main()
