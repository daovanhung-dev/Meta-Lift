"""Kiểm tra ngày lịch BM-11 và các route cốt lõi của QT-KT-01."""

from datetime import date

from fastapi import FastAPI, HTTPException
from pydantic import ValidationError

from app.modules.maintenance.service import _add_calendar_months
from app.modules.qt_kt_workflow.models import (
    LegacyReconciliation,
    WorkflowTaskCreate,
    WorkflowTaskSent,
)
from app.modules.qt_kt_workflow.shared import (
    _bm05_measurements_valid,
    _floor_measurements_valid,
    _measurement_row_valid,
    _validate_bm01_optional_fields,
)


# Cộng chu kỳ bảo trì theo tháng lịch và giới hạn ngày cuối tháng.
def test_calendar_month_schedule_handles_month_end_and_leap_year() -> None:
    assert _add_calendar_months(date(2026, 1, 31), 2) == date(2026, 3, 31)
    assert _add_calendar_months(date(2023, 12, 31), 2) == date(2024, 2, 29)
    assert _add_calendar_months(date(2024, 12, 31), 2) == date(2025, 2, 28)


# Chỉ chấp nhận đối chiếu legacy liên tục và bỏ bước khung ở thang hố gạch.
def test_legacy_reconciliation_requires_contiguous_prior_steps() -> None:
    valid = LegacyReconciliation(
        houseType="NEW",
        elevatorType="MASONRY",
        floorCount=4,
        technicianId="2ecbb17a-62e6-4c1a-8495-dc1a42cb6ca2",
        currentStep=9,
        completedSteps=list(range(1, 8)),
        confirmation="Đã đối chiếu hồ sơ và ảnh nghiệm thu các bước trước.",
    )
    assert valid.currentStep == 9
    try:
        LegacyReconciliation(
            houseType="NEW",
            elevatorType="MASONRY",
            floorCount=4,
            technicianId="2ecbb17a-62e6-4c1a-8495-dc1a42cb6ca2",
            currentStep=9,
            completedSteps=[1, 2, 4, 5, 6, 7],
            confirmation="Đã đối chiếu hồ sơ và ảnh nghiệm thu các bước trước.",
        )
    except ValidationError:
        pass
    else:
        raise AssertionError("Hồ sơ còn thiếu bước 3 không được phép đối chiếu.")


# BM-05 phải có đủ A/B/C/D/H từ tum đến pit và các số nhỏ nhất chính xác.
def test_bm05_requires_complete_ordered_measurement_table() -> None:
    levels = ["TUM", "3", "2", "1", "PIT"]
    rows = [
        {"level": level, "A": value, "B": value + 1, "C": value + 2, "D": value + 3, "H": value + 4}
        for level, value in zip(levels, range(100, 600, 100), strict=True)
    ]
    payload = {
        "measurementsByFloor": rows,
        "minimumMeasurements": {"A": 100, "B": 101, "C": 102, "D": 103, "H": 104},
    }
    assert _bm05_measurements_valid(payload, 3)
    rows[1]["level"] = "2"
    assert not _bm05_measurements_valid(payload, 3)


# BM-03 phải lưu số đo đầy đủ theo thứ tự từ tầng 1 đến tầng vừa xây.
def test_bm03_requires_measurements_for_every_built_floor() -> None:
    row = {"A": 1, "B": 2, "C": 3, "D": 4, "H": 5}
    payload = {
        "measurementsByFloor": [
            {"floor": 1, **row},
            {"floor": 2, **row},
            {"floor": 3, **row},
        ]
    }
    assert _floor_measurements_valid(payload, 3)
    assert not _floor_measurements_valid(
        {"measurementsByFloor": payload["measurementsByFloor"][:2]}, 3
    )
    assert not _floor_measurements_valid(
        {"measurementsByFloor": [{"floor": True, **row}, *payload["measurementsByFloor"][1:]]},
        3,
    )


# BM-01 được gửi tiếp khi KD còn thiếu thông tin theo quy trình.
def test_bm01_allows_incomplete_intake_but_checks_entered_optional_fields() -> None:
    _validate_bm01_optional_fields({"ownerPhone": "", "floorCount": None})
    try:
        _validate_bm01_optional_fields({"googleMapsUrl": "not-a-url"})
    except HTTPException as error:
        assert error.status_code == 422
    else:
        raise AssertionError("Đường dẫn Google Maps không hợp lệ phải bị từ chối.")


# Mọi lượt đo dọc hố phải có đủ năm số đo nguyên dương.
def test_vertical_measurement_row_rejects_missing_zero_and_boolean_values() -> None:
    valid = {"A": 1, "B": 2, "C": 3, "D": 4, "H": 5}
    assert _measurement_row_valid(valid)
    assert not _measurement_row_valid({**valid, "H": 0})
    assert not _measurement_row_valid({**valid, "C": True})
    assert not _measurement_row_valid({key: value for key, value in valid.items() if key != "D"})


# Giao việc phải khớp đợt thanh toán hoặc bước đặt sản xuất.
def test_workflow_task_contract_preserves_step_and_evidence_requirements() -> None:
    payment = WorkflowTaskCreate(
        taskType="PAYMENT_REQUEST",
        stepNumber=9,
        installment="DELIVERY",
        instructions="Gửi đề nghị khách chuẩn bị 50% trước lịch thang về.",
    )
    order = WorkflowTaskCreate(
        taskType="PRODUCTION_ORDER",
        stepNumber=6,
        instructions="Gửi đơn sản xuất theo kích thước BM-05 đã duyệt.",
    )
    assert payment.installment == "DELIVERY"
    assert order.taskType == "PRODUCTION_ORDER"
    try:
        WorkflowTaskCreate(
            taskType="PAYMENT_REQUEST",
            stepNumber=6,
            installment="DELIVERY",
            instructions="Lệch đợt.",
        )
    except ValidationError:
        pass
    else:
        raise AssertionError("Đợt thanh toán sai bước cần bị từ chối.")
    try:
        WorkflowTaskSent(
            sentAt="2026-12-26T10:00:00+07:00",
            evidenceRefs=["media-1", "media-1"],
        )
    except ValidationError:
        pass
    else:
        raise AssertionError("Bằng chứng trùng cần bị từ chối.")


# Đảm bảo API quy trình, upload chứng cứ và reschedule được gắn vào v1.
def test_qt_kt_routes_are_registered(app: FastAPI) -> None:
    paths = app.openapi()["paths"]
    assert "/api/v1/sites/{site_id}/workflow" in paths
    assert "/api/v1/sites/{site_id}/workflow/steps/{step_number}/complete" in paths
    assert "/api/v1/sites/{site_id}/workflow/tasks" in paths
    assert "/api/v1/sites/{site_id}/workflow/tasks/{task_id}/sent" in paths
    assert "/api/v1/workflow/my/sites" in paths
    assert "/api/v1/workflow/maintenance-templates" in paths
    assert "/api/v1/media/sites/{siteId}/workflow-evidence" in paths
    assert "/api/v1/engineer/service-schedules/{identifier}/reschedule" in paths
