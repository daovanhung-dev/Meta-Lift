"""API cho quy trình kỹ thuật theo từng công trình."""

import json
from datetime import date
from typing import Annotated, Any
from uuid import UUID

from fastapi import Depends, HTTPException
from sqlalchemy.orm import Session

from app.core.database import execute_query, get_db, query_many, query_one
from app.modules.qt_kt_workflow import shared_query as query
from app.utils.authorization import (
    AuthenticatedPrincipal,
    get_active_admin,
    get_active_media_user,
)

DB = Annotated[Session, Depends(get_db)]
Principal = Annotated[AuthenticatedPrincipal, Depends(get_active_media_user)]
GlobalAdmin = Annotated[AuthenticatedPrincipal, Depends(get_active_admin)]


# Kiểm tra người dùng có chức trách đang hoạt động.
def _has_responsibility(db: Session, user_id: UUID, responsibility: str) -> bool:
    return (
        query_one(
            db,
            query.HAS_RESPONSIBILITY_1,
            {"user": user_id, "responsibility": responsibility},
        )
        is not None
    )


# Yêu cầu quyền nghiệp vụ riêng và trả lỗi đã chuẩn hóa.
def _require_responsibility(db: Session, user_id: UUID, responsibility: str) -> None:
    if not _has_responsibility(db, user_id, responsibility):
        raise HTTPException(status_code=403, detail="Tài khoản chưa được cấp chức trách này.")


# Nạp workflow công trình sau khi xác minh phạm vi tài khoản.
def _load_workflow(
    db: Session,
    site_id: UUID,
    principal: AuthenticatedPrincipal,
    *,
    lock: bool = False,
) -> dict[str, Any]:
    suffix = " FOR UPDATE OF w" if lock else ""
    row = query_one(
        db,
        query.LOAD_WORKFLOW_1.format(suffix=suffix),
        {"site_id": site_id, "principal_id": principal.user_id},
    )
    if row is None:
        raise HTTPException(status_code=404, detail="Không tìm thấy công trình.")
    allowed = principal.role == "ADMIN" and principal.admin_scope == "GLOBAL"
    allowed = allowed or (principal.role == "SALE" and row["saleId"] == principal.user_id)
    allowed = allowed or (
        principal.role == "TECHNICIAN" and row["technicianId"] == principal.user_id
    )
    allowed = allowed or (principal.role == "CUSTOMER" and row["customerAccess"] is True)
    allowed = allowed or any(
        _has_responsibility(db, principal.user_id, responsibility)
        for responsibility in ("TECHNICAL_MANAGER", "ACCOUNTING", "MATERIALS", "MAINTENANCE")
    )
    if not allowed:
        raise HTTPException(status_code=403, detail="Tài khoản không thuộc công trình này.")
    return row


# Ghi nhật ký thay đổi quy trình trong cùng giao dịch nghiệp vụ.
def _record_event(
    db: Session,
    site_id: UUID,
    principal: AuthenticatedPrincipal,
    event_type: str,
    *,
    step: int | None = None,
    entity_id: UUID | None = None,
    details: dict[str, Any] | None = None,
) -> None:
    execute_query(
        db,
        query.RECORD_EVENT_1,
        {
            "site": site_id,
            "actor": principal.user_id,
            "event": event_type,
            "step": step,
            "entity": entity_id,
            "details": json.dumps(details or {}, ensure_ascii=False, default=str),
        },
    )


# Kiểm tra hồ sơ biểu mẫu theo mã, lần thực hiện và trạng thái yêu cầu.
def _form(
    db: Session,
    site_id: UUID,
    code: str,
    sequence: int = 1,
    *,
    approved: bool = False,
) -> dict[str, Any] | None:
    statuses = ("APPROVED",) if approved else ("SUBMITTED", "APPROVED")
    return query_one(
        db,
        query.FORM_1,
        {"site": site_id, "code": code, "sequence": sequence, "statuses": list(statuses)},
    )


# Kiểm tra mọi dòng checklist bắt buộc đã được đánh dấu đạt.
def _checklist_passed(payload: dict[str, Any], required: set[str]) -> bool:
    checks = payload.get("checks")
    return isinstance(checks, dict) and all(checks.get(item) is True for item in required)


# Chấp nhận số nguyên dương trong JSON số hoặc chuỗi số của biểu mẫu.
def _positive_integer(value: Any) -> bool:
    if isinstance(value, bool):
        return False
    if isinstance(value, int):
        return value > 0
    return isinstance(value, str) and value.strip().isdigit() and int(value.strip()) > 0


