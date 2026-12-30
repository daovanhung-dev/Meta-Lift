"""API cho quy trình kỹ thuật theo từng công trình."""

import json
from datetime import UTC, date, datetime, timedelta
from typing import Annotated, Any, Literal
from uuid import UUID

from fastapi import APIRouter, Depends, Header, HTTPException, Path, Request
from pydantic import BaseModel, ConfigDict, Field, model_validator
from sqlalchemy.orm import Session

from app.core.database import execute_query, get_db, query_many, query_one
from app.core.responses import ApiResponse, success_response
from app.core.security.authorization import (
    AuthenticatedPrincipal,
    get_active_admin,
    get_active_media_user,
)
from app.modules.commercial import (
    create_payment_receipt_document,
    ensure_payment_request,
    issue_payment_request,
    settle_payment_requests,
)

router = APIRouter(tags=["qt-kt-workflow"])
DB = Annotated[Session, Depends(get_db)]
Principal = Annotated[AuthenticatedPrincipal, Depends(get_active_media_user)]
GlobalAdmin = Annotated[AuthenticatedPrincipal, Depends(get_active_admin)]


# Kiểm tra người dùng có chức trách đang hoạt động.
def _has_responsibility(db: Session, user_id: UUID, responsibility: str) -> bool:
    return (
        query_one(
            db,
            """SELECT user_id FROM metalift.staff_responsibilities
           WHERE user_id=:user AND responsibility=:responsibility AND revoked_at IS NULL""",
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
        f"""SELECT w.site_id AS "siteId", w.project_id AS "projectId",
                   w.current_step AS "currentStep", w.house_type AS "houseType",
                   w.elevator_type AS "elevatorType", w.floor_count AS "floorCount",
                   w.technician_id AS "technicianId",
                   w.legacy_review_required AS "legacyReviewRequired",
                   w.review_completed_at AS "reviewCompletedAt",
                   w.pit_concrete_completed_at AS "pitConcreteCompletedAt",
                   w.construction_started_at AS "constructionStartedAt",
                   w.frame_arrived_at AS "frameArrivedAt",
                   w.elevator_arrived_at AS "elevatorArrivedAt",
                   w.production_approved_at AS "productionApprovedAt",
                   w.inspection_passed_at AS "inspectionPassedAt",
                   w.handed_over_at AS "handedOverAt",
                   w.service_accepted_at AS "serviceAcceptedAt",
                   w.address_confirmed_at AS "addressConfirmedAt",
                   w.verified_address AS "verifiedAddress",
                   w.planned_measurement_floors AS "plannedMeasurementFloors",
                   w.measurement_plan_approved_by AS "measurementPlanApprovedBy",
                   w.measurement_plan_approved_at AS "measurementPlanApprovedAt",
                   w.maintenance_accepted_at AS "maintenanceAcceptedAt",
                   s.address AS "siteAddress", p.sale_id AS "saleId", p.customer_id AS "customerId",
                   c.id AS "contractId", c.total_amount AS "totalAmount",
                   EXISTS (SELECT 1 FROM metalift.project_customer_links pcl
                           WHERE pcl.project_id=p.id
                             AND pcl.customer_account_id=:principal_id) AS "customerAccess"
            FROM metalift.site_workflows w
            JOIN metalift.sites s ON s.id=w.site_id AND s.project_id=w.project_id
            JOIN metalift.projects p ON p.id=w.project_id
            LEFT JOIN LATERAL (
                SELECT c.id,c.total_amount FROM metalift.contracts c
                LEFT JOIN metalift.contract_signing_records sr ON sr.contract_id=c.id
                WHERE c.project_id=p.id AND c.status='SIGNED'
                ORDER BY sr.signed_at DESC NULLS LAST,c.id DESC LIMIT 1
            ) c ON TRUE
            WHERE w.site_id=:site_id{suffix}""",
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
        """INSERT INTO metalift.site_workflow_events
           (site_id,actor_id,event_type,step_number,entity_id,details)
           VALUES (:site,:actor,:event,:step,:entity,CAST(:details AS jsonb))""",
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
        """SELECT id,payload,status,version FROM metalift.site_workflow_forms
           WHERE site_id=:site AND form_code=:code AND sequence_number=:sequence
             AND status=ANY(CAST(:statuses AS text[]))
           ORDER BY version DESC LIMIT 1""",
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
            """SELECT id FROM metalift.site_workflow_notices
               WHERE site_id=:site AND step_number=:step AND sequence_number=:sequence
                 AND recipient_group='CUSTOMER' AND jsonb_array_length(evidence_refs)>0
               LIMIT 1""",
            {"site": site_id, "step": step, "sequence": sequence},
        )
        is not None
    )


# Kiểm tra loại và quyền sở hữu của từng tệp trước khi ghi nhận sự kiện.
def _require_site_evidence(db: Session, site_id: UUID, refs: list[str], kind: str) -> None:
    row = query_one(
        db,
        """SELECT count(*) AS total FROM metalift.site_workflow_evidence
        WHERE site_id=:site AND evidence_type=:kind AND media_ref=ANY(CAST(:refs AS TEXT[]))""",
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
            """SELECT id FROM metalift.site_workflow_deliveries
               WHERE site_id=:site AND delivery_type=:type LIMIT 1""",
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
            """SELECT id FROM metalift.site_workflow_tasks
               WHERE site_id=:site AND task_type=:type AND step_number=:step
                 AND CAST(installment AS TEXT) IS NOT DISTINCT FROM CAST(:installment AS TEXT)
                 AND status='SENT' AND jsonb_array_length(evidence_refs)>0
               LIMIT 1""",
            {
                "site": site_id,
                "type": task_type,
                "step": step,
                "installment": installment,
            },
        )
        is not None
    )


# Chuẩn hóa biểu mẫu, giữ payload có cấu trúc và giới hạn kích thước.
class WorkflowForm(BaseModel):
    model_config = ConfigDict(extra="forbid")

    sequenceNumber: int = Field(default=1, ge=1, le=1000)
    version: int = Field(default=1, ge=1)
    payload: dict[str, object]
    submit: bool = False

    # Từ chối payload rỗng để tránh tạo biểu mẫu giả.
    @model_validator(mode="after")
    def validate_payload(self) -> "WorkflowForm":
        if not self.payload:
            raise ValueError("Biểu mẫu cần có dữ liệu.")
        if len(json.dumps(self.payload, ensure_ascii=False, default=str)) > 250_000:
            raise ValueError("Biểu mẫu vượt giới hạn lưu trữ.")
        return self


# Nhận quyết định duyệt hoặc yêu cầu cập nhật biểu mẫu.
class FormDecision(BaseModel):
    model_config = ConfigDict(extra="forbid")

    decision: Literal["APPROVE", "REQUEST_CHANGES"]
    reason: str | None = Field(default=None, max_length=4000)


# Ghi thông tin phân công hoặc thay thế Kỹ thuật viên.
class SiteAssignment(BaseModel):
    model_config = ConfigDict(extra="forbid")

    technicianId: UUID
    reason: str | None = Field(default=None, max_length=4000)
    handoverNotes: str | None = Field(default=None, max_length=10000)


# Ghi nhận điều kiện rà soát dữ liệu dự án cũ.
class LegacyReconciliation(BaseModel):
    model_config = ConfigDict(extra="forbid")

    houseType: Literal["NEW", "RENOVATION"]
    elevatorType: Literal["GLASS", "MASONRY"]
    floorCount: int = Field(ge=1, le=100)
    technicianId: UUID
    currentStep: int = Field(default=1, ge=1, le=16)
    completedSteps: list[int] = Field(default_factory=list, max_length=15)
    confirmation: str = Field(min_length=20, max_length=4000)

    # Đảm bảo bước hiện hành và các bước đã đối chiếu không mâu thuẫn.
    @model_validator(mode="after")
    def validate_completed_steps(self) -> "LegacyReconciliation":
        if len(set(self.completedSteps)) != len(self.completedSteps):
            raise ValueError("Danh sách bước đã hoàn tất bị trùng.")
        if any(step < 1 or step >= self.currentStep or step > 16 for step in self.completedSteps):
            raise ValueError("Các bước đã đối chiếu phải đứng trước bước hiện hành.")
        expected = set(range(1, self.currentStep))
        if self.elevatorType == "MASONRY":
            expected.discard(8)
        if set(self.completedSteps) != expected:
            raise ValueError("Cần đối chiếu liên tục mọi bước trước bước hiện hành.")
        return self


# Nhận các cờ và ghi chú của bước workflow đang thực hiện.
class StepCompletion(BaseModel):
    model_config = ConfigDict(extra="forbid")

    sequenceNumber: int = Field(default=1, ge=1, le=100)
    reason: str | None = Field(default=None, max_length=4000)
    fields: dict[str, object] = Field(default_factory=dict)


# Cấp hoặc thu hồi một chức trách nội bộ qua Admin toàn cục.
class ResponsibilityCommand(BaseModel):
    model_config = ConfigDict(extra="forbid")

    responsibility: Literal["TECHNICAL_MANAGER", "ACCOUNTING", "MATERIALS", "MAINTENANCE"]


# Ghi nhận một khoản tiền đã nhận, chờ Kế toán xác nhận.
class PaymentReceipt(BaseModel):
    model_config = ConfigDict(extra="forbid")

    installment: Literal["DEPOSIT", "PRODUCTION", "DELIVERY", "HANDOVER"]
    amount: int = Field(gt=0, le=10_000_000_000)
    receivedAt: datetime
    paymentReference: str | None = Field(default=None, max_length=128)
    evidenceRefs: list[str] = Field(default_factory=list, max_length=12)

    # Bắt buộc thời điểm có múi giờ để lưu đúng sự kiện nhận tiền.
    @model_validator(mode="after")
    def validate_received_at(self) -> "PaymentReceipt":
        if self.receivedAt.tzinfo is None or self.receivedAt.utcoffset() is None:
            raise ValueError("receivedAt phải có múi giờ.")
        if any(not item.strip() or len(item) > 512 for item in self.evidenceRefs):
            raise ValueError("Tham chiếu chứng từ không hợp lệ.")
        if not self.evidenceRefs:
            raise ValueError("Cần kèm ảnh hoặc liên kết chứng từ thanh toán.")
        return self


# Khai báo giá trị hợp đồng trước khi nhập khoản thu.
class ContractAmount(BaseModel):
    model_config = ConfigDict(extra="forbid")

    totalAmount: int = Field(gt=0, le=100_000_000_000)


# Ghi chú gửi thủ công qua nhóm Zalo cùng nội dung bằng chữ và bằng chứng.
class ManualNotice(BaseModel):
    model_config = ConfigDict(extra="forbid")

    stepNumber: int = Field(ge=1, le=5)
    sequenceNumber: int = Field(default=1, ge=1, le=100)
    recipientGroup: Literal["COMPANY", "CUSTOMER"]
    message: str = Field(min_length=1, max_length=10000)
    sentAt: datetime
    evidenceRefs: list[str] = Field(default_factory=list, max_length=12)

    # Đòi thời điểm có múi giờ và nội dung khuyến cáo bằng chữ.
    @model_validator(mode="after")
    def validate_notice(self) -> "ManualNotice":
        if self.sentAt.tzinfo is None or self.sentAt.utcoffset() is None:
            raise ValueError("sentAt phải có múi giờ.")
        if not self.evidenceRefs:
            raise ValueError("Cần ảnh hoặc liên kết bằng chứng tin nhắn Zalo.")
        if any(not item.strip() or len(item) > 512 for item in self.evidenceRefs):
            raise ValueError("Tham chiếu bằng chứng không hợp lệ.")
        return self


# Tạo giao việc nội bộ cho đề nghị thanh toán hoặc gửi đơn sản xuất.
class WorkflowTaskCreate(BaseModel):
    model_config = ConfigDict(extra="forbid", str_strip_whitespace=True)

    taskType: Literal["PAYMENT_REQUEST", "PRODUCTION_ORDER"]
    stepNumber: int = Field(ge=6, le=14)
    installment: Literal["PRODUCTION", "DELIVERY", "HANDOVER"] | None = None
    instructions: str = Field(min_length=5, max_length=4000)

    # Giữ đúng đợt thanh toán hoặc bước đặt sản xuất theo quy trình.
    @model_validator(mode="after")
    def validate_task_scope(self) -> "WorkflowTaskCreate":
        expected_installments = {6: "PRODUCTION", 9: "DELIVERY", 14: "HANDOVER"}
        if self.taskType == "PAYMENT_REQUEST":
            if expected_installments.get(self.stepNumber) != self.installment:
                raise ValueError("Đợt đề nghị thanh toán không khớp bước QT-KT-01.")
        elif self.stepNumber != 6 or self.installment is not None:
            raise ValueError("Đơn sản xuất chỉ áp dụng ở bước 6 và không có đợt thu.")
        return self


# Ghi người gửi, thời điểm và bằng chứng khi hoàn thành việc gửi bên ngoài.
class WorkflowTaskSent(BaseModel):
    model_config = ConfigDict(extra="forbid", str_strip_whitespace=True)

    sentAt: datetime
    externalReference: str | None = Field(default=None, max_length=1000)
    evidenceRefs: list[str] = Field(min_length=1, max_length=12)

    # Yêu cầu thời điểm có múi giờ và các mã bằng chứng khác nhau.
    @model_validator(mode="after")
    def validate_sent_evidence(self) -> "WorkflowTaskSent":
        if self.sentAt.tzinfo is None or self.sentAt.utcoffset() is None:
            raise ValueError("sentAt phải có múi giờ.")
        if any(not ref.strip() or len(ref) > 512 for ref in self.evidenceRefs):
            raise ValueError("Tham chiếu bằng chứng không hợp lệ.")
        if len(set(self.evidenceRefs)) != len(self.evidenceRefs):
            raise ValueError("Bằng chứng gửi bên ngoài bị trùng.")
        return self


# Tạo một phát sinh kèm người chịu trách nhiệm và ngày hẹn.
class WorkflowIssue(BaseModel):
    model_config = ConfigDict(extra="forbid")

    summary: str = Field(min_length=1, max_length=10000)
    stepNumber: int = Field(ge=1, le=16)
    sequenceNumber: int = Field(default=1, ge=1, le=100)
    resolutionOwner: str = Field(min_length=1, max_length=255)
    dueDate: date
    estimatedCost: int | None = Field(default=None, ge=0, le=10_000_000_000)
    gapMillimeters: float | None = Field(default=None, ge=0, le=100000)
    evidenceRefs: list[str] = Field(default_factory=list, max_length=12)


# Cập nhật BM-10 với người xử lý, hạn, chi phí thực tế và tình trạng.
class WorkflowIssueUpdate(BaseModel):
    model_config = ConfigDict(extra="forbid", str_strip_whitespace=True)

    status: Literal["OPEN", "IN_PROGRESS", "DONE", "CANCELLED"]
    resolutionOwner: str = Field(min_length=1, max_length=255)
    dueDate: date
    actualCost: int | None = Field(default=None, ge=0, le=10_000_000_000)
    reason: str = Field(min_length=1, max_length=4000)


# TP Kỹ thuật ghi kết luận khe hở sau khi đánh giá tình trạng chứng cứ.
class GapDecision(BaseModel):
    model_config = ConfigDict(extra="forbid", str_strip_whitespace=True)

    responsibility: Literal["HOMEOWNER", "COMPANY"]
    evidenceAssessment: Literal["COMPLETE", "INCOMPLETE", "CONFLICTING"]
    reason: str = Field(min_length=10, max_length=4000)


# Lưu nội dung rà soát sổ phát sinh và trạng thái từng dòng tại thời điểm kiểm tra.
class IssueReview(BaseModel):
    model_config = ConfigDict(extra="forbid", str_strip_whitespace=True)
    notes: str = Field(min_length=1, max_length=4000)


