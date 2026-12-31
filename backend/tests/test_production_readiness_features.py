"""Kiểm thử toàn diện các tính năng và bản vá đưa Meta Lift lên Production."""

from datetime import UTC, datetime, timedelta
from decimal import Decimal
from uuid import uuid4

import pytest
from fastapi import FastAPI
from pydantic import ValidationError

from app.modules.admin.installation_templates import (
    CreateInstallationTemplateRequest,
    TemplateItemInput,
    TemplateMilestoneInput,
    _default_qt_kt_templates,
)
from app.modules.commercial.models import LiftInput
from app.modules.commercial.shared import (
    _missing_dimension_fields,
    _missing_dimensions_from_payload,
)
from app.modules.engineer.models import ChecklistItemCompletionRequest
from app.modules.maintenance.models import Result
from app.modules.sale.follow_ups import CreateFollowUpRequest, UpdateFollowUpRequest
from app.modules.sale.shared import UpdateLeadRequest


# Duyệt toàn bộ route kể cả route gắn trong router lồng nhau.
def _collect_endpoints(routes_list: list[object]) -> dict[tuple[str, str], object]:
    found: dict[tuple[str, str], object] = {}
    for route in routes_list:
        nested = getattr(route, "routes", None)
        if nested:
            found.update(_collect_endpoints(list(nested)))
        path = getattr(route, "path", None)
        methods = getattr(route, "methods", None)
        endpoint = getattr(route, "endpoint", None)
        if isinstance(path, str) and methods and endpoint is not None:
            for method in methods:
                found[(path, str(method).upper())] = endpoint
    return found


# Xác nhận các route quan trọng đã được đăng ký đúng phương thức và handler đúng vai trò.
def test_production_routes_registered_with_correct_handlers(app: FastAPI) -> None:
    paths = app.openapi()["paths"]
    expected_openapi = [
        ("/api/v1/admin/site-visits/{siteVisitId}", "get"),
        ("/api/v1/engineer/site-visits/{siteVisitId}", "get"),
        ("/api/v1/admin/installation-templates", "get"),
        ("/api/v1/admin/installation-templates", "post"),
        ("/api/v1/admin/installation-templates/seed-defaults", "post"),
        ("/api/v1/admin/installation-templates/{templateId}/activate", "post"),
        ("/api/v1/admin/projects/{projectId}/installation-template", "post"),
        ("/api/v1/sale/leads/{leadId}/follow-ups", "get"),
        ("/api/v1/sale/leads/{leadId}/follow-ups", "post"),
        ("/api/v1/sale/follow-ups/{followUpId}", "patch"),
        ("/api/v1/sale/projects/{projectId}/visit-schedules", "get"),
        ("/api/v1/sale/proposals/{proposal_id}", "put"),
    ]
    for path, method in expected_openapi:
        assert path in paths and method in paths[path], f"Thiếu route {(path, method)}"

    from app.api.v1 import router as v1_router

    endpoints = _collect_endpoints(list(v1_router.routes))
    admin_handler = endpoints[("/api/v1/admin/site-visits/{siteVisitId}", "GET")]
    engineer_handler = endpoints[("/api/v1/engineer/site-visits/{siteVisitId}", "GET")]
    assert "admin.api_ad45_get_site_visit" in admin_handler.__module__
    assert "engineer.api_en12_get_site_visit" in engineer_handler.__module__


# Xác nhận validate lịch chăm sóc lại Sale yêu cầu tương lai, UTC offset và mục đích không rỗng.
def test_follow_up_request_validation() -> None:
    future = datetime.now(UTC) + timedelta(minutes=15)
    valid = CreateFollowUpRequest(scheduledAt=future, purpose="  Gọi chốt lịch khảo sát  ")
    assert valid.purpose == "Gọi chốt lịch khảo sát"

    with pytest.raises(ValidationError):
        CreateFollowUpRequest(
            scheduledAt=datetime.now(UTC) - timedelta(minutes=5),
            purpose="Quá khứ",
        )

    with pytest.raises(ValidationError):
        CreateFollowUpRequest(scheduledAt=datetime.now(), purpose="Thiếu múi giờ")

    with pytest.raises(ValidationError):
        CreateFollowUpRequest(scheduledAt=future, purpose="   ")

    update_done = UpdateFollowUpRequest(status="COMPLETED", reason="  Đã liên hệ  ")
    assert update_done.reason == "Đã liên hệ"
    update_empty_reason = UpdateFollowUpRequest(status="CANCELLED", reason="   ")
    assert update_empty_reason.reason is None