# Kiểm tra đủ năm kích thước đo dọc hố và từng giá trị phải dương.
def _measurement_row_valid(value: Any) -> bool:
    return isinstance(value, dict) and all(
        _positive_integer(value.get(key)) for key in ("A", "B", "C", "D", "H")
    )


# Kiểm tra bảng số đo có đủ mọi tầng đã xây theo đúng thứ tự.
def _floor_measurements_valid(payload: dict[str, Any], built_floor: int) -> bool:
    rows = payload.get("measurementsByFloor")
    if not isinstance(rows, list) or len(rows) != built_floor:
        return False
    for floor, row in enumerate(rows, start=1):
        if not isinstance(row, dict) or type(row.get("floor")) is not int:
            return False
        if row["floor"] != floor:
            return False
        if not _measurement_row_valid(row):
            return False
    return True


# Cho phép BM-01 còn thiếu thông tin nhưng kiểm tra trường tùy chọn đã nhập.
def _validate_bm01_optional_fields(payload: dict[str, Any]) -> None:
    maps_url = payload.get("googleMapsUrl")
    if (
        isinstance(maps_url, str)
        and maps_url.strip()
        and not maps_url.strip().lower().startswith(("https://", "http://"))
    ):
        raise HTTPException(
            status_code=422,
            detail="Google Maps cần là đường dẫn http hoặc https.",
        )
    construction_start = payload.get("constructionStartDate")
    if isinstance(construction_start, str) and construction_start.strip():
        try:
            date.fromisoformat(construction_start.strip())
        except ValueError:
            raise HTTPException(
                status_code=422,
                detail="Ngày khởi công cần theo định dạng YYYY-MM-DD.",
            ) from None


# Xác minh bảng L4 có số đo đủ từ tum đến pit và số nhỏ nhất tương ứng.
def _bm05_measurements_valid(payload: dict[str, Any], floor_count: int) -> bool:
    rows = payload.get("measurementsByFloor")
    keys = ("A", "B", "C", "D", "H")
    expected_levels = ["TUM", *(str(floor) for floor in range(floor_count, 0, -1)), "PIT"]
    if not isinstance(rows, list) or len(rows) != len(expected_levels):
        return False
    minimums: dict[str, int] = {}
    for row, expected_level in zip(rows, expected_levels, strict=True):
        if not isinstance(row, dict) or row.get("level") != expected_level:
            return False
        for key in keys:
            value = row.get(key)
            if type(value) is not int or value <= 0:
                return False
            minimums[key] = min(minimums.get(key, value), value)
    submitted_minimums = payload.get("minimumMeasurements")
    return isinstance(submitted_minimums, dict) and all(
        submitted_minimums.get(key) == minimums[key] for key in keys
    )


# Kiểm tra đã lưu tin Zalo khách hàng cho đúng lượt khảo sát.
def _has_customer_notice(db: Session, site_id: UUID, step: int, sequence: int = 1) -> bool:
    return (
        query_one(
            db,
            query.HAS_CUSTOMER_NOTICE_1,
            {"site": site_id, "step": step, "sequence": sequence},
        )
        is not None
    )


# Kiểm tra loại và quyền sở hữu của từng tệp trước khi ghi nhận sự kiện.
def _require_site_evidence(db: Session, site_id: UUID, refs: list[str], kind: str) -> None:
    row = query_one(
        db,
        query.REQUIRE_SITE_EVIDENCE_1,
        {"site": site_id, "kind": kind, "refs": refs},
    )
    if not refs or row is None or int(row["total"]) != len(refs):
        raise HTTPException(422, "Bằng chứng phải đúng loại và thuộc công trình này.")


# Dùng cùng checklist khi rà soát và khi ghi nhận hàng về.
def _require_before_arrival(db: Session, site_id: UUID, code: str) -> None:
    form = _form(db, site_id, code)
    if form is None or form["payload"].get("beforeArrivalPassed") is not True:
        raise HTTPException(
            status_code=409,
            detail=f"Cần đạt checklist TRƯỚC khi đợt hàng tương ứng về trong {code}.",
        )
    required_before = (
        {
            "pitClean",
            "waterproofingDone",
            "stairsStoneNotStarted",
            "siteReady",
            "risksWarned",
        }
        if code == "BM-06"
        else {
            "threePhaseReady",
            "storageAreaReady",
            "pitReady",
            "liftingStructureReady",
            "roughWorkReady",
            "machineRoomDoorReady",
            "houseDoorReady",
        }
    )
    if not _checklist_passed(form["payload"], required_before):
        raise HTTPException(status_code=409, detail=f"Cần đánh dấu đủ các mục TRƯỚC trong {code}.")