# Ghi nhận thời điểm nhận từng đợt hàng và bằng chứng bàn giao.
class DeliveryRecord(BaseModel):
    model_config = ConfigDict(extra="forbid")

    deliveryType: Literal["FRAME", "ELEVATOR", "GLASS"]
    sequenceNumber: int = Field(default=1, ge=1, le=100)
    arrivedAt: datetime
    evidenceRefs: list[str] = Field(default_factory=list, max_length=12)

    # Bắt buộc ngày giờ có múi giờ và tham chiếu bằng chứng hợp lệ.
    @model_validator(mode="after")
    def validate_delivery(self) -> "DeliveryRecord":
        if self.arrivedAt.tzinfo is None or self.arrivedAt.utcoffset() is None:
            raise ValueError("arrivedAt phải có múi giờ.")
        if any(not item.strip() or len(item) > 512 for item in self.evidenceRefs):
            raise ValueError("Tham chiếu bằng chứng không hợp lệ.")
        if not self.evidenceRefs:
            raise ValueError("Cần ảnh chứng minh đợt hàng đã về công trình.")
        return self


# TP Kỹ thuật phê duyệt lịch tầng khảo sát riêng cho nhà ngoài bảng.
class MeasurementPlan(BaseModel):
    model_config = ConfigDict(extra="forbid")

    floors: list[int] = Field(min_length=1, max_length=30)
    reason: str = Field(min_length=10, max_length=4000)

    # Yêu cầu danh sách tầng duy nhất và tăng dần để giữ đúng thứ tự kiểm tra.
    @model_validator(mode="after")
    def validate_floors(self) -> "MeasurementPlan":
        if self.floors != sorted(set(self.floors)) or any(floor < 1 for floor in self.floors):
            raise ValueError("Các tầng phải duy nhất, hợp lệ và theo thứ tự tăng dần.")
        return self


# Tạo mẫu BM-11 theo loại thang để TP Kỹ thuật duyệt.
class MaintenanceTemplate(BaseModel):
    model_config = ConfigDict(extra="forbid", str_strip_whitespace=True)

    elevatorType: Literal["GLASS", "MASONRY"]
    items: list[str] = Field(min_length=1, max_length=10)

    # Từ chối dòng trống hoặc trùng để checklist không thể bỏ sót mục.
    @model_validator(mode="after")
    def validate_items(self) -> "MaintenanceTemplate":
        if any(not item or len(item) > 500 for item in self.items):
            raise ValueError("Mỗi dòng BM-11 cần nội dung từ 1 đến 500 ký tự.")
        if len({item.casefold() for item in self.items}) != len(self.items):
            raise ValueError("Các dòng BM-11 không được trùng nhau.")
        return self


# Ghi nhận bên Bảo trì đã tiếp nhận sau khi bàn giao nội bộ.
class MaintenanceAcceptance(BaseModel):
    model_config = ConfigDict(extra="forbid", str_strip_whitespace=True)

    acceptedAt: datetime
    notes: str = Field(min_length=10, max_length=4000)

    # Chỉ nhận thời điểm có múi giờ.
    @model_validator(mode="after")
    def validate_acceptance(self) -> "MaintenanceAcceptance":
        if self.acceptedAt.tzinfo is None or self.acceptedAt.utcoffset() is None:
            raise ValueError("acceptedAt phải có múi giờ.")
        return self


# Nhận lý do và lựa chọn khi TP Kỹ thuật duyệt mẫu BM-11.
class MaintenanceTemplateDecision(BaseModel):
    model_config = ConfigDict(extra="forbid", str_strip_whitespace=True)

    decision: Literal["APPROVE", "RETIRE"]
    reason: str | None = Field(default=None, max_length=4000)


# Giao danh sách chức trách cho tài khoản và ghi người cấp quyền.
@router.get("/staff/responsibilities", response_model=ApiResponse)
def list_my_responsibilities(
    principal: Principal,
    db: DB,
    user_id: UUID | None = None,
) -> ApiResponse:
    target = (
        user_id
        if principal.role == "ADMIN" and principal.admin_scope == "GLOBAL"
        else principal.user_id
    )
    rows = query_many(
        db,
        """SELECT responsibility,granted_at AS "grantedAt",granted_by AS "grantedBy"
           FROM metalift.staff_responsibilities
           WHERE user_id=:user AND revoked_at IS NULL ORDER BY responsibility""",
        {"user": target},
    )
    return success_response(data={"userId": target, "responsibilities": rows})


# Liệt kê Kỹ thuật viên đang có chức trách Bảo trì để tránh phân công sai quyền.
@router.get("/workflow/maintenance-technicians", response_model=ApiResponse)
def list_maintenance_technicians(
    principal: Principal,
    db: DB,
) -> ApiResponse:
    if not (
        (principal.role == "ADMIN" and principal.admin_scope == "GLOBAL")
        or _has_responsibility(db, principal.user_id, "MAINTENANCE")
    ):
        raise HTTPException(status_code=403, detail="Cần quyền Admin GLOBAL hoặc Bảo trì.")
    rows = query_many(
        db,
        """SELECT a.id AS "technicianId",a.display_name AS "displayName"
           FROM metalift.user_accounts a
           JOIN metalift.staff_responsibilities sr ON sr.user_id=a.id
             AND sr.responsibility='MAINTENANCE' AND sr.revoked_at IS NULL
           WHERE a.role='TECHNICIAN' AND a.is_active
           ORDER BY a.display_name,a.id""",
    )
    return success_response(data=rows)


# Liệt kê Kỹ thuật viên đang hoạt động cho TP Kỹ thuật phân công theo site.
@router.get("/workflow/technical-technicians", response_model=ApiResponse)
def list_technical_technicians(
    principal: Principal,
    db: DB,
) -> ApiResponse:
    if not (
        (principal.role == "ADMIN" and principal.admin_scope == "GLOBAL")
        or _has_responsibility(db, principal.user_id, "TECHNICAL_MANAGER")
    ):
        raise HTTPException(status_code=403, detail="Cần quyền Admin GLOBAL hoặc TP Kỹ thuật.")
    rows = query_many(
        db,
        """SELECT id AS "technicianId",display_name AS "displayName"
           FROM metalift.user_accounts WHERE role='TECHNICIAN' AND is_active
           ORDER BY display_name,id""",
    )
    return success_response(data=rows)


# Cấp chức trách chuyên môn cho nhân sự có tài khoản đang hoạt động.
@router.put("/admin/staff/{user_id}/responsibilities", response_model=ApiResponse)
def grant_responsibility(
    user_id: Annotated[UUID, Path()],
    payload: ResponsibilityCommand,
    principal: GlobalAdmin,
    db: DB,
    request: Request,
) -> ApiResponse:
    account = query_one(
        db,
        "SELECT role,is_active FROM metalift.user_accounts WHERE id=:user FOR UPDATE",
        {"user": user_id},
    )
    if (
        account is None
        or account["role"] not in {"ADMIN", "SALE", "TECHNICIAN"}
        or not account["is_active"]
    ):
        raise HTTPException(status_code=404, detail="Không tìm thấy nhân sự nội bộ đang hoạt động.")
    execute_query(
        db,
        """INSERT INTO metalift.staff_responsibilities(user_id,responsibility,granted_by)
           VALUES (:user,:responsibility,:actor)
           ON CONFLICT (user_id,responsibility) DO UPDATE
           SET granted_by=:actor,granted_at=clock_timestamp(),revoked_at=NULL,revoked_by=NULL""",
        {"user": user_id, "responsibility": payload.responsibility, "actor": principal.user_id},
    )
    execute_query(
        db,
        """INSERT INTO metalift.staff_responsibility_events
           (user_id,responsibility,action,actor_id)
           VALUES (:user,:responsibility,'GRANTED',:actor)""",
        {"user": user_id, "responsibility": payload.responsibility, "actor": principal.user_id},
    )
    db.commit()
    return success_response(
        data={"userId": user_id, "responsibility": payload.responsibility},
        settings=request.app.state.settings,
    )


# Thu hồi chức trách đang hoạt động và ghi người thực hiện.
@router.delete(
    "/admin/staff/{user_id}/responsibilities/{responsibility}", response_model=ApiResponse
)
def revoke_responsibility(
    user_id: Annotated[UUID, Path()],
    responsibility: Literal["TECHNICAL_MANAGER", "ACCOUNTING", "MATERIALS", "MAINTENANCE"],
    principal: GlobalAdmin,
    db: DB,
    request: Request,
) -> ApiResponse:
    result = query_one(
        db,
        """UPDATE metalift.staff_responsibilities
           SET revoked_at=clock_timestamp(),revoked_by=:actor
           WHERE user_id=:user AND responsibility=:responsibility AND revoked_at IS NULL
           RETURNING user_id""",
        {"user": user_id, "responsibility": responsibility, "actor": principal.user_id},
    )
    if result is None:
        raise HTTPException(status_code=404, detail="Không tìm thấy chức trách đang hoạt động.")
    execute_query(
        db,
        """INSERT INTO metalift.staff_responsibility_events
           (user_id,responsibility,action,actor_id)
           VALUES (:user,:responsibility,'REVOKED',:actor)""",
        {"user": user_id, "responsibility": responsibility, "actor": principal.user_id},
    )
    db.commit()
    return success_response(
        data={"userId": user_id, "responsibility": responsibility, "revoked": True},
        settings=request.app.state.settings,
    )


# Trả tiến độ, các lần biểu mẫu, phân công, chứng cứ Zalo và sự kiện.
@router.get("/sites/{site_id}/workflow", response_model=ApiResponse)
def get_site_workflow(
    site_id: Annotated[UUID, Path()],
    principal: Principal,
    db: DB,
) -> ApiResponse:
    workflow = _load_workflow(db, site_id, principal)
    steps = query_many(
        db,
        """SELECT step_number AS "stepNumber",status,completed_at AS "completedAt",
                  completed_by AS "completedBy",reason
           FROM metalift.site_workflow_steps WHERE site_id=:site ORDER BY step_number""",
        {"site": site_id},
    )
    forms = query_many(
        db,
        """SELECT id AS "formId",form_code AS "formCode",sequence_number AS "sequenceNumber",
                  version,status,payload,submitted_at AS "submittedAt",decided_at AS "decidedAt",
                  decision_reason AS "decisionReason"
           FROM metalift.site_workflow_forms WHERE site_id=:site
           ORDER BY form_code,sequence_number,version DESC""",
        {"site": site_id},
    )
    events = query_many(
        db,
        """SELECT event_type AS "eventType",step_number AS "stepNumber",
                  actor_id AS "actorId",details,occurred_at AS "occurredAt"
           FROM metalift.site_workflow_events WHERE site_id=:site
           ORDER BY occurred_at DESC LIMIT 100""",
        {"site": site_id},
    )
    notices = query_many(
        db,
        """SELECT id,step_number AS "stepNumber",sequence_number AS "sequenceNumber",
                  recipient_group AS "recipientGroup",
                  message,sent_at AS "sentAt",sent_by AS "sentBy",evidence_refs AS "evidenceRefs"
           FROM metalift.site_workflow_notices WHERE site_id=:site ORDER BY sent_at DESC""",
        {"site": site_id},
    )
    deliveries = query_many(
        db,
        """SELECT id,delivery_type AS "deliveryType",sequence_number AS "sequenceNumber",
                  arrived_at AS "arrivedAt",recorded_by AS "recordedBy",
                  evidence_refs AS "evidenceRefs"
           FROM metalift.site_workflow_deliveries
           WHERE site_id=:site ORDER BY arrived_at,delivery_type,sequence_number""",
        {"site": site_id},
    )
    tasks = query_many(
        db,
        """SELECT t.id,t.task_type AS "taskType",t.step_number AS "stepNumber",
                  t.installment,t.assigned_to AS "assignedTo",
                  assigned.display_name AS "assignedName",
                  t.created_by AS "createdBy",creator.display_name AS "createdByName",
                  t.instructions,t.status,t.sent_by AS "sentBy",sender.display_name AS "sentByName",
                  t.sent_at AS "sentAt",t.external_reference AS "externalReference",
                  t.evidence_refs AS "evidenceRefs",t.created_at AS "createdAt",
                  (t.assigned_to=:actor) AS "assignedToViewer"
           FROM metalift.site_workflow_tasks t
           JOIN metalift.user_accounts assigned ON assigned.id=t.assigned_to
           JOIN metalift.user_accounts creator ON creator.id=t.created_by
           LEFT JOIN metalift.user_accounts sender ON sender.id=t.sent_by
           WHERE t.site_id=:site ORDER BY t.created_at DESC,t.id""",
        {"site": site_id, "actor": principal.user_id},
    )
    issues = query_many(
        db,
        """SELECT id,step_number AS "stepNumber",sequence_number AS "sequenceNumber",
                  summary,"resolution_owner" AS "resolutionOwner",due_date AS "dueDate",
                  status,estimated_cost AS "estimatedCost",actual_cost AS "actualCost",
                  gap_millimeters AS "gapMillimeters",gap_responsibility AS "gapResponsibility",
                  gap_decision_reason AS "gapDecisionReason",evidence_refs AS "evidenceRefs",
                  completed_at AS "completedAt"
           FROM metalift.site_workflow_issues WHERE site_id=:site ORDER BY created_at DESC""",
        {"site": site_id},
    )
    legacy_snapshot = (
        query_one(
            db,
            """SELECT source_snapshot AS "sourceSnapshot",captured_at AS "capturedAt"
               FROM metalift.site_workflow_legacy_snapshots WHERE site_id=:site""",
            {"site": site_id},
        )
        if workflow["legacyReviewRequired"]
        else None
    )
    public_workflow = dict(workflow)
    if principal.role == "CUSTOMER":
        for private_key in ("saleId", "customerId", "contractId", "totalAmount"):
            public_workflow.pop(private_key, None)
        steps = [
            {key: value for key, value in item.items() if key not in {"completedBy", "reason"}}
            for item in steps
        ]
    data: dict[str, Any] = {
        "workflow": public_workflow,
        "steps": steps,
        "forms": forms,
        "events": events,
        "notices": notices,
        "issues": issues,
        "deliveries": deliveries,
        "tasks": tasks,
        "legacySnapshot": legacy_snapshot,
    }
    if principal.role != "CUSTOMER":
        data["lastIssueReview"] = query_one(
            db,
            """SELECT actor_id AS "actorId",occurred_at AS "reviewedAt",details
           FROM metalift.site_workflow_events WHERE site_id=:site AND event_type='ISSUE_UPDATED'
           AND details->>'review'='BM-10' ORDER BY occurred_at DESC LIMIT 1""",
            {"site": site_id},
        )
    if principal.role == "CUSTOMER":
        data["forms"] = [
            {key: value for key, value in item.items() if key != "payload"} for item in forms
        ]
        data["events"] = []
        data["issues"] = []
        data["deliveries"] = []
        data["tasks"] = []
        data["legacySnapshot"] = None
        data["notices"] = [item for item in notices if item["recipientGroup"] == "CUSTOMER"]
    return success_response(data=data)