# Xác nhận UpdateLeadRequest cho phép cập nhật careStatus hợp lệ và chặn giá trị ngoài danh mục.
def test_update_lead_care_status_validation() -> None:
    agreed = UpdateLeadRequest(careStatus="AGREED_TO_SIGN")
    assert agreed.care_status == "AGREED_TO_SIGN"

    with pytest.raises(ValidationError):
        UpdateLeadRequest(careStatus="SIGNED")  # type: ignore[arg-type]


# Xác nhận phương án thiếu kích thước PIT/giếng/OH được phát hiện đúng từng trường (CON-04).
def test_missing_dimension_fields_detection() -> None:
    incomplete_lift = LiftInput(
        code="TH-1",
        name="Thang kính 1",
        elevatorType="GLASS",
        capacityKg=300,
        speedMetersPerSecond=Decimal("1.0"),
        floorCount=4,
        stops=4,
        pitWidthMm=None,
        pitDepthMm=None,
        shaftWidthMm=1800,
        shaftDepthMm=1800,
        ohHeightMm=4200,
    )
    missing = _missing_dimension_fields([incomplete_lift])
    assert len(missing) == 1
    assert missing[0]["liftCode"] == "TH-1"
    assert missing[0]["missingFields"] == ["pitWidthMm", "pitDepthMm"]

    payload_missing = _missing_dimensions_from_payload(
        {"lifts": [incomplete_lift.model_dump(mode="json")]}
    )
    assert payload_missing[0]["missingFields"] == ["pitWidthMm", "pitDepthMm"]

    complete_lift = incomplete_lift.model_copy(update={"pitWidthMm": 1600, "pitDepthMm": 1500})
    assert _missing_dimension_fields([complete_lift]) == []


# Xác nhận bộ mẫu checklist lắp đặt chuẩn QT-KT-01 tách biệt thang kính và hố gạch.
def test_default_qt_kt_installation_templates() -> None:
    defaults = _default_qt_kt_templates()
    by_type = {item.shaft_type: item for item in defaults}
    assert set(by_type) == {"GLASS", "MASONRY"}
    assert len(by_type["GLASS"].milestones) == 5
    assert len(by_type["MASONRY"].milestones) == 4
    assert all(m.items for item in defaults for m in item.milestones)

    with pytest.raises(ValidationError):
        CreateInstallationTemplateRequest(
            shaft_type="GLASS",
            version="V1",
            milestones=[
                TemplateMilestoneInput(
                    code="M1",
                    name="Mốc 1",
                    sequence=1,
                    items=[
                        TemplateItemInput(code="A", description="Mục 1", sequence=1),
                        TemplateItemInput(code="A", description="Trùng mã", sequence=2),
                    ],
                )
            ],
        )


# Xác nhận ChecklistItemCompletionRequest chuẩn hóa và chống trùng evidenceRefs.
def test_checklist_item_completion_evidence_validation() -> None:
    req = ChecklistItemCompletionRequest(evidenceRefs=["  ref-1  ", "ref-2"])
    assert req.evidence_refs == ["ref-1", "ref-2"]

    with pytest.raises(ValidationError):
        ChecklistItemCompletionRequest(evidenceRefs=["ref-1", "ref-1"])


# Xác nhận Result của BM-11 cho phép bỏ trống performedAt để backend dùng giờ server UTC.
def test_maintenance_result_allows_server_clock_default() -> None:
    result = Result(
        notes="Đã bảo trì định kỳ đầy đủ.",
        templateId=uuid4(),
        performedAt=None,
        checklist=[{"item": "Kiểm tra cáp tải", "completed": True, "notes": ""}],
        homeownerName="Chủ nhà A",
        homeownerSignatureRef="sig-kh",
        technicianSignatureRef="sig-kt",
        photos={
            "machineRoom": "p1",
            "carTop": "p2",
            "pit": "p3",
            "doors": "p4",
            "cabin": "p5",
        },
    )
    assert result.performedAt is None