# Kiểm tra phần việc chủ nhà và đá mặt tiền trước khi nhận kính.
def _require_glass_preparation(db: Session, site_id: UUID) -> None:
    frame_form = _form(db, site_id, "BM-06")
    if frame_form is None or not _checklist_passed(
        frame_form["payload"],
        {
            "stairsStoneDone",
            "ceilingStyleDone",
            "sideWallPlastered",
            "sideWallPainted",
        },
    ):
        raise HTTPException(
            status_code=409,
            detail="Cần hoàn tất các phần chủ nhà còn thiếu sau khi lắp khung.",
        )
    mechanical_form = _form(db, site_id, "BM-07")
    if mechanical_form is None or not _checklist_passed(
        mechanical_form["payload"],
        {"glassFrameWrapped", "glassPreparationFinished", "frontStoneFinished"},
    ):
        raise HTTPException(
            status_code=409,
            detail=(
                "BM-07 cần xác nhận bạt khung, phần hoàn thiện và đá mặt tiền trước khi lắp kính."
            ),
        )


# Kiểm tra đợt hàng đã được ghi nhận đến đúng công trình.
def _has_delivery(db: Session, site_id: UUID, delivery_type: str) -> bool:
    return (
        query_one(
            db,
            query.HAS_DELIVERY_1,
            {"site": site_id, "type": delivery_type},
        )
        is not None
    )


# Kiểm tra giao việc đã được gửi ra ngoài kèm bằng chứng.
def _has_sent_task(
    db: Session,
    site_id: UUID,
    task_type: str,
    step: int,
    installment: str | None = None,
) -> bool:
    return (
        query_one(
            db,
            query.HAS_SENT_TASK_1,
            {
                "site": site_id,
                "type": task_type,
                "step": step,
                "installment": installment,
            },
        )
        is not None
    )


# Đánh dấu một bước không áp dụng và bảo đảm nhánh hồ sơ kính hoặc hố gạch.
def _skip_step(
    db: Session, site_id: UUID, step: int, principal: AuthenticatedPrincipal, reason: str
) -> None:
    execute_query(
        db,
        query.SKIP_STEP_1,
        {"site": site_id, "step": step, "actor": principal.user_id, "reason": reason},
    )
    _record_event(db, site_id, principal, "STEP_SKIPPED", step=step, details={"reason": reason})


# Chỉ cộng các khoản đã được Kế toán xác nhận của hợp đồng công trình.
def _confirmed_payment_total(db: Session, contract_id: UUID, installments: set[str]) -> int:
    row = query_one(
        db,
        query.CONFIRMED_PAYMENT_TOTAL_1,
        {"contract": contract_id, "installments": sorted(installments)},
    )
    return int(row["total"]) if row else 0


# Tính số tiền còn thiếu của một đợt theo tổng giá trị và số đã thu.
def _installment_due(db: Session, contract_id: UUID, installment: str, total_amount: int) -> int:
    target_percent = {"DEPOSIT": 0, "PRODUCTION": 40, "DELIVERY": 90, "HANDOVER": 100}[installment]
    total = query_one(
        db,
        query.INSTALLMENT_DUE_1,
        {"contract": contract_id},
    )
    already_paid = int(total["amount"]) if total else 0
    if installment == "DEPOSIT":
        deposit_paid = int(total["deposit"]) if total else 0
        return max(30_000_000 - deposit_paid, 0)
    threshold = (total_amount * target_percent + 99) // 100
    return max(threshold - already_paid, 0)


# Ghi sự kiện thanh toán vào từng công trình của hợp đồng.
def _record_payment_event(
    db: Session,
    contract: dict[str, Any],
    principal: AuthenticatedPrincipal,
    event_type: str,
    receipt_id: UUID,
    installment: str,
    amount: int,
) -> None:
    if contract["project_id"] is None:
        return
    sites = query_many(
        db,
        query.RECORD_PAYMENT_EVENT_1,
        {"project": contract["project_id"]},
    )
    for site in sites:
        _record_event(
            db,
            site["id"],
            principal,
            event_type,
            entity_id=receipt_id,
            details={"installment": installment, "amount": amount},
        )