# Giao việc thanh toán hoặc đặt sản xuất cho đúng người phụ trách nội bộ.
@router.post("/sites/{site_id}/workflow/tasks", response_model=ApiResponse, status_code=201)
def create_workflow_task(
    site_id: Annotated[UUID, Path()],
    payload: WorkflowTaskCreate,
    principal: Principal,
    db: DB,
    request: Request,
) -> ApiResponse:
    workflow = _load_workflow(db, site_id, principal, lock=True)
    global_admin = principal.role == "ADMIN" and principal.admin_scope == "GLOBAL"
    if payload.taskType == "PAYMENT_REQUEST":
        if not global_admin:
            _require_responsibility(db, principal.user_id, "ACCOUNTING")
        allowed_current_steps = {
            6: {6},
            9: {7, 8, 9},
            14: {14},
        }
        if workflow["currentStep"] not in allowed_current_steps[payload.stepNumber]:
            raise HTTPException(
                status_code=409,
                detail="Chỉ giao đề nghị thanh toán trong giai đoạn tương ứng của QT-KT-01.",
            )
        assignee = workflow["saleId"]
        if assignee is None:
            raise HTTPException(status_code=409, detail="Công trình chưa có KD phụ trách.")
        if workflow["contractId"] is None:
            raise HTTPException(status_code=409, detail="Công trình chưa có hợp đồng đã ký.")
        if payload.installment is None:
            raise HTTPException(status_code=422, detail="Đề nghị thanh toán cần có đợt thu.")
        payment_request = ensure_payment_request(
            db,
            workflow["contractId"],
            payload.installment,
            site_id=site_id,
            actor_id=principal.user_id,
        )
        if payment_request is None:
            raise HTTPException(
                status_code=409,
                detail="Không còn số tiền phải đề nghị ở mốc thanh toán này.",
            )
        if payment_request["status"] == "DRAFT":
            payment_request = issue_payment_request(db, payment_request["id"], principal.user_id)
        payment_request_id = payment_request["id"]
        instructions = payload.instructions.strip()
    else:
        if not global_admin:
            _require_responsibility(db, principal.user_id, "TECHNICAL_MANAGER")
        if workflow["currentStep"] != 6:
            raise HTTPException(status_code=409, detail="Đơn sản xuất chỉ được giao ở bước L4.")
        if (
            workflow["contractId"] is None
            or workflow["totalAmount"] is None
            or workflow["productionApprovedAt"] is None
        ):
            raise HTTPException(
                status_code=409,
                detail="Cần TP Kỹ thuật duyệt BM-05 và có giá trị hợp đồng trước khi đặt sản xuất.",
            )
        minimum = (int(workflow["totalAmount"]) * 40 + 99) // 100
        if (
            _confirmed_payment_total(db, workflow["contractId"], {"DEPOSIT", "PRODUCTION"})
            < minimum
        ):
            raise HTTPException(
                status_code=409,
                detail="Chưa xác nhận đủ 40% nên chưa được gửi đơn sản xuất.",
            )
        assignee = principal.user_id
        instructions = payload.instructions.strip()
        payment_request_id = None
    duplicate = query_one(
        db,
        """SELECT id FROM metalift.site_workflow_tasks
           WHERE site_id=:site AND task_type=:type AND step_number=:step
             AND CAST(installment AS TEXT) IS NOT DISTINCT FROM CAST(:installment AS TEXT)
             AND assigned_to=:assignee AND status='ASSIGNED' LIMIT 1""",
        {
            "site": site_id,
            "type": payload.taskType,
            "step": payload.stepNumber,
            "installment": payload.installment,
            "assignee": assignee,
        },
    )
    if duplicate is not None:
        raise HTTPException(status_code=409, detail="Đã có giao việc đang chờ xử lý cho đợt này.")
    task = query_one(
        db,
        """INSERT INTO metalift.site_workflow_tasks
           (site_id,task_type,step_number,installment,assigned_to,created_by,instructions,
            payment_request_id)
           VALUES (:site,:type,:step,:installment,:assignee,:actor,:instructions,:payment_request)
           RETURNING id,task_type AS "taskType",step_number AS "stepNumber",installment,
                     assigned_to AS "assignedTo",created_by AS "createdBy",instructions,
                     status,created_at AS "createdAt",payment_request_id AS "paymentRequestId" """,
        {
            "site": site_id,
            "type": payload.taskType,
            "step": payload.stepNumber,
            "installment": payload.installment,
            "assignee": assignee,
            "actor": principal.user_id,
            "instructions": instructions,
            "payment_request": payment_request_id,
        },
    )
    if task is None:
        raise HTTPException(status_code=500, detail="Không tạo được giao việc nội bộ.")
    _record_event(
        db,
        site_id,
        principal,
        "TASK_CREATED",
        step=payload.stepNumber,
        entity_id=task["id"],
        details={"taskType": payload.taskType, "installment": payload.installment},
    )
    db.commit()
    return success_response(data=task, settings=request.app.state.settings)


# Lưu bằng chứng đã gửi đề nghị thanh toán hoặc đơn đặt sản xuất bên ngoài.
@router.post("/sites/{site_id}/workflow/tasks/{task_id}/sent", response_model=ApiResponse)
def mark_workflow_task_sent(
    site_id: Annotated[UUID, Path()],
    task_id: Annotated[UUID, Path()],
    payload: WorkflowTaskSent,
    principal: Principal,
    db: DB,
    request: Request,
) -> ApiResponse:
    workflow = _load_workflow(db, site_id, principal, lock=True)
    global_admin = principal.role == "ADMIN" and principal.admin_scope == "GLOBAL"
    task = query_one(
        db,
        """SELECT id,task_type,step_number,installment,assigned_to,status,payment_request_id
           FROM metalift.site_workflow_tasks
           WHERE id=:task AND site_id=:site FOR UPDATE""",
        {"task": task_id, "site": site_id},
    )
    if task is None:
        raise HTTPException(status_code=404, detail="Không tìm thấy giao việc.")
    if task["assigned_to"] != principal.user_id and not global_admin:
        raise HTTPException(status_code=403, detail="Chỉ người được giao mới xác nhận đã gửi.")
    if task["task_type"] == "PRODUCTION_ORDER" and workflow["productionApprovedAt"] is None:
        raise HTTPException(409, "Cần duyệt phiên bản BM-05 mới nhất trước khi gửi đơn.")
    if task["status"] != "ASSIGNED":
        raise HTTPException(status_code=409, detail="Giao việc đã được xử lý hoặc hủy.")
    evidence = query_one(
        db,
        """SELECT count(*) AS total FROM metalift.site_workflow_evidence
           WHERE site_id=:site AND evidence_type IN ('PHOTO','DOCUMENT','ZALO')
             AND media_ref=ANY(CAST(:refs AS TEXT[]))""",
        {"site": site_id, "refs": payload.evidenceRefs},
    )
    if evidence is None or int(evidence["total"]) != len(payload.evidenceRefs):
        raise HTTPException(
            status_code=422,
            detail="Bằng chứng gửi phải nằm trong kho của công trình này.",
        )
    sent_at = payload.sentAt.astimezone(UTC)
    tolerance = timedelta(
        seconds=request.app.state.settings.constants.client_clock_skew_tolerance_seconds
    )
    if sent_at > datetime.now(UTC) + tolerance:
        raise HTTPException(status_code=422, detail="Thời điểm gửi không được ở tương lai.")
    updated = query_one(
        db,
        """UPDATE metalift.site_workflow_tasks SET status='SENT',sent_by=:actor,
           sent_at=:sent,external_reference=:reference,evidence_refs=CAST(:evidence AS jsonb),
           updated_at=clock_timestamp()
           WHERE id=:task AND site_id=:site AND status='ASSIGNED'
           RETURNING id,task_type AS "taskType",step_number AS "stepNumber",installment,
             sent_by AS "sentBy",sent_at AS "sentAt",external_reference AS "externalReference",
             evidence_refs AS "evidenceRefs",status""",
        {
            "task": task_id,
            "site": site_id,
            "actor": principal.user_id,
            "sent": sent_at,
            "reference": payload.externalReference,
            "evidence": json.dumps(payload.evidenceRefs),
        },
    )
    if updated is None:
        raise HTTPException(status_code=409, detail="Giao việc vừa được cập nhật.")
    if task["payment_request_id"] is not None:
        payment_request = query_one(
            db,
            """UPDATE metalift.commercial_payment_requests
               SET status='SENT',sent_by=:actor,sent_at=:sent,evidence_refs=CAST(:evidence AS jsonb)
               WHERE id=:id AND status='ISSUED'
               RETURNING id,status,sent_at AS "sentAt" """,
            {
                "id": task["payment_request_id"],
                "actor": principal.user_id,
                "sent": sent_at,
                "evidence": json.dumps(payload.evidenceRefs),
            },
        )
        if payment_request is None:
            raise HTTPException(status_code=409, detail="Đề nghị thanh toán vừa được cập nhật.")
        updated["paymentRequest"] = payment_request
    _record_event(
        db,
        site_id,
        principal,
        "TASK_SENT",
        step=task["step_number"],
        entity_id=task_id,
        details={"taskType": task["task_type"], "evidenceRefs": payload.evidenceRefs},
    )
    db.commit()
    return success_response(data=updated, settings=request.app.state.settings)


# Liệt kê công trình người dùng có thể xử lý theo vai trò hoặc chức trách.
@router.get("/workflow/my/sites", response_model=ApiResponse)
def list_my_site_workflows(principal: Principal, db: DB) -> ApiResponse:
    rows = query_many(
        db,
        """SELECT w.site_id AS "siteId",w.project_id AS "projectId",
                  s.address AS "siteAddress",w.current_step AS "currentStep",
                  w.house_type AS "houseType",w.elevator_type AS "elevatorType",
                  w.floor_count AS "floorCount",
                  w.legacy_review_required AS "legacyReviewRequired"
           FROM metalift.site_workflows w
           JOIN metalift.sites s ON s.id=w.site_id AND s.project_id=w.project_id
           JOIN metalift.projects p ON p.id=w.project_id
           WHERE (CAST(:role AS TEXT)='ADMIN' AND CAST(:scope AS TEXT)='GLOBAL')
              OR (CAST(:role AS TEXT)='SALE' AND p.sale_id=:actor)
              OR (CAST(:role AS TEXT)='TECHNICIAN' AND w.technician_id=:actor)
              OR (CAST(:role AS TEXT)='CUSTOMER' AND EXISTS (
                    SELECT 1 FROM metalift.project_customer_links pcl
                    WHERE pcl.project_id=p.id AND pcl.customer_account_id=:actor))
              OR EXISTS (SELECT 1 FROM metalift.staff_responsibilities sr
                    WHERE sr.user_id=:actor AND sr.revoked_at IS NULL)
           ORDER BY s.created_at DESC,s.id""",
        {
            "role": principal.role,
            "scope": principal.admin_scope,
            "actor": principal.user_id,
        },
    )
    return success_response(data=rows)


# Liệt kê các công trình trong dự án theo phạm vi người dùng hiện tại.
@router.get("/projects/{project_id}/site-workflows", response_model=ApiResponse)
def list_project_site_workflows(
    project_id: Annotated[UUID, Path()],
    principal: Principal,
    db: DB,
) -> ApiResponse:
    access = query_one(
        db,
        """SELECT p.id FROM metalift.projects p
           WHERE p.id=:project AND (
             (CAST(:role AS TEXT)='ADMIN' AND CAST(:scope AS TEXT)='GLOBAL')
             OR (CAST(:role AS TEXT)='SALE' AND p.sale_id=:actor)
             OR (CAST(:role AS TEXT)='TECHNICIAN' AND EXISTS (
               SELECT 1 FROM metalift.site_workflows sw
               WHERE sw.project_id=p.id AND sw.technician_id=:actor))
             OR (CAST(:role AS TEXT)='CUSTOMER' AND EXISTS (
               SELECT 1 FROM metalift.project_customer_links pcl
               WHERE pcl.project_id=p.id AND pcl.customer_account_id=:actor))
             OR EXISTS (SELECT 1 FROM metalift.staff_responsibilities sr
               WHERE sr.user_id=:actor AND sr.revoked_at IS NULL))""",
        {
            "project": project_id,
            "role": principal.role,
            "scope": principal.admin_scope,
            "actor": principal.user_id,
        },
    )
    if access is None:
        raise HTTPException(status_code=404, detail="Không tìm thấy dự án trong phạm vi tài khoản.")
    rows = query_many(
        db,
        """SELECT w.site_id AS "siteId",s.address AS "siteAddress",
                  w.current_step AS "currentStep",w.house_type AS "houseType",
                  w.elevator_type AS "elevatorType",w.floor_count AS "floorCount",
                  w.legacy_review_required AS "legacyReviewRequired",
                  (SELECT count(*) FROM metalift.site_workflow_steps sws
                   WHERE sws.site_id=w.site_id AND sws.status IN ('COMPLETED','SKIPPED'))
                    AS "completedStepCount"
           FROM metalift.site_workflows w
           JOIN metalift.sites s ON s.id=w.site_id AND s.project_id=w.project_id
           WHERE w.project_id=:project ORDER BY s.created_at,s.id""",
        {"project": project_id},
    )
    return success_response(data=rows)


