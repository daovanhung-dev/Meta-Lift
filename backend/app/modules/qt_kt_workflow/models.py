"""Dữ liệu của quy trình kỹ thuật."""

import json
from datetime import date, datetime
from typing import Literal
from uuid import UUID

from pydantic import BaseModel, ConfigDict, Field, model_validator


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