# Lưu nháp hoặc gửi phiên bản BM-01 đến BM-11.
@router.put("/sites/{site_id}/workflow/forms/{form_code}", response_model=ApiResponse)
def save_workflow_form(
    site_id: Annotated[UUID, Path()],
    form_code: Literal[
        "BM-01",
        "BM-02",
        "BM-03",
        "BM-04",
        "BM-05",
        "BM-06",
        "BM-07",
        "BM-08",
        "BM-09",
        "BM-10",
        "BM-11",
    ],
    payload: WorkflowForm,
    principal: Principal,
    db: DB,
    request: Request,
) -> ApiResponse:
    workflow = _load_workflow(db, site_id, principal, lock=True)
    if workflow["legacyReviewRequired"]:
        raise HTTPException(
            status_code=409, detail="Công trình cũ cần được đối chiếu trước khi sửa biểu mẫu."
        )
    if (
        form_code == "BM-01"
        and principal.role not in {"SALE", "TECHNICIAN"}
        and not _has_responsibility(db, principal.user_id, "TECHNICAL_MANAGER")
    ):
        raise HTTPException(status_code=403, detail="Chức trách không được cập nhật BM-01.")
    if form_code == "BM-11":
        _require_responsibility(db, principal.user_id, "MAINTENANCE")
    elif form_code in {
        "BM-02",
        "BM-03",
        "BM-04",
        "BM-05",
        "BM-06",
        "BM-07",
        "BM-08",
        "BM-09",
    }:
        sale_handover = (
            form_code == "BM-09"
            and principal.role == "SALE"
            and workflow["currentStep"] == 14
            and workflow["saleId"] == principal.user_id
        )
        if not sale_handover and workflow["technicianId"] != principal.user_id:
            _require_responsibility(db, principal.user_id, "TECHNICAL_MANAGER")
    elif form_code == "BM-10" and principal.role not in {"SALE", "TECHNICIAN"}:
        _require_responsibility(db, principal.user_id, "TECHNICAL_MANAGER")
    status = "SUBMITTED" if payload.submit else "DRAFT"
    house_type = payload.payload.get("houseType")
    elevator_type = payload.payload.get("elevatorType")
    floor_count = payload.payload.get("floorCount")
    if house_type is not None and house_type not in {"NEW", "RENOVATION"}:
        raise HTTPException(status_code=422, detail="houseType trong BM-01 không hợp lệ.")
    if elevator_type is not None and elevator_type not in {"GLASS", "MASONRY"}:
        raise HTTPException(status_code=422, detail="elevatorType trong BM-01 không hợp lệ.")
    if floor_count is not None and (
        isinstance(floor_count, bool)
        or not isinstance(floor_count, int)
        or not 1 <= floor_count <= 100
    ):
        raise HTTPException(status_code=422, detail="floorCount trong BM-01 phải từ 1 đến 100.")
    if form_code == "BM-01" and payload.submit:
        _validate_bm01_optional_fields(payload.payload)
    if (
        form_code
        in {
            "BM-02",
            "BM-03",
            "BM-04",
            "BM-05",
            "BM-06",
            "BM-07",
            "BM-08",
            "BM-09",
        }
        and payload.submit
    ):
        evidence_refs = payload.payload.get("evidenceRefs")
        if (
            not isinstance(evidence_refs, list)
            or not evidence_refs
            or any(not isinstance(ref, str) or not ref.strip() for ref in evidence_refs)
            or len({ref.strip() for ref in evidence_refs if isinstance(ref, str)})
            != len(evidence_refs)
        ):
            raise HTTPException(
                status_code=422, detail=f"{form_code} cần ảnh hoặc PDF bằng chứng riêng."
            )
        evidence_count = query_one(
            db,
            """SELECT count(*) AS total FROM metalift.site_workflow_evidence
               WHERE site_id=:site AND evidence_type IN ('PHOTO','DOCUMENT')
                 AND media_ref=ANY(CAST(:refs AS TEXT[]))""",
            {"site": site_id, "refs": evidence_refs},
        )
        if evidence_count is None or int(evidence_count["total"]) != len(evidence_refs):
            raise HTTPException(
                status_code=422,
                detail=f"Bằng chứng {form_code} phải nằm trong kho của công trình này.",
            )
    latest = query_one(
        db,
        """SELECT max(version) AS version FROM metalift.site_workflow_forms
           WHERE site_id=:site AND form_code=:code AND sequence_number=:sequence""",
        {"site": site_id, "code": form_code, "sequence": payload.sequenceNumber},
    )
    latest_version = int(latest["version"] or 0) if latest else 0
    sale_handover = (
        form_code == "BM-09"
        and principal.role == "SALE"
        and workflow["currentStep"] == 14
        and workflow["saleId"] == principal.user_id
    )
    if sale_handover:
        prior = query_one(
            db,
            """SELECT payload FROM metalift.site_workflow_forms
               WHERE site_id=:site AND form_code='BM-09' AND sequence_number=:sequence
               ORDER BY version DESC LIMIT 1""",
            {"site": site_id, "sequence": payload.sequenceNumber},
        )
        if prior is None:
            raise HTTPException(
                status_code=409,
                detail="KD chỉ được ghi phần bàn giao sau khi BM-09 kỹ thuật đã có dữ liệu.",
            )
        previous_payload_raw = prior["payload"]
        previous_payload = previous_payload_raw if isinstance(previous_payload_raw, dict) else {}
        previous_checks_raw = previous_payload.get("checks")
        previous_checks = previous_checks_raw if isinstance(previous_checks_raw, dict) else {}
        next_checks_raw = payload.payload.get("checks")
        next_checks = next_checks_raw if isinstance(next_checks_raw, dict) else {}
        changed_top_level = {
            key
            for key in set(previous_payload) | set(payload.payload)
            if key != "checks" and previous_payload.get(key) != payload.payload.get(key)
        }
        changed_checklist = {
            key
            for key in set(previous_checks or {}) | set(next_checks or {})
            if (previous_checks or {}).get(key) != (next_checks or {}).get(key)
        }
        if not changed_top_level <= {
            "customerHandoverComplete",
            "handoverNotes",
            "handoverEvidenceRefs",
        } or not changed_checklist <= {"customerHandoverComplete"}:
            raise HTTPException(
                status_code=403,
                detail="KD chỉ được cập nhật xác nhận bàn giao, ghi chú và bằng chứng bàn giao.",
            )
        handover_notes = payload.payload.get("handoverNotes")
        if payload.submit and (
            payload.payload.get("customerHandoverComplete") is not True
            or not isinstance(handover_notes, str)
            or not handover_notes.strip()
            or not isinstance(payload.payload.get("handoverEvidenceRefs"), list)
        ):
            raise HTTPException(
                status_code=422,
                detail="KD cần xác nhận đã bàn giao và ghi chú nội dung bàn giao.",
            )
        handover_refs_raw = payload.payload.get("handoverEvidenceRefs")
        if not isinstance(handover_refs_raw, list) or not handover_refs_raw:
            raise HTTPException(status_code=422, detail="Cần đính kèm bằng chứng bàn giao.")
        handover_refs = [ref for ref in handover_refs_raw if isinstance(ref, str)]
        if len(handover_refs) != len(handover_refs_raw) or any(
            not ref.strip() for ref in handover_refs
        ):
            raise HTTPException(
                status_code=422,
                detail="Bằng chứng bàn giao có tham chiếu không hợp lệ.",
            )
        valid_handover_refs = query_one(
            db,
            """SELECT count(*) AS total FROM metalift.site_workflow_evidence
               WHERE site_id=:site AND evidence_type IN ('PHOTO','DOCUMENT')
                 AND media_ref=ANY(CAST(:refs AS TEXT[]))""",
            {"site": site_id, "refs": handover_refs},
        )
        if valid_handover_refs is None or int(valid_handover_refs["total"]) != len(handover_refs):
            raise HTTPException(
                status_code=422,
                detail="Bằng chứng bàn giao cần nằm trong kho chứng cứ của công trình.",
            )
    if form_code == "BM-05" and payload.submit:
        if workflow["currentStep"] != 6 or _has_sent_task(db, site_id, "PRODUCTION_ORDER", 6):
            raise HTTPException(409, "Không thể thay đổi BM-05 sau khi gửi đơn sản xuất.")
        execute_query(
            db,
            """UPDATE metalift.site_workflows SET production_approved_at=NULL,
            production_approved_by=NULL WHERE site_id=:site""",
            {"site": site_id},
        )
    if payload.version < latest_version:
        raise HTTPException(status_code=409, detail="Không thể ghi đè phiên bản biểu mẫu cũ.")
    old = query_one(
        db,
        """SELECT id,version,status FROM metalift.site_workflow_forms
           WHERE site_id=:site AND form_code=:code AND sequence_number=:sequence
             AND version=:version FOR UPDATE""",
        {
            "site": site_id,
            "code": form_code,
            "sequence": payload.sequenceNumber,
            "version": payload.version,
        },
    )
    if old is not None and old["status"] != "DRAFT":
        raise HTTPException(
            status_code=409, detail="Biểu mẫu đã gửi phải được sửa trong phiên bản mới."
        )
    if old is None and payload.version != latest_version + 1:
        raise HTTPException(
            status_code=409,
            detail=f"Phiên bản tiếp theo phải là {latest_version + 1}.",
        )
    if old is None:
        result = query_one(
            db,
            """INSERT INTO metalift.site_workflow_forms
               (site_id,form_code,sequence_number,version,status,payload,submitted_by,submitted_at)
               VALUES (:site,:code,:sequence,:version,:status,CAST(:payload AS jsonb),
                       CASE WHEN :submitted THEN :actor END,
                       CASE WHEN :submitted THEN clock_timestamp() END)
               RETURNING id AS "formId",form_code AS "formCode",sequence_number AS "sequenceNumber",
                         version,status,payload,submitted_at AS "submittedAt" """,
            {
                "site": site_id,
                "code": form_code,
                "sequence": payload.sequenceNumber,
                "version": payload.version,
                "status": status,
                "payload": json.dumps(payload.payload, ensure_ascii=False),
                "submitted": payload.submit,
                "actor": principal.user_id,
            },
        )
    else:
        result = query_one(
            db,
            """UPDATE metalift.site_workflow_forms SET status=:status,
               payload=CAST(:payload AS jsonb),submitted_by=CASE WHEN :submitted
                   THEN :actor ELSE NULL END,
               submitted_at=CASE WHEN :submitted THEN clock_timestamp() ELSE NULL END,
               decided_by=NULL,decided_at=NULL,decision_reason=NULL,updated_at=clock_timestamp()
               WHERE id=:id RETURNING id AS "formId",form_code AS "formCode",
                 sequence_number AS "sequenceNumber",version,status,payload,
                 submitted_at AS "submittedAt" """,
            {
                "id": old["id"],
                "status": status,
                "payload": json.dumps(payload.payload, ensure_ascii=False),
                "submitted": payload.submit,
                "actor": principal.user_id,
            },
        )
    if result is None:
        raise HTTPException(status_code=500, detail="Không lưu được biểu mẫu.")
    if form_code == "BM-01":
        execute_query(
            db,
            """UPDATE metalift.site_workflows SET
               house_type=COALESCE(:house,house_type),
               elevator_type=COALESCE(:elevator,elevator_type),
               floor_count=COALESCE(:floors,floor_count),updated_at=clock_timestamp()
               WHERE site_id=:site""",
            {
                "site": site_id,
                "house": house_type,
                "elevator": elevator_type,
                "floors": floor_count,
            },
        )
    _record_event(
        db,
        site_id,
        principal,
        "FORM_SUBMITTED",
        step=workflow["currentStep"],
        entity_id=result["formId"],
        details={"formCode": form_code, "status": status, "sequenceNumber": payload.sequenceNumber},
    )
    if (
        form_code == "BM-09"
        and payload.submit
        and payload.payload.get("inspectionPassed") is True
        and payload.payload.get("customerHandoverComplete") is True
        and workflow["contractId"] is not None
    ):
        ensure_payment_request(
            db,
            workflow["contractId"],
            "HANDOVER",
            site_id=site_id,
            actor_id=principal.user_id,
        )
    db.commit()
    return success_response(data=result, settings=request.app.state.settings)


# TP Kỹ thuật duyệt biểu mẫu hoặc yêu cầu sửa có lý do.
@router.post("/sites/{site_id}/workflow/forms/{form_code}/decision", response_model=ApiResponse)
def decide_workflow_form(
    site_id: Annotated[UUID, Path()],
    form_code: Literal[
        "BM-01",
        "BM-02",
        "BM-03",
        "BM-04",
        "BM-05",
        "BM-06",
        "BM-07",
        "BM-08",
        "BM-09",
        "BM-10",
        "BM-11",
    ],
    payload: FormDecision,
    principal: Principal,
    db: DB,
    request: Request,
    sequence_number: int = 1,
) -> ApiResponse:
    workflow = _load_workflow(db, site_id, principal, lock=True)
    _require_responsibility(db, principal.user_id, "TECHNICAL_MANAGER")
    if payload.decision == "REQUEST_CHANGES" and not (payload.reason or "").strip():
        raise HTTPException(status_code=422, detail="Cần nêu lý do yêu cầu sửa.")
    status = "APPROVED" if payload.decision == "APPROVE" else "CHANGES_REQUESTED"
    result = query_one(
        db,
        """UPDATE metalift.site_workflow_forms SET status=:status,decided_by=:actor,
           decided_at=clock_timestamp(),decision_reason=:reason,updated_at=clock_timestamp()
           WHERE site_id=:site AND form_code=:code AND sequence_number=:sequence
             AND status='SUBMITTED' AND version=(SELECT max(version)
                 FROM metalift.site_workflow_forms
                 WHERE site_id=:site AND form_code=:code AND sequence_number=:sequence)
           RETURNING id""",
        {
            "site": site_id,
            "code": form_code,
            "sequence": sequence_number,
            "status": status,
            "actor": principal.user_id,
            "reason": (payload.reason or "").strip() or None,
        },
    )
    if result is None:
        raise HTTPException(status_code=409, detail="Không có phiên bản đã gửi để quyết định.")
    _record_event(
        db,
        site_id,
        principal,
        "FORM_DECIDED",
        entity_id=result["id"],
        details={"formCode": form_code, "decision": payload.decision, "reason": payload.reason},
    )
    if form_code == "BM-05" and payload.decision == "APPROVE":
        execute_query(
            db,
            """UPDATE metalift.site_workflows SET production_approved_at=clock_timestamp(),
               production_approved_by=:actor,updated_at=clock_timestamp() WHERE site_id=:site""",
            {"site": site_id, "actor": principal.user_id},
        )
        if workflow["contractId"] is not None:
            ensure_payment_request(
                db,
                workflow["contractId"],
                "PRODUCTION",
                site_id=site_id,
                actor_id=principal.user_id,
            )
    if form_code == "BM-09" and payload.decision == "APPROVE" and workflow["contractId"]:
        form = _form(db, site_id, "BM-09")
        form_payload = form["payload"] if form else {}
        if (
            form_payload.get("inspectionPassed") is True
            and form_payload.get("customerHandoverComplete") is True
        ):
            ensure_payment_request(
                db,
                workflow["contractId"],
                "HANDOVER",
                site_id=site_id,
                actor_id=principal.user_id,
            )
    db.commit()
    return success_response(
        data={"formId": result["id"], "status": status}, settings=request.app.state.settings
    )


# Liệt kê các mẫu BM-11 để Phòng Bảo trì quản lý và TP Kỹ thuật phê duyệt.
@router.get("/workflow/maintenance-templates", response_model=ApiResponse)
def list_maintenance_templates(
    principal: Principal,
    db: DB,
    elevator_type: Literal["GLASS", "MASONRY"] | None = None,
) -> ApiResponse:
    if not any(
        _has_responsibility(db, principal.user_id, responsibility)
        for responsibility in ("MAINTENANCE", "TECHNICAL_MANAGER")
    ):
        raise HTTPException(status_code=403, detail="Cần chức trách Bảo trì hoặc TP Kỹ thuật.")
    rows = query_many(
        db,
        """SELECT id,elevator_type AS "elevatorType",version,items,status,
                  created_at AS "createdAt",approved_at AS "approvedAt"
           FROM metalift.service_maintenance_templates
           WHERE CAST(:type AS TEXT) IS NULL OR elevator_type=:type
           ORDER BY elevator_type,version DESC""",
        {"type": elevator_type},
    )
    return success_response(data=rows)


# Tạo phiên bản BM-11 ở trạng thái nháp, tối đa mười hạng mục.
@router.post("/workflow/maintenance-templates", response_model=ApiResponse, status_code=201)
def create_maintenance_template(
    payload: MaintenanceTemplate,
    principal: Principal,
    db: DB,
    request: Request,
) -> ApiResponse:
    _require_responsibility(db, principal.user_id, "MAINTENANCE")
    execute_query(
        db,
        "SELECT pg_advisory_xact_lock(hashtext(:lock_key))",
        {"lock_key": f"qt-kt-bm11:{payload.elevatorType}"},
    )
    previous = query_one(
        db,
        """SELECT COALESCE(max(version),0) AS version
           FROM metalift.service_maintenance_templates WHERE elevator_type=:type""",
        {"type": payload.elevatorType},
    )
    version = int(previous["version"] or 0) + 1 if previous else 1
    template = query_one(
        db,
        """INSERT INTO metalift.service_maintenance_templates
           (elevator_type,version,items,created_by)
           VALUES (:type,:version,CAST(:items AS jsonb),:actor)
           RETURNING id,elevator_type AS "elevatorType",version,items,status""",
        {
            "type": payload.elevatorType,
            "version": version,
            "items": json.dumps(payload.items, ensure_ascii=False),
            "actor": principal.user_id,
        },
    )
    db.commit()
    return success_response(data=template, settings=request.app.state.settings)


# TP Kỹ thuật duyệt một mẫu BM-11 bất biến hoặc loại khỏi sử dụng.
@router.post("/workflow/maintenance-templates/{template_id}/decision", response_model=ApiResponse)
def decide_maintenance_template(
    template_id: Annotated[UUID, Path()],
    payload: MaintenanceTemplateDecision,
    principal: Principal,
    db: DB,
    request: Request,
) -> ApiResponse:
    _require_responsibility(db, principal.user_id, "TECHNICAL_MANAGER")
    template = query_one(
        db,
        """UPDATE metalift.service_maintenance_templates
           SET status=:status,approved_by=CASE WHEN :approved THEN :actor ELSE NULL END,
             approved_at=CASE WHEN :approved THEN clock_timestamp() ELSE NULL END
           WHERE id=:id AND status='DRAFT'
           RETURNING id,elevator_type AS "elevatorType",version,items,status""",
        {
            "id": template_id,
            "status": "ACTIVE" if payload.decision == "APPROVE" else "RETIRED",
            "approved": payload.decision == "APPROVE",
            "actor": principal.user_id,
        },
    )
    if template is None:
        raise HTTPException(status_code=409, detail="Mẫu BM-11 không còn ở trạng thái nháp.")
    db.commit()
    return success_response(data=template, settings=request.app.state.settings)


# Trả mẫu BM-11 đang hiệu lực theo loại thang của công trình.
@router.get("/sites/{site_id}/workflow/maintenance-template", response_model=ApiResponse)
def get_maintenance_template(
    site_id: Annotated[UUID, Path()],
    principal: Principal,
    db: DB,
) -> ApiResponse:
    workflow = _load_workflow(db, site_id, principal)
    if workflow["elevatorType"] is None:
        raise HTTPException(status_code=409, detail="BM-01 chưa xác định được loại thang.")
    template = query_one(
        db,
        """SELECT id,elevator_type AS "elevatorType",version,items,approved_at AS "approvedAt"
           FROM metalift.service_maintenance_templates
           WHERE elevator_type=:type AND status='ACTIVE'
           ORDER BY version DESC LIMIT 1""",
        {"type": workflow["elevatorType"]},
    )
    if template is None:
        raise HTTPException(status_code=409, detail="Chưa có mẫu BM-11 được TP Kỹ thuật duyệt.")
    return success_response(data=template)


# Lưu và duyệt lịch tầng khảo sát riêng cho công trình ngoài bảng chuẩn.
@router.put("/sites/{site_id}/workflow/measurement-plan", response_model=ApiResponse)
def set_measurement_plan(
    site_id: Annotated[UUID, Path()],
    payload: MeasurementPlan,
    principal: Principal,
    db: DB,
    request: Request,
) -> ApiResponse:
    workflow = _load_workflow(db, site_id, principal, lock=True)
    _require_responsibility(db, principal.user_id, "TECHNICAL_MANAGER")
    floor_count = workflow["floorCount"]
    if floor_count in {3, 4, 5, 6, 7}:
        raise HTTPException(status_code=409, detail="Nhà từ 3-7 tầng dùng lịch khảo sát chuẩn.")
    if floor_count is None or any(floor > floor_count for floor in payload.floors):
        raise HTTPException(
            status_code=422, detail="Tầng khảo sát phải nằm trong số tầng công trình."
        )
    execute_query(
        db,
        """UPDATE metalift.site_workflows SET planned_measurement_floors=:floors,
           measurement_plan_approved_by=:actor,measurement_plan_approved_at=clock_timestamp(),
           updated_at=clock_timestamp() WHERE site_id=:site""",
        {"site": site_id, "floors": payload.floors, "actor": principal.user_id},
    )
    _record_event(
        db,
        site_id,
        principal,
        "FORM_DECIDED",
        step=4,
        details={"plannedMeasurementFloors": payload.floors, "reason": payload.reason},
    )
    db.commit()
    return success_response(
        data={"siteId": site_id, "floors": payload.floors, "approved": True},
        settings=request.app.state.settings,
    )


# Phòng Bảo trì xác nhận đã tiếp nhận trước khi Kỹ thuật kết thúc bước 15.
@router.post("/sites/{site_id}/workflow/maintenance-acceptance", response_model=ApiResponse)
def accept_site_for_maintenance(
    site_id: Annotated[UUID, Path()],
    payload: MaintenanceAcceptance,
    principal: Principal,
    db: DB,
    request: Request,
) -> ApiResponse:
    _load_workflow(db, site_id, principal, lock=True)
    _require_responsibility(db, principal.user_id, "MAINTENANCE")
    result = query_one(
        db,
        """UPDATE metalift.site_workflows SET maintenance_accepted_at=:accepted,
           maintenance_accepted_by=:actor,updated_at=clock_timestamp()
           WHERE site_id=:site AND current_step=15 AND legacy_review_required=FALSE
           RETURNING site_id""",
        {
            "site": site_id,
            "accepted": payload.acceptedAt.astimezone(UTC),
            "actor": principal.user_id,
        },
    )
    if result is None:
        raise HTTPException(status_code=409, detail="Công trình chưa ở bước chuyển bảo trì.")
    _record_event(
        db,
        site_id,
        principal,
        "FORM_DECIDED",
        step=15,
        details={"maintenanceAccepted": True, "notes": payload.notes},
    )
    db.commit()
    return success_response(data={"accepted": True}, settings=request.app.state.settings)


# Phân công kỹ thuật viên riêng cho công trình và lưu đầy đủ lịch sử bàn giao.
@router.post("/sites/{site_id}/workflow/assignments", response_model=ApiResponse)
def assign_site_technician(
    site_id: Annotated[UUID, Path()],
    payload: SiteAssignment,
    principal: Principal,
    db: DB,
    request: Request,
) -> ApiResponse:
    workflow = _load_workflow(db, site_id, principal, lock=True)
    _require_responsibility(db, principal.user_id, "TECHNICAL_MANAGER")
    contract = query_one(
        db,
        """SELECT c.id FROM metalift.contracts c
           LEFT JOIN metalift.contract_signing_records sr ON sr.contract_id=c.id
           WHERE c.project_id=:project AND c.status='SIGNED'
           ORDER BY sr.signed_at DESC NULLS LAST,c.id DESC LIMIT 1""",
        {"project": workflow["projectId"]},
    )
    if contract is None:
        raise HTTPException(status_code=409, detail="Chỉ phân công sau khi hợp đồng đã ký.")
    if _confirmed_payment_total(db, contract["id"], {"DEPOSIT"}) < 30_000_000:
        raise HTTPException(status_code=409, detail="Kế toán cần xác nhận đủ cọc 30 triệu.")
    technician = query_one(
        db,
        """SELECT id FROM metalift.user_accounts
           WHERE id=:id AND role='TECHNICIAN' AND is_active FOR SHARE""",
        {"id": payload.technicianId},
    )
    if technician is None:
        raise HTTPException(status_code=404, detail="Không tìm thấy Kỹ thuật viên đang hoạt động.")
    current_id = workflow["technicianId"]
    if current_id == payload.technicianId:
        raise HTTPException(status_code=409, detail="Kỹ thuật viên này đã được phân công.")
    if current_id is not None:
        if not (payload.reason or "").strip() or not (payload.handoverNotes or "").strip():
            raise HTTPException(
                status_code=422, detail="Thay người cần lý do và nội dung bàn giao."
            )
        execute_query(
            db,
            """UPDATE metalift.site_workflow_assignments
               SET ended_at=clock_timestamp(),ended_by=:actor,reason=:reason,handover_notes=:notes
               WHERE site_id=:site AND ended_at IS NULL""",
            {
                "site": site_id,
                "actor": principal.user_id,
                "reason": (payload.reason or "").strip(),
                "notes": (payload.handoverNotes or "").strip(),
            },
        )
    assignment = query_one(
        db,
        """INSERT INTO metalift.site_workflow_assignments(site_id,technician_id,assigned_by,reason)
           VALUES (:site,:technician,:actor,:reason) RETURNING id""",
        {
            "site": site_id,
            "technician": payload.technicianId,
            "actor": principal.user_id,
            "reason": (payload.reason or "").strip() or None,
        },
    )
    execute_query(
        db,
        """UPDATE metalift.site_workflows SET technician_id=:technician,
           updated_at=clock_timestamp() WHERE site_id=:site""",
        {"site": site_id, "technician": payload.technicianId},
    )
    _record_event(
        db,
        site_id,
        principal,
        "TECHNICIAN_REPLACED" if current_id else "TECHNICIAN_ASSIGNED",
        entity_id=assignment["id"] if assignment else None,
        details={
            "technicianId": str(payload.technicianId),
            "reason": payload.reason,
            "handoverNotes": payload.handoverNotes,
        },
    )
    db.commit()
    return success_response(
        data={
            "siteId": site_id,
            "technicianId": payload.technicianId,
            "replacedTechnicianId": current_id,
        },
        settings=request.app.state.settings,
    )


# Đối chiếu hồ sơ cũ và yêu cầu duyệt BM-01 trước khi mở bước kế tiếp.
@router.post("/sites/{site_id}/workflow/reconcile", response_model=ApiResponse)
def reconcile_legacy_site(
    site_id: Annotated[UUID, Path()],
    payload: LegacyReconciliation,
    principal: Principal,
    db: DB,
    request: Request,
) -> ApiResponse:
    workflow = _load_workflow(db, site_id, principal, lock=True)
    _require_responsibility(db, principal.user_id, "TECHNICAL_MANAGER")
    if not workflow["legacyReviewRequired"]:
        raise HTTPException(status_code=409, detail="Hồ sơ này không chờ đối chiếu.")
    technician = query_one(
        db,
        "SELECT id FROM metalift.user_accounts WHERE id=:id AND role='TECHNICIAN' AND is_active",
        {"id": payload.technicianId},
    )
    if technician is None:
        raise HTTPException(status_code=404, detail="Không tìm thấy Kỹ thuật viên.")
    execute_query(
        db,
        """UPDATE metalift.site_workflows SET house_type=:house,elevator_type=:elevator,
           floor_count=:floors,technician_id=:technician,legacy_review_required=FALSE,
           review_completed_at=clock_timestamp(),updated_at=clock_timestamp()
           WHERE site_id=:site""",
        {
            "site": site_id,
            "house": payload.houseType,
            "elevator": payload.elevatorType,
            "floors": payload.floorCount,
            "technician": payload.technicianId,
        },
    )
    execute_query(
        db,
        """UPDATE metalift.site_workflow_steps SET status='COMPLETED',
           completed_at=clock_timestamp(),completed_by=:actor,
           reason='Đã được TP Kỹ thuật đối chiếu từ hồ sơ quy trình cũ',
           updated_at=clock_timestamp()
           WHERE site_id=:site AND step_number=ANY(CAST(:steps AS smallint[]))""",
        {"site": site_id, "actor": principal.user_id, "steps": payload.completedSteps},
    )
    execute_query(
        db,
        """UPDATE metalift.site_workflows SET current_step=:step WHERE site_id=:site""",
        {"site": site_id, "step": payload.currentStep},
    )
    execute_query(
        db,
        "UPDATE metalift.sites SET floor_count=:floors WHERE id=:site",
        {"site": site_id, "floors": payload.floorCount},
    )
    execute_query(
        db,
        """INSERT INTO metalift.site_workflow_assignments(site_id,technician_id,assigned_by,reason)
           VALUES (:site,:technician,:actor,'Đối chiếu quy trình QT-KT-01')""",
        {"site": site_id, "technician": payload.technicianId, "actor": principal.user_id},
    )
    _record_event(
        db,
        site_id,
        principal,
        "LEGACY_RECONCILED",
        details={
            "confirmation": payload.confirmation,
            "currentStep": payload.currentStep,
            "completedSteps": payload.completedSteps,
        },
    )
    db.commit()
    return success_response(
        data={"siteId": site_id, "reconciled": True, "technicianId": payload.technicianId},
        settings=request.app.state.settings,
    )


# Kiểm tra điều kiện của từng bước rồi chuyển site workflow đúng một bước.
@router.post("/sites/{site_id}/workflow/steps/{step_number}/complete", response_model=ApiResponse)
def complete_site_workflow_step(
    site_id: Annotated[UUID, Path()],
    step_number: Annotated[int, Path(ge=1, le=16)],
    payload: StepCompletion,
    principal: Principal,
    db: DB,
    request: Request,
) -> ApiResponse:
    workflow = _load_workflow(db, site_id, principal, lock=True)
    if workflow["legacyReviewRequired"]:
        raise HTTPException(
            status_code=409, detail="Đối chiếu công trình cũ trước khi chuyển bước."
        )
    if workflow["currentStep"] != step_number:
        raise HTTPException(status_code=409, detail="Bước này không phải bước đang thực hiện.")
    warnings: list[str] = []
    verified_address = ""
    technical_manager = _has_responsibility(db, principal.user_id, "TECHNICAL_MANAGER")
    global_admin = principal.role == "ADMIN" and principal.admin_scope == "GLOBAL"
    if step_number == 1:
        if (
            not global_admin
            and not technical_manager
            and not (principal.role == "SALE" and workflow["saleId"] == principal.user_id)
        ):
            raise HTTPException(status_code=403, detail="Bước tiếp nhận do KD phụ trách.")
        if workflow["technicianId"] is None:
            raise HTTPException(status_code=409, detail="TP Kỹ thuật cần phân công Kỹ thuật viên.")
        if workflow["contractId"] is None:
            raise HTTPException(status_code=409, detail="Cần có hợp đồng đã ký.")
        if _confirmed_payment_total(db, workflow["contractId"], {"DEPOSIT"}) < 30_000_000:
            raise HTTPException(status_code=409, detail="Cần xác nhận đủ cọc 30 triệu.")
        if workflow["houseType"] == "RENOVATION":
            intake = _form(db, site_id, "BM-01")
            if intake is None or not _checklist_passed(
                intake["payload"], {"saleVisitedBeforePlan", "technicianVisitedBeforePlan"}
            ):
                raise HTTPException(
                    status_code=409,
                    detail=(
                        "Nhà cải tạo cần xác nhận KD và Kỹ thuật đã khảo sát "
                        "trước khi thống nhất phương án."
                    ),
                )
    elif step_number == 14:
        if (
            not global_admin
            and not technical_manager
            and not (principal.role == "SALE" and workflow["saleId"] == principal.user_id)
        ):
            raise HTTPException(
                status_code=403, detail="Bàn giao do KD phụ trách cùng TP Kỹ thuật."
            )
    elif step_number == 15:
        _require_responsibility(db, principal.user_id, "MATERIALS")
    elif step_number == 16:
        raise HTTPException(
            status_code=409,
            detail="Hoàn tất BM-11 qua lịch bảo trì đã được giao để lưu phiếu và tạo lịch kế tiếp.",
        )
    elif step_number in {2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13} and (
        workflow["technicianId"] != principal.user_id and not technical_manager and not global_admin
    ):
        raise HTTPException(
            status_code=403,
            detail="Chỉ Kỹ thuật viên phụ trách hoặc TP Kỹ thuật được chuyển bước.",
        )
    if step_number == 2:
        form = _form(db, site_id, "BM-01")
        drawing_refs = form["payload"].get("technicalDrawingRefs") if form is not None else None
        has_two_drawings = (
            isinstance(drawing_refs, list)
            and len(drawing_refs) == 2
            and all(isinstance(ref, str) and ref.strip() for ref in drawing_refs)
            and len({ref.strip() for ref in drawing_refs if isinstance(ref, str)}) == 2
        )
        drawing_count = (
            query_one(
                db,
                """SELECT count(*) AS total FROM metalift.site_workflow_evidence
                   WHERE site_id=:site AND evidence_type='DRAWING'
                     AND media_ref=ANY(CAST(:refs AS TEXT[]))""",
                {"site": site_id, "refs": drawing_refs},
            )
            if has_two_drawings
            else None
        )
        renovation_refs = (
            form["payload"].get("renovationSurveyEvidenceRefs") if form is not None else None
        )
        renovation_refs_list = (
            [ref for ref in renovation_refs if isinstance(ref, str)]
            if isinstance(renovation_refs, list)
            else []
        )
        renovation_ref_count = (
            query_one(
                db,
                """SELECT count(*) AS total FROM metalift.site_workflow_evidence
                   WHERE site_id=:site AND evidence_type IN ('PHOTO','DOCUMENT')
                     AND media_ref=ANY(CAST(:refs AS TEXT[]))""",
                {"site": site_id, "refs": renovation_refs},
            )
            if isinstance(renovation_refs, list)
            and renovation_refs
            and all(isinstance(ref, str) and ref.strip() for ref in renovation_refs)
            else None
        )
        has_renovation_survey = False
        if workflow["houseType"] == "RENOVATION" and form is not None:
            measured_at = form["payload"].get("renovationSurveyMeasuredAt")
            notes = form["payload"].get("renovationSurveyNotes")
            try:
                measured_time = datetime.fromisoformat(str(measured_at))
                has_renovation_survey = (
                    measured_time.tzinfo is not None
                    and measured_time.utcoffset() is not None
                    and isinstance(notes, str)
                    and bool(notes.strip())
                    and renovation_ref_count is not None
                    and int(renovation_ref_count["total"]) == len(renovation_refs_list)
                )
            except (ValueError, TypeError):
                has_renovation_survey = False
        has_drawings = (
            has_two_drawings and drawing_count is not None and int(drawing_count["total"]) == 2
        )
        if (
            form is None
            or (not has_drawings and not has_renovation_survey)
            or not form["payload"].get("pitGuidanceSentAt")
            or not form["payload"].get("customerAcknowledgedAt")
        ):
            raise HTTPException(
                status_code=409,
                detail=(
                    "BM-01 cần bản vẽ kỹ thuật; nhà cải tạo không có bản vẽ cần số đo "
                    "hiện trạng và ảnh/PDF khảo sát. Cả hai trường hợp cần gửi hướng dẫn PIT "
                    "và có xác nhận đã hiểu."
                ),
            )
        if not _has_customer_notice(db, site_id, 2):
            raise HTTPException(status_code=409, detail="Cần lưu tin Zalo gửi hướng dẫn cho khách.")
    if step_number == 3:
        form = _form(db, site_id, "BM-02", payload.sequenceNumber)
        if form is None:
            raise HTTPException(status_code=409, detail="Cần gửi BM-02 L1.")
        concrete_at = form["payload"].get("concreteCompletedAt")
        if not concrete_at:
            raise HTTPException(status_code=409, detail="BM-02 cần ngày giờ đổ bê tông xong.")
        try:
            concrete_time = datetime.fromisoformat(str(concrete_at))
            if concrete_time.tzinfo is None or concrete_time.utcoffset() is None:
                raise ValueError
            elapsed = datetime.now(UTC) - concrete_time.astimezone(UTC)
        except (ValueError, TypeError):
            raise HTTPException(
                status_code=422, detail="concreteCompletedAt không hợp lệ."
            ) from None
        if elapsed.total_seconds() < 72 * 3600:
            raise HTTPException(status_code=409, detail="L1 chỉ được hoàn tất sau đủ 72 giờ.")
        measurements = form["payload"].get("measurements")
        pit_dimensions = (
            "pitLengthMm",
            "pitWidthMm",
            "pitDepthMm",
            "diagonal1Mm",
            "diagonal2Mm",
        )
        pit_needs_squaring = form["payload"].get("pitIrregular", True)
        if not isinstance(pit_needs_squaring, bool):
            raise HTTPException(422, "Cần xác định hố có méo hay không.")
        squared_pit_complete = not pit_needs_squaring or (
            _checklist_passed(form["payload"], {"pitSquaredIfNeeded"})
            and all(
                _positive_integer(form["payload"].get(key))
                for key in ("squaredPitLengthMm", "squaredPitWidthMm")
            )
        )
        if (
            not isinstance(measurements, list)
            or not measurements
            or not _measurement_row_valid(measurements[0])
            or not all(_positive_integer(form["payload"].get(key)) for key in pit_dimensions)
            or not squared_pit_complete
            or not _checklist_passed(
                form["payload"],
                {
                    "concreteAtLeast72Hours",
                    "pitDimensionsMeasured",
                    "diagonalsMeasured",
                    "matchesDrawing",
                    "shaftMeasured",
                    "customerWarned",
                    "evidenceShared",
                },
            )
        ):
            raise HTTPException(
                status_code=409,
                detail="BM-02 cần đủ số đo pit, hai đường chéo, A/B/C/D/H và checklist L1.",
            )
        verified_address = form["payload"].get("verifiedAddress")
        if (
            form["payload"].get("siteAddressConfirmed") is not True
            or not isinstance(verified_address, str)
            or not verified_address.strip()
        ):
            raise HTTPException(
                status_code=409,
                detail="L1 là lượt đầu đến công trình; cần xác nhận địa chỉ thực tế trong BM-02.",
            )
        if not _has_customer_notice(db, site_id, 3, payload.sequenceNumber):
            raise HTTPException(
                status_code=409, detail="Cần lưu khuyến cáo L1 đã gửi khách qua Zalo."
            )
        verified_address = str(form["payload"]["verifiedAddress"]).strip()
    if step_number == 4:
        if workflow["floorCount"] is None:
            raise HTTPException(
                status_code=409, detail="Cần TP Kỹ thuật duyệt số tầng và lượt khảo sát."
            )
        expected = {3: [2], 4: [2], 5: [3], 6: [3, 5], 7: [3, 5]}.get(workflow["floorCount"])
        if expected is None:
            if workflow["measurementPlanApprovedAt"] is None:
                raise HTTPException(
                    status_code=409, detail="Nhà ngoài bảng cần TP Kỹ thuật lập và duyệt lượt."
                )
            expected = list(workflow["plannedMeasurementFloors"] or [])
        if expected:
            for floor in expected:
                record = _form(db, site_id, "BM-03", floor)
                if (
                    record is None
                    or record["payload"].get("floor") != floor
                    or not _floor_measurements_valid(record["payload"], floor)
                    or not _checklist_passed(
                        record["payload"],
                        {
                            "siteOverviewPhoto",
                            "shaftMeasurements",
                            "verticalAlignment",
                            "beamsChecked",
                            "lintelsChecked",
                            "roughDoorsChecked",
                            "customerWarned",
                            "issuesRecorded",
                            "evidenceShared",
                        },
                    )
                ):
                    raise HTTPException(
                        status_code=409, detail=f"Cần hoàn tất BM-03 lượt tầng {floor}."
                    )
                if not _has_customer_notice(db, site_id, 4, floor):
                    raise HTTPException(
                        status_code=409,
                        detail=f"Cần lưu khuyến cáo Zalo cho lượt khảo sát tầng {floor}.",
                    )
    if step_number == 5:
        form = _form(db, site_id, "BM-04")
        if (
            form is None
            or workflow["floorCount"] is None
            or not _positive_integer(form["payload"].get("ohHeightMm"))
            or not form["payload"].get("threePhaseRouteAgreed")
            or not _checklist_passed(
                form["payload"],
                {
                    "ohAgreed",
                    "machineRoom3dShared",
                    "overhead3dShared",
                    "roofChecked",
                    "ventChecked",
                    "liftingHookChecked",
                    "threePhaseRouteAgreed",
                    "shaftMeasured",
                    "customerWarned",
                    "evidenceShared",
                },
            )
            or not _floor_measurements_valid(form["payload"], int(workflow["floorCount"]))
        ):
            raise HTTPException(
                status_code=409, detail="BM-04 cần chiều cao OH và thống nhất đường điện 3P."
            )
        if not _has_customer_notice(db, site_id, 5):
            raise HTTPException(status_code=409, detail="Cần lưu khuyến cáo OH gửi khách qua Zalo.")
    if step_number == 6:
        form = _form(db, site_id, "BM-05", approved=True)
        if (
            form is None
            or workflow["productionApprovedAt"] is None
            or not form["payload"].get("measurementsSummary")
            or workflow["floorCount"] is None
            or not _bm05_measurements_valid(form["payload"], int(workflow["floorCount"]))
            or not _checklist_passed(form["payload"], {"pitCleanPhoto", "shaftClear", "roofAccess"})
        ):
            raise HTTPException(status_code=409, detail="Cần TP Kỹ thuật duyệt BM-05.")
        if workflow["totalAmount"] is None:
            raise HTTPException(
                status_code=409, detail="Cần ghi giá trị hợp đồng trước khi chốt L4."
            )
        minimum = (int(workflow["totalAmount"]) * 40 + 99) // 100
        if (
            _confirmed_payment_total(db, workflow["contractId"], {"DEPOSIT", "PRODUCTION"})
            < minimum
        ):
            raise HTTPException(status_code=409, detail="Cần Kế toán xác nhận đủ tổng 40%.")
        if not _has_sent_task(db, site_id, "PAYMENT_REQUEST", 6, "PRODUCTION"):
            raise HTTPException(
                status_code=409,
                detail="Cần lưu người gửi, thời điểm và bằng chứng đề nghị thanh toán 40% cho KD.",
            )
        if not _has_sent_task(db, site_id, "PRODUCTION_ORDER", 6):
            raise HTTPException(
                status_code=409,
                detail="TP Kỹ thuật cần ghi nhận đã gửi đơn đặt sản xuất kèm bằng chứng.",
            )
    if step_number == 7:
        if workflow["elevatorType"] not in {"GLASS", "MASONRY"}:
            raise HTTPException(
                status_code=409, detail="BM-01 cần xác định loại thang trước khi đặt hàng."
            )
        _require_before_arrival(
            db, site_id, "BM-06" if workflow["elevatorType"] == "GLASS" else "BM-07"
        )
    if step_number == 8:
        if workflow["elevatorType"] == "MASONRY":
            raise HTTPException(status_code=409, detail="Thang hố gạch bỏ qua bước lắp khung.")
        if not _has_delivery(db, site_id, "FRAME"):
            raise HTTPException(status_code=409, detail="Cần ghi nhận khung đã về công trình.")
        form = _form(db, site_id, "BM-06")
        if (
            form is None
            or form["payload"].get("frameWrapped") is not True
            or not _checklist_passed(
                form["payload"],
                {
                    "frameInstalledWrapped",
                    "gapChecked",
                    "frontStoneWarned",
                    "remainingRisksWarned",
                },
            )
        ):
            raise HTTPException(
                status_code=409,
                detail=(
                    "Cần xác nhận khung đã lắp, bọc, kiểm tra khe hở và nhắc chủ nhà "
                    "về đá mặt tiền."
                ),
            )
    if step_number == 9:
        if not _has_delivery(db, site_id, "ELEVATOR"):
            raise HTTPException(status_code=409, detail="Cần ghi nhận thang đã về công trình.")
        form = _form(db, site_id, "BM-07")
        _require_before_arrival(db, site_id, "BM-07")
        if form is None:
            raise HTTPException(409, "Thiếu BM-07.")
        if form["payload"].get("mechanicalInstalledToUdPoint") is not True or not _checklist_passed(
            form["payload"], {"mechanicalInstalledToUdPoint"}
        ):
            raise HTTPException(
                status_code=409,
                detail=(
                    "BM-07 cần xác nhận cơ khí đã lắp đến vị trí có thể chạy UD và có bằng chứng."
                ),
            )
        if workflow["totalAmount"] is None:
            warnings.append("Chưa có giá trị hợp đồng nên chưa tính được đợt 50%.")
        else:
            delivery_threshold = (int(workflow["totalAmount"]) * 90 + 99) // 100
            paid = _confirmed_payment_total(
                db,
                workflow["contractId"],
                {"DEPOSIT", "PRODUCTION", "DELIVERY", "HANDOVER"},
            )
            if paid < delivery_threshold:
                raise HTTPException(
                    status_code=409,
                    detail="Bước 9 cần Kế toán xác nhận đã thu đủ lũy kế 90% khi thang về.",
                )
        if not _has_sent_task(db, site_id, "PAYMENT_REQUEST", 9, "DELIVERY"):
            raise HTTPException(
                status_code=409,
                detail="Cần ghi nhận Kế toán đã giao và KD đã gửi đề nghị chuẩn bị 50% cho khách.",
            )
    if step_number == 10:
        form = _form(db, site_id, "BM-09")
        if (
            form is None
            or form["payload"].get("manualRunPassed") is not True
            or not _checklist_passed(form["payload"], {"manualRunPassed"})
        ):
            raise HTTPException(status_code=409, detail="Cần xác nhận chạy UD trong BM-09.")
    if step_number == 11:
        form = _form(db, site_id, "BM-07")
        if (
            form is None
            or form["payload"].get("mechanicalComplete") is not True
            or not _checklist_passed(
                form["payload"], {"landingStainlessChecked", "reportPhotosComplete"}
            )
        ):
            raise HTTPException(
                status_code=409, detail="Cần xác nhận cơ khí hoàn thành trong BM-07."
            )
    if step_number == 12:
        code = "BM-08" if workflow["elevatorType"] == "GLASS" else "BM-07"
        form = _form(db, site_id, code)
        field = "glassInstallationPassed" if code == "BM-08" else "masonryFinishingPassed"
        required_checks = (
            {
                "mechanicalComplete",
                "frameAndFrontStoneReady",
                "stainlessUndamaged",
                "cornerTrimCorrect",
                "coverTrimJoined",
                "coverTrimUndamaged",
                "glassProjectionChecked",
                "floorSealDone",
                "frontAndDoorSealDone",
                "wallGapTrimDone",
                "ceilingTrimDone",
                "cabinGlassClean",
                "saleAppearanceReviewed",
            }
            if code == "BM-08"
            else {"masonryFinished", "callButtonHoleDrilled"}
        )
        if (
            form is None
            or form["payload"].get(field) is not True
            or not _checklist_passed(form["payload"], required_checks)
        ):
            raise HTTPException(status_code=409, detail=f"Cần hoàn tất checklist {code}.")
        if workflow["elevatorType"] == "MASONRY":
            finish_material = form["payload"].get("masonrySurfaceType")
            if finish_material not in {"TILE", "STONE"}:
                raise HTTPException(
                    status_code=409,
                    detail="BM-07 cần xác nhận mặt cửa hố gạch dùng ốp gạch hay ốp đá.",
                )
            if finish_material == "TILE" and not _checklist_passed(
                form["payload"], {"sillProtected"}
            ):
                raise HTTPException(
                    status_code=409,
                    detail="Ốp gạch cần xác nhận đã dán băng bảo vệ sill cửa.",
                )
            if form["payload"].get("masonryFinishingPassed") is not True:
                raise HTTPException(status_code=409, detail="Hố gạch chưa hoàn tất các mục BM-07.")
        else:
            _require_glass_preparation(db, site_id)
            if not _has_delivery(db, site_id, "GLASS"):
                raise HTTPException(
                    status_code=409, detail="Cần ghi nhận kính đã về trước khi lắp."
                )
    if step_number == 13:
        form = _form(db, site_id, "BM-09")
        if (
            form is None
            or form["payload"].get("automaticRunStable") is not True
            or not _checklist_passed(
                form["payload"],
                {"automaticRunPassed", "doorsRunNormally", "safetyDevicesConnected"},
            )
        ):
            raise HTTPException(status_code=409, detail="Cần xác nhận chạy tự động ổn định.")
    if step_number == 14:
        form = _form(db, site_id, "BM-09")
        if (
            form is None
            or form["payload"].get("inspectionPassed") is not True
            or form["payload"].get("customerHandoverComplete") is not True
            or not str(form["payload"].get("handoverNotes") or "").strip()
            or not form["payload"].get("handoverEvidenceRefs")
            or not _checklist_passed(
                form["payload"],
                {
                    "inspectionScheduled",
                    "inspectionPassed",
                    "customerHandoverComplete",
                    "paymentRequested",
                    "paymentComplete",
                },
            )
        ):
            raise HTTPException(status_code=409, detail="Cần đạt kiểm định và bàn giao theo BM-09.")
        if workflow["elevatorType"] == "GLASS" and _form(db, site_id, "BM-08") is None:
            raise HTTPException(status_code=409, detail="Thang kính cần BM-08 đã gửi.")
        if workflow["customerId"] is None:
            raise HTTPException(
                status_code=409, detail="Cần liên kết tài khoản khách trước bàn giao."
            )
        contract = query_one(
            db,
            """SELECT c.id,c.total_amount FROM metalift.contracts c
               LEFT JOIN metalift.contract_signing_records sr ON sr.contract_id=c.id
           WHERE c.project_id=:project AND c.status='SIGNED'
               ORDER BY sr.signed_at DESC NULLS LAST,c.id DESC LIMIT 1""",
            {"project": workflow["projectId"]},
        )
        if contract is None or contract["total_amount"] is None:
            raise HTTPException(status_code=409, detail="Cần ghi giá trị hợp đồng.")
        if (
            _confirmed_payment_total(
                db,
                contract["id"],
                {"DEPOSIT", "PRODUCTION", "DELIVERY", "HANDOVER"},
            )
            < contract["total_amount"]
        ):
            raise HTTPException(status_code=409, detail="Cần xác nhận đã thu đủ giá trị hợp đồng.")
        if not _has_sent_task(db, site_id, "PAYMENT_REQUEST", 14, "HANDOVER"):
            raise HTTPException(
                status_code=409,
                detail="Cần ghi nhận đề nghị thu 10% cuối đã được gửi cho khách.",
            )
    if step_number == 15 and workflow["maintenanceAcceptedAt"] is None:
        raise HTTPException(
            status_code=409, detail="Phòng Bảo trì cần xác nhận tiếp nhận công trình."
        )
    result = query_one(
        db,
        """UPDATE metalift.site_workflow_steps SET status='COMPLETED',
           completed_at=clock_timestamp(),completed_by=:actor,reason=:reason,
           updated_at=clock_timestamp() WHERE site_id=:site AND step_number=:step
             AND status NOT IN ('COMPLETED','SKIPPED') RETURNING step_number""",
        {
            "site": site_id,
            "step": step_number,
            "actor": principal.user_id,
            "reason": (payload.reason or "").strip() or None,
        },
    )
    if result is None:
        raise HTTPException(
            status_code=409, detail="Bước đã được hoàn tất hoặc chuyển bởi người khác."
        )
    if step_number == 7 and workflow["elevatorType"] == "MASONRY":
        _skip_step(db, site_id, 8, principal, "Không áp dụng với thang hố gạch.")
        next_step = 9
    else:
        next_step = step_number + 1
    execute_query(
        db,
        """UPDATE metalift.site_workflows SET current_step=:next,
           updated_at=clock_timestamp() WHERE site_id=:site""",
        {"site": site_id, "next": min(next_step, 16)},
    )
    if next_step == 9 and workflow["contractId"] is not None:
        ensure_payment_request(
            db,
            workflow["contractId"],
            "DELIVERY",
            site_id=site_id,
            actor_id=principal.user_id,
        )
    if step_number == 3:
        execute_query(
            db,
            """UPDATE metalift.site_workflows SET construction_started_at=clock_timestamp()
               WHERE site_id=:site""",
            {"site": site_id},
        )
        execute_query(
            db,
            """UPDATE metalift.projects SET stage='CONSTRUCTION_TO_OH'
               WHERE id=:project AND stage='INITIAL_SURVEY'""",
            {"project": workflow["projectId"]},
        )
    if step_number == 3:
        execute_query(
            db,
            """UPDATE metalift.site_workflows SET address_confirmed_at=clock_timestamp(),
               address_confirmed_by=:actor,verified_address=:address,updated_at=clock_timestamp()
               WHERE site_id=:site""",
            {
                "site": site_id,
                "actor": principal.user_id,
                "address": verified_address,
            },
        )
    if step_number == 6:
        execute_query(
            db,
            """UPDATE metalift.projects SET stage='INSTALLATION'
               WHERE id=:project AND stage IN ('INITIAL_SURVEY', 'CONSTRUCTION_TO_OH')""",
            {"project": workflow["projectId"]},
        )
    if step_number == 14:
        execute_query(
            db,
            """UPDATE metalift.site_workflows SET inspection_passed_at=clock_timestamp(),
               handed_over_at=clock_timestamp(),updated_at=clock_timestamp() WHERE site_id=:site""",
            {"site": site_id},
        )
    if step_number == 9:
        execute_query(
            db,
            """UPDATE metalift.projects SET stage='INSTALLATION'
               WHERE id=:project AND stage IN ('HANDOVER','INITIAL_SURVEY','CONSTRUCTION_TO_OH')""",
            {"project": workflow["projectId"]},
        )
    if step_number == 15:
        execute_query(
            db,
            """UPDATE metalift.site_workflows SET service_accepted_at=clock_timestamp(),
               updated_at=clock_timestamp() WHERE site_id=:site""",
            {"site": site_id},
        )
        execute_query(
            db,
            """UPDATE metalift.projects p SET stage='COMPLETED',
               completed_at=COALESCE(completed_at,clock_timestamp())
               WHERE p.id=:project AND NOT EXISTS (
                 SELECT 1 FROM metalift.site_workflows other
                 WHERE other.project_id=p.id AND other.service_accepted_at IS NULL
               )""",
            {"project": workflow["projectId"]},
        )
    _record_event(
        db,
        site_id,
        principal,
        "STEP_COMPLETED",
        step=step_number,
        details={"sequenceNumber": payload.sequenceNumber, "fields": payload.fields},
    )
    db.commit()
    return success_response(
        data={
            "siteId": site_id,
            "completedStep": step_number,
            "currentStep": min(next_step, 16),
            "warnings": warnings,
        },
        settings=request.app.state.settings,
    )


# Đánh dấu một bước không áp dụng và bảo đảm nhánh hồ sơ kính hoặc hố gạch.
def _skip_step(
    db: Session, site_id: UUID, step: int, principal: AuthenticatedPrincipal, reason: str
) -> None:
    execute_query(
        db,
        """UPDATE metalift.site_workflow_steps SET status='SKIPPED',completed_at=clock_timestamp(),
           completed_by=:actor,reason=:reason,updated_at=clock_timestamp()
           WHERE site_id=:site AND step_number=:step AND status NOT IN ('COMPLETED','SKIPPED')""",
        {"site": site_id, "step": step, "actor": principal.user_id, "reason": reason},
    )
    _record_event(db, site_id, principal, "STEP_SKIPPED", step=step, details={"reason": reason})


# Chỉ cộng các khoản đã được Kế toán xác nhận của hợp đồng công trình.
def _confirmed_payment_total(db: Session, contract_id: UUID, installments: set[str]) -> int:
    row = query_one(
        db,
        """SELECT COALESCE(sum(r.amount),0) AS total FROM metalift.contract_payment_receipts r
           WHERE r.contract_id=:contract AND r.installment=ANY(CAST(:installments AS text[]))
             AND r.confirmed_at IS NOT NULL""",
        {"contract": contract_id, "installments": sorted(installments)},
    )
    return int(row["total"]) if row else 0


# Tạo giá trị hợp đồng trước khi bắt đầu ghi nhận các đợt thu.
@router.put("/contracts/{contract_id}/amount", response_model=ApiResponse)
def set_contract_amount(
    contract_id: Annotated[UUID, Path()],
    payload: ContractAmount,
    principal: Principal,
    db: DB,
    request: Request,
) -> ApiResponse:
    contract = query_one(
        db,
        """SELECT id,project_id,sale_id,status,total_amount
           FROM metalift.contracts WHERE id=:id FOR UPDATE""",
        {"id": contract_id},
    )
    if contract is None:
        raise HTTPException(status_code=404, detail="Không tìm thấy hợp đồng.")
    if contract["sale_id"] != principal.user_id:
        raise HTTPException(
            status_code=403, detail="Chỉ Sale phụ trách được nhập giá trị hợp đồng."
        )
    if contract["status"] != "SIGNED":
        raise HTTPException(status_code=409, detail="Chỉ nhập giá trị cho hợp đồng đã ký.")
    if payload.totalAmount < 30_000_000:
        raise HTTPException(status_code=422, detail="Giá trị hợp đồng phải từ 30 triệu VND.")
    if contract["total_amount"] is not None and contract["total_amount"] != payload.totalAmount:
        raise HTTPException(
            status_code=409, detail="Giá trị hợp đồng đã được ghi nhận, cần quy trình điều chỉnh."
        )
    existing_receipts = query_one(
        db,
        "SELECT COALESCE(sum(amount),0) AS total FROM metalift.contract_payment_receipts "
        "WHERE contract_id=:id",
        {"id": contract_id},
    )
    if existing_receipts and int(existing_receipts["total"]) > payload.totalAmount:
        raise HTTPException(
            status_code=409,
            detail="Giá trị hợp đồng không thể nhỏ hơn tổng khoản thu đã ghi nhận.",
        )
    execute_query(
        db,
        """UPDATE metalift.contracts SET total_amount=:amount,
           updated_at=clock_timestamp() WHERE id=:id""",
        {"id": contract_id, "amount": payload.totalAmount},
    )
    payment_request = ensure_payment_request(
        db,
        contract_id,
        "DEPOSIT",
        actor_id=principal.user_id,
    )
    db.commit()
    return success_response(
        data={
            "contractId": contract_id,
            "totalAmount": payload.totalAmount,
            "paymentRequest": payment_request,
        },
        settings=request.app.state.settings,
    )


# Tính số tiền còn thiếu của một đợt theo tổng giá trị và số đã thu.
def _installment_due(db: Session, contract_id: UUID, installment: str, total_amount: int) -> int:
    target_percent = {"DEPOSIT": 0, "PRODUCTION": 40, "DELIVERY": 90, "HANDOVER": 100}[installment]
    total = query_one(
        db,
        """SELECT COALESCE(sum(amount),0) AS amount,
                  COALESCE(sum(amount) FILTER (WHERE installment='DEPOSIT'),0) AS deposit
           FROM metalift.contract_payment_receipts WHERE contract_id=:contract""",
        {"contract": contract_id},
    )
    already_paid = int(total["amount"]) if total else 0
    if installment == "DEPOSIT":
        deposit_paid = int(total["deposit"]) if total else 0
        return max(30_000_000 - deposit_paid, 0)
    threshold = (total_amount * target_percent + 99) // 100
    return max(threshold - already_paid, 0)


# Ghi một lần nhận tiền với khóa chống trùng trước khi Kế toán đối soát.
@router.post("/contracts/{contract_id}/payments", response_model=ApiResponse, status_code=201)
def record_payment(
    contract_id: Annotated[UUID, Path()],
    payload: PaymentReceipt,
    principal: Principal,
    db: DB,
    request: Request,
    idempotency_key: Annotated[str, Header(alias="Idempotency-Key", min_length=8, max_length=128)],
) -> ApiResponse:
    contract = query_one(
        db,
        """SELECT id,project_id,sale_id,status,total_amount
           FROM metalift.contracts WHERE id=:id FOR UPDATE""",
        {"id": contract_id},
    )
    if contract is None:
        raise HTTPException(status_code=404, detail="Không tìm thấy hợp đồng.")
    if principal.role != "SALE" or contract["sale_id"] != principal.user_id:
        raise HTTPException(status_code=403, detail="Chỉ Sale phụ trách được ghi nhận khoản thu.")
    if contract["status"] != "SIGNED":
        raise HTTPException(status_code=409, detail="Hợp đồng chưa được ký.")
    previous = query_one(
        db,
        """SELECT id,contract_id,installment,amount,confirmed_at
           FROM metalift.contract_payment_receipts WHERE idempotency_key=:key""",
        {"key": idempotency_key},
    )
    if previous:
        if (
            previous["contract_id"] != contract_id
            or previous["installment"] != payload.installment
            or previous["amount"] != payload.amount
        ):
            raise HTTPException(status_code=409, detail="Idempotency-Key đã dùng cho khoản khác.")
        db.rollback()
        return success_response(
            data={
                "receiptId": previous["id"],
                "amount": previous["amount"],
                "confirmedAt": previous["confirmed_at"],
                "replayed": True,
            },
            settings=request.app.state.settings,
        )
    if payload.installment != "DEPOSIT" and contract["total_amount"] is None:
        raise HTTPException(
            status_code=409, detail="Cần ghi giá trị hợp đồng trước khi tính các đợt thu."
        )
    due = _installment_due(db, contract_id, payload.installment, int(contract["total_amount"] or 0))
    if payload.amount > due:
        raise HTTPException(
            status_code=422, detail=f"Số tiền vượt khoản còn thiếu của đợt, tối đa {due} VND."
        )
    result = query_one(
        db,
        """INSERT INTO metalift.contract_payment_receipts
           (idempotency_key,contract_id,installment,amount,payment_reference,evidence_refs,
            received_at,recorded_by)
           VALUES (:key,:contract,:installment,:amount,:reference,CAST(:evidence AS jsonb),
                   :received,:actor)
           RETURNING id AS "receiptId",installment,amount,received_at AS "receivedAt",
                     confirmed_at AS "confirmedAt" """,
        {
            "key": idempotency_key,
            "contract": contract_id,
            "installment": payload.installment,
            "amount": payload.amount,
            "reference": payload.paymentReference,
            "evidence": json.dumps(payload.evidenceRefs),
            "received": payload.receivedAt.astimezone(UTC),
            "actor": principal.user_id,
        },
    )
    if result is None:
        raise HTTPException(status_code=500, detail="Không lưu được khoản thu.")
    _record_payment_event(
        db,
        contract,
        principal,
        "PAYMENT_RECORDED",
        result["receiptId"],
        payload.installment,
        payload.amount,
    )
    db.commit()
    return success_response(data=result, settings=request.app.state.settings)


# Trả các khoản đã ghi, đã đối soát và số tiền còn thiếu từng đợt.
@router.get("/contracts/{contract_id}/payments", response_model=ApiResponse)
def get_contract_payment_summary(
    contract_id: Annotated[UUID, Path()],
    principal: Principal,
    db: DB,
) -> ApiResponse:
    contract = query_one(
        db,
        """SELECT id,sale_id,status,total_amount FROM metalift.contracts WHERE id=:id""",
        {"id": contract_id},
    )
    if contract is None:
        raise HTTPException(status_code=404, detail="Không tìm thấy hợp đồng.")
    can_read = (principal.role == "ADMIN" and principal.admin_scope == "GLOBAL") or (
        principal.role == "SALE" and contract["sale_id"] == principal.user_id
    )
    can_read = can_read or _has_responsibility(db, principal.user_id, "ACCOUNTING")
    if not can_read:
        raise HTTPException(status_code=403, detail="Không có quyền xem khoản thu hợp đồng.")
    receipts = query_many(
        db,
        """SELECT id,installment,amount,payment_reference AS "paymentReference",
                  evidence_refs AS "evidenceRefs",received_at AS "receivedAt",
                  recorded_by AS "recordedBy",confirmed_at AS "confirmedAt",
                  confirmed_by AS "confirmedBy"
           FROM metalift.contract_payment_receipts WHERE contract_id=:contract
           ORDER BY received_at,id""",
        {"contract": contract_id},
    )
    total_amount = int(contract["total_amount"]) if contract["total_amount"] is not None else None
    summary = {
        "contractId": contract_id,
        "status": contract["status"],
        "totalAmount": total_amount,
        "recordedTotal": sum(int(row["amount"]) for row in receipts),
        "confirmedTotal": sum(
            int(row["amount"]) for row in receipts if row["confirmedAt"] is not None
        ),
        "due": {
            installment: _installment_due(db, contract_id, installment, total_amount or 0)
            for installment in ("DEPOSIT", "PRODUCTION", "DELIVERY", "HANDOVER")
        },
        "receipts": receipts,
    }
    return success_response(data=summary)


# Xác nhận tiền thực nhận và tính lại điều kiện đặt hàng hoặc bàn giao.
@router.post("/contracts/{contract_id}/payments/{receipt_id}/confirm", response_model=ApiResponse)
def confirm_payment(
    contract_id: Annotated[UUID, Path()],
    receipt_id: Annotated[UUID, Path()],
    principal: Principal,
    db: DB,
    request: Request,
) -> ApiResponse:
    _require_responsibility(db, principal.user_id, "ACCOUNTING")
    contract = query_one(
        db,
        "SELECT id,project_id,total_amount FROM metalift.contracts WHERE id=:id FOR UPDATE",
        {"id": contract_id},
    )
    if contract is None:
        raise HTTPException(status_code=404, detail="Không tìm thấy hợp đồng.")
    receipt = query_one(
        db,
        """SELECT id,installment,amount,confirmed_at FROM metalift.contract_payment_receipts
           WHERE id=:receipt AND contract_id=:contract FOR UPDATE""",
        {"receipt": receipt_id, "contract": contract_id},
    )
    if receipt is None:
        raise HTTPException(status_code=404, detail="Không tìm thấy khoản thu.")
    if receipt["confirmed_at"] is not None:
        db.rollback()
        return success_response(
            data={
                "receiptId": receipt_id,
                "installment": receipt["installment"],
                "amount": receipt["amount"],
                "confirmedAt": receipt["confirmed_at"],
                "replayed": True,
            },
            settings=request.app.state.settings,
        )
    confirmed = query_one(
        db,
        """SELECT COALESCE(sum(amount),0) AS total
           FROM metalift.contract_payment_receipts
           WHERE contract_id=:contract AND confirmed_at IS NOT NULL""",
        {"contract": contract_id},
    )
    total_paid = int(confirmed["total"]) if confirmed else 0
    if contract["total_amount"] is not None and total_paid + int(receipt["amount"]) > int(
        contract["total_amount"]
    ):
        raise HTTPException(
            status_code=409, detail="Xác nhận khoản thu này sẽ vượt giá trị hợp đồng."
        )
    receipt = query_one(
        db,
        """UPDATE metalift.contract_payment_receipts
           SET confirmed_at=clock_timestamp(),confirmed_by=:actor
           WHERE id=:receipt AND contract_id=:contract AND confirmed_at IS NULL
           RETURNING id AS "receiptId",installment,amount,confirmed_at AS "confirmedAt" """,
        {"receipt": receipt_id, "contract": contract_id, "actor": principal.user_id},
    )
    if receipt is None:
        raise HTTPException(status_code=409, detail="Khoản thu vừa được xác nhận ở phiên khác.")
    confirmation_document = create_payment_receipt_document(db, receipt_id, principal.user_id)
    receipt["confirmationDocument"] = confirmation_document
    settle_payment_requests(db, contract_id)
    if contract and contract["project_id"]:
        sites = query_many(
            db,
            "SELECT id FROM metalift.sites WHERE project_id=:project",
            {"project": contract["project_id"]},
        )
        for site in sites:
            _record_event(
                db,
                site["id"],
                principal,
                "PAYMENT_CONFIRMED",
                entity_id=receipt_id,
                details={"installment": receipt["installment"], "amount": receipt["amount"]},
            )
    db.commit()
    return success_response(data=receipt, settings=request.app.state.settings)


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
        "SELECT id FROM metalift.sites WHERE project_id=:project",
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


# Lưu nội dung khuyến cáo đã gửi thủ công và bằng chứng thuộc nhóm nhận.
@router.post("/sites/{site_id}/workflow/notices", response_model=ApiResponse, status_code=201)
def record_manual_notice(
    site_id: Annotated[UUID, Path()],
    payload: ManualNotice,
    principal: Principal,
    db: DB,
    request: Request,
) -> ApiResponse:
    workflow = _load_workflow(db, site_id, principal)
    if principal.role not in {"SALE", "TECHNICIAN"} and not _has_responsibility(
        db, principal.user_id, "TECHNICAL_MANAGER"
    ):
        raise HTTPException(
            status_code=403, detail="Chức trách không được ghi thông báo công trình."
        )
    if payload.stepNumber > workflow["currentStep"] or payload.stepNumber > 5:
        raise HTTPException(
            status_code=409, detail="Khuyến cáo phải thuộc bước khảo sát đã bắt đầu."
        )
    if (
        workflow["technicianId"] != principal.user_id
        and workflow["saleId"] != principal.user_id
        and not _has_responsibility(db, principal.user_id, "TECHNICAL_MANAGER")
    ):
        raise HTTPException(status_code=403, detail="Không thuộc nhóm phụ trách công trình.")
    tolerance = timedelta(
        seconds=request.app.state.settings.constants.client_clock_skew_tolerance_seconds
    )
    if payload.sentAt > datetime.now(UTC) + tolerance or not payload.message.strip():
        raise HTTPException(422, "Cần nội dung và thời điểm gửi hợp lệ.")
    _require_site_evidence(db, site_id, payload.evidenceRefs, "ZALO")
    result = query_one(
        db,
        """INSERT INTO metalift.site_workflow_notices
           (site_id,step_number,sequence_number,recipient_group,message,sent_at,sent_by,evidence_refs)
           VALUES (:site,:step,:sequence,:group,:message,:sent,:actor,CAST(:evidence AS jsonb))
           RETURNING id,step_number AS "stepNumber",sequence_number AS "sequenceNumber",
             recipient_group AS "recipientGroup",
             message,sent_at AS "sentAt",evidence_refs AS "evidenceRefs" """,
        {
            "site": site_id,
            "step": payload.stepNumber,
            "sequence": payload.sequenceNumber,
            "group": payload.recipientGroup,
            "message": payload.message.strip(),
            "sent": payload.sentAt.astimezone(UTC),
            "actor": principal.user_id,
            "evidence": json.dumps(payload.evidenceRefs),
        },
    )
    if result is None:
        raise HTTPException(status_code=500, detail="Không lưu được thông báo Zalo.")
    _record_event(
        db,
        site_id,
        principal,
        "NOTICE_RECORDED",
        step=payload.stepNumber,
        entity_id=result["id"],
        details={"recipientGroup": payload.recipientGroup},
    )
    db.commit()
    return success_response(data=result, settings=request.app.state.settings)


# Ghi riêng thời điểm khung, thang hoặc kính thực tế đến công trình.
@router.post("/sites/{site_id}/workflow/deliveries", response_model=ApiResponse, status_code=201)
def record_site_delivery(
    site_id: Annotated[UUID, Path()],
    payload: DeliveryRecord,
    principal: Principal,
    db: DB,
    request: Request,
) -> ApiResponse:
    workflow = _load_workflow(db, site_id, principal, lock=True)
    if workflow["legacyReviewRequired"]:
        raise HTTPException(status_code=409, detail="Đối chiếu công trình trước khi ghi hàng về.")
    if workflow["technicianId"] != principal.user_id and not _has_responsibility(
        db, principal.user_id, "TECHNICAL_MANAGER"
    ):
        raise HTTPException(status_code=403, detail="Chỉ KT phụ trách hoặc TP KT ghi hàng về.")
    if workflow["currentStep"] < 7:
        raise HTTPException(status_code=409, detail="Chưa đến bước rà soát trước khi hàng về.")
    tolerance = timedelta(
        seconds=request.app.state.settings.constants.client_clock_skew_tolerance_seconds
    )
    if payload.arrivedAt > datetime.now(UTC) + tolerance:
        raise HTTPException(status_code=422, detail="Thời điểm hàng về không thể ở tương lai.")
    if payload.deliveryType == "FRAME":
        if workflow["elevatorType"] != "GLASS":
            raise HTTPException(status_code=409, detail="Thang hố gạch không có đợt khung.")
        if workflow["currentStep"] < 8:
            raise HTTPException(status_code=409, detail="Cần hoàn tất rà soát khung trước.")
    elif payload.deliveryType == "ELEVATOR" and workflow["currentStep"] < 9:
        raise HTTPException(status_code=409, detail="Cần hoàn tất rà soát thang trước.")
    elif payload.deliveryType == "GLASS" and (
        workflow["elevatorType"] != "GLASS" or workflow["currentStep"] < 12
    ):
        raise HTTPException(status_code=409, detail="Chỉ ghi đợt kính tại bước hoàn thiện kính.")
    if payload.deliveryType == "GLASS":
        _require_glass_preparation(db, site_id)
    else:
        _require_before_arrival(
            db, site_id, "BM-06" if payload.deliveryType == "FRAME" else "BM-07"
        )
    _require_site_evidence(db, site_id, payload.evidenceRefs, "PHOTO")
    duplicate = query_one(
        db,
        """SELECT id FROM metalift.site_workflow_deliveries
           WHERE site_id=:site AND delivery_type=:type AND sequence_number=:sequence""",
        {
            "site": site_id,
            "type": payload.deliveryType,
            "sequence": payload.sequenceNumber,
        },
    )
    if duplicate is not None:
        raise HTTPException(status_code=409, detail="Đợt hàng này đã được ghi nhận.")
    delivery = query_one(
        db,
        """INSERT INTO metalift.site_workflow_deliveries
           (site_id,delivery_type,sequence_number,arrived_at,recorded_by,evidence_refs)
           VALUES (:site,:type,:sequence,:arrived,:actor,CAST(:evidence AS jsonb))
           RETURNING id,delivery_type AS "deliveryType",sequence_number AS "sequenceNumber",
             arrived_at AS "arrivedAt",evidence_refs AS "evidenceRefs" """,
        {
            "site": site_id,
            "type": payload.deliveryType,
            "sequence": payload.sequenceNumber,
            "arrived": payload.arrivedAt.astimezone(UTC),
            "actor": principal.user_id,
            "evidence": json.dumps(payload.evidenceRefs),
        },
    )
    if delivery is None:
        raise HTTPException(status_code=500, detail="Không lưu được đợt hàng về.")
    column = {
        "FRAME": "frame_arrived_at",
        "ELEVATOR": "elevator_arrived_at",
    }.get(payload.deliveryType)
    if column is not None:
        execute_query(
            db,
            f"""UPDATE metalift.site_workflows SET {column}=COALESCE({column},:arrived),
                updated_at=clock_timestamp() WHERE site_id=:site""",
            {"site": site_id, "arrived": payload.arrivedAt.astimezone(UTC)},
        )
    _record_event(
        db,
        site_id,
        principal,
        "DELIVERY_RECORDED",
        step=workflow["currentStep"],
        entity_id=delivery["id"],
        details={"deliveryType": payload.deliveryType, "sequenceNumber": payload.sequenceNumber},
    )
    db.commit()
    return success_response(data=delivery, settings=request.app.state.settings)


# Lưu lần rà soát tuần của TP KT vào lịch sử công trình.
@router.post("/sites/{site_id}/workflow/issues/review", response_model=ApiResponse)
def review_workflow_issues(
    site_id: UUID, payload: IssueReview, principal: Principal, db: DB, request: Request
) -> ApiResponse:
    _load_workflow(db, site_id, principal, lock=True)
    _require_responsibility(db, principal.user_id, "TECHNICAL_MANAGER")
    issues = query_many(
        db,
        """SELECT id,status,resolution_owner,due_date FROM metalift.site_workflow_issues
        WHERE site_id=:site ORDER BY created_at,id""",
        {"site": site_id},
    )
    _record_event(
        db,
        site_id,
        principal,
        "ISSUE_UPDATED",
        details={"review": "BM-10", "notes": payload.notes, "issues": issues},
    )
    db.commit()
    return success_response(
        data={"reviewedCount": len(issues)}, settings=request.app.state.settings
    )


# Ghi sổ phát sinh BM-10 với người xử lý và ngày hẹn bắt buộc.
@router.post("/sites/{site_id}/workflow/issues", response_model=ApiResponse, status_code=201)
def create_workflow_issue(
    site_id: Annotated[UUID, Path()],
    payload: WorkflowIssue,
    principal: Principal,
    db: DB,
    request: Request,
) -> ApiResponse:
    workflow = _load_workflow(db, site_id, principal)
    if workflow["legacyReviewRequired"]:
        raise HTTPException(status_code=409, detail="Đối chiếu công trình trước khi mở phát sinh.")
    if payload.stepNumber > workflow["currentStep"]:
        raise HTTPException(
            status_code=409, detail="Phát sinh không được ghi cho bước chưa bắt đầu."
        )
    if principal.role == "CUSTOMER" or (
        principal.user_id not in (workflow["technicianId"], workflow["saleId"])
        and not any(
            _has_responsibility(db, principal.user_id, r)
            for r in ("TECHNICAL_MANAGER", "MAINTENANCE")
        )
    ):
        raise HTTPException(403, "Không có quyền ghi phát sinh.")
    if payload.evidenceRefs:
        _require_site_evidence(db, site_id, payload.evidenceRefs, "PHOTO")
    result = query_one(
        db,
        """INSERT INTO metalift.site_workflow_issues
           (site_id,reported_by,step_number,sequence_number,summary,resolution_owner,due_date,
            estimated_cost,gap_millimeters,evidence_refs)
           VALUES (:site,:actor,:step,:sequence,:summary,:owner,:due,:cost,:gap,
                   CAST(:evidence AS jsonb))
           RETURNING id,step_number AS "stepNumber",sequence_number AS "sequenceNumber",
             summary,resolution_owner AS "resolutionOwner",due_date AS "dueDate",status,
             estimated_cost AS "estimatedCost",gap_millimeters AS "gapMillimeters",
             evidence_refs AS "evidenceRefs" """,
        {
            "site": site_id,
            "actor": principal.user_id,
            "step": payload.stepNumber,
            "sequence": payload.sequenceNumber,
            "summary": payload.summary.strip(),
            "owner": payload.resolutionOwner.strip(),
            "due": payload.dueDate,
            "cost": payload.estimatedCost,
            "gap": payload.gapMillimeters,
            "evidence": json.dumps(payload.evidenceRefs),
        },
    )
    if result is None:
        raise HTTPException(status_code=500, detail="Không lưu được phát sinh BM-10.")
    _record_event(
        db,
        site_id,
        principal,
        "ISSUE_OPENED",
        entity_id=result["id"],
        details={"summary": payload.summary},
    )
    db.commit()
    return success_response(data=result, settings=request.app.state.settings)


# Cập nhật BM-10 và giữ ngày hẹn, người xử lý cùng chi phí thực tế.
@router.patch("/sites/{site_id}/workflow/issues/{issue_id}", response_model=ApiResponse)
def update_workflow_issue(
    site_id: Annotated[UUID, Path()],
    issue_id: Annotated[UUID, Path()],
    payload: WorkflowIssueUpdate,
    principal: Principal,
    db: DB,
    request: Request,
) -> ApiResponse:
    workflow = _load_workflow(db, site_id, principal, lock=True)
    if workflow["technicianId"] != principal.user_id and not _has_responsibility(
        db, principal.user_id, "TECHNICAL_MANAGER"
    ):
        raise HTTPException(status_code=403, detail="Chỉ KT phụ trách hoặc TP KT cập nhật BM-10.")
    issue = query_one(
        db,
        """UPDATE metalift.site_workflow_issues SET status=CAST(:status AS text),
           resolution_owner=:owner,due_date=:due,actual_cost=:cost,
           completed_at=CASE WHEN CAST(:status AS text)='DONE'
                             THEN COALESCE(completed_at,clock_timestamp())
                             ELSE NULL END,
           updated_at=clock_timestamp()
           WHERE id=:issue AND site_id=:site
           RETURNING id,status,resolution_owner AS "resolutionOwner",due_date AS "dueDate",
             actual_cost AS "actualCost",completed_at AS "completedAt" """,
        {
            "status": payload.status,
            "owner": payload.resolutionOwner.strip(),
            "due": payload.dueDate,
            "cost": payload.actualCost,
            "issue": issue_id,
            "site": site_id,
        },
    )
    if issue is None:
        raise HTTPException(status_code=404, detail="Không tìm thấy phát sinh BM-10.")
    _record_event(
        db,
        site_id,
        principal,
        "ISSUE_UPDATED",
        entity_id=issue_id,
        details={"status": payload.status, "reason": payload.reason},
    )
    db.commit()
    return success_response(data=issue, settings=request.app.state.settings)


# TP Kỹ thuật adjudicate trách nhiệm khe hở từ 50 mm theo mức đủ của chứng cứ.
@router.post("/sites/{site_id}/workflow/issues/{issue_id}/gap-decision", response_model=ApiResponse)
def decide_gap_responsibility(
    site_id: Annotated[UUID, Path()],
    issue_id: Annotated[UUID, Path()],
    payload: GapDecision,
    principal: Principal,
    db: DB,
    request: Request,
) -> ApiResponse:
    workflow = _load_workflow(db, site_id, principal, lock=True)
    _require_responsibility(db, principal.user_id, "TECHNICAL_MANAGER")
    issue = query_one(
        db,
        """SELECT gap_millimeters,step_number,sequence_number
           FROM metalift.site_workflow_issues WHERE id=:id AND site_id=:site FOR UPDATE""",
        {"id": issue_id, "site": site_id},
    )
    if issue is None or issue["gap_millimeters"] is None or float(issue["gap_millimeters"]) < 50:
        raise HTTPException(
            status_code=409, detail="Quyết định này chỉ áp dụng cho khe hở từ 50 mm."
        )
    notices = query_many(
        db,
        """SELECT id,step_number AS "stepNumber",sequence_number AS "sequenceNumber",
                  recipient_group AS "recipientGroup",message,sent_at AS "sentAt",
                  sent_by AS "sentBy",evidence_refs AS "evidenceRefs"
           FROM metalift.site_workflow_notices
           WHERE site_id=:site AND step_number BETWEEN 3 AND 5
           ORDER BY step_number,sequence_number,sent_at,id""",
        {"site": site_id},
    )
    expected_floors = {
        3: [2],
        4: [2],
        5: [3],
        6: [3, 5],
        7: [3, 5],
    }.get(workflow["floorCount"])
    if expected_floors is None:
        expected_floors = list(workflow["plannedMeasurementFloors"] or [])
    expected_turns = [{"stepNumber": 3, "sequenceNumber": 1}]
    expected_turns.extend({"stepNumber": 4, "sequenceNumber": floor} for floor in expected_floors)
    expected_turns.append({"stepNumber": 5, "sequenceNumber": 1})
    present_turns = {
        (notice["stepNumber"], notice["sequenceNumber"])
        for notice in notices
        if notice["recipientGroup"] == "CUSTOMER" and notice["evidenceRefs"]
    }
    missing_turns = [
        turn
        for turn in expected_turns
        if (turn["stepNumber"], turn["sequenceNumber"]) not in present_turns
    ]
    reason = f"{payload.evidenceAssessment}: {payload.reason.strip()}"
    execute_query(
        db,
        """UPDATE metalift.site_workflow_issues SET gap_responsibility=:responsibility,
           gap_decided_by=:actor,gap_decision_reason=:reason,updated_at=clock_timestamp()
           WHERE id=:issue AND site_id=:site""",
        {
            "responsibility": payload.responsibility,
            "actor": principal.user_id,
            "reason": reason,
            "issue": issue_id,
            "site": site_id,
        },
    )
    _record_event(
        db,
        site_id,
        principal,
        "ISSUE_UPDATED",
        entity_id=issue_id,
        details={
            "gapResponsibility": payload.responsibility,
            "evidenceAssessment": payload.evidenceAssessment,
            "reason": payload.reason,
            "noticeCount": len(notices),
            "expectedTurns": expected_turns,
            "missingTurns": missing_turns,
            "notices": notices,
        },
    )
    db.commit()
    return success_response(
        data={
            "issueId": issue_id,
            "responsibility": payload.responsibility,
            "evidenceAssessment": payload.evidenceAssessment,
            "noticeCount": len(notices),
            "expectedTurns": expected_turns,
            "missingTurns": missing_turns,
        },
        settings=request.app.state.settings,
    )
