"""API Admin quản trị mẫu checklist lắp đặt theo QT-KT-01."""

from typing import Annotated, Any, Literal
from uuid import UUID

from fastapi import Depends
from pydantic import BaseModel, ConfigDict, Field, model_validator
from sqlalchemy.orm import Session

from app.core.database import execute_query, get_db, query_one
from app.modules.admin import installation_templates_query as sql_queries
from app.modules.admin.shared import get_global_admin
from app.utils.authorization import AuthenticatedPrincipal

Admin = Annotated[AuthenticatedPrincipal, Depends(get_global_admin)]
DB = Annotated[Session, Depends(get_db)]


# Định nghĩa một chỉ mục kiểm tra thuộc một mốc lắp đặt.
class TemplateItemInput(BaseModel):
    model_config = ConfigDict(extra="forbid", populate_by_name=True, str_strip_whitespace=True)

    code: str = Field(min_length=1, max_length=64)
    description: str = Field(min_length=1, max_length=1000)
    sequence: int = Field(gt=0, le=500)
    required: bool = True


# Định nghĩa một mốc lắp đặt kèm danh sách chỉ mục bắt buộc.
class TemplateMilestoneInput(BaseModel):
    model_config = ConfigDict(extra="forbid", populate_by_name=True, str_strip_whitespace=True)

    code: str = Field(min_length=1, max_length=64)
    name: str = Field(min_length=1, max_length=255)
    sequence: int = Field(gt=0, le=500)
    required: bool = True
    scope_label: str | None = Field(default=None, alias="scopeLabel", max_length=255)
    items: list[TemplateItemInput] = Field(min_length=1, max_length=100)

    # Từ chối mã hoặc thứ tự trùng lặp trong cùng một mốc lắp đặt.
    @model_validator(mode="after")
    def validate_items(self) -> "TemplateMilestoneInput":
        codes = [item.code.casefold() for item in self.items]
        sequences = [item.sequence for item in self.items]
        if len(codes) != len(set(codes)) or len(sequences) != len(set(sequences)):
            raise ValueError("Mã hoặc thứ tự chỉ mục không được trùng trong cùng mốc.")
        return self


# Nhận cấu trúc tạo mới một mẫu checklist lắp đặt theo loại giếng thang.
class CreateInstallationTemplateRequest(BaseModel):
    model_config = ConfigDict(extra="forbid", populate_by_name=True, str_strip_whitespace=True)

    shaft_type: Literal["GLASS", "MASONRY"] = Field(alias="shaftType")
    version: str = Field(min_length=1, max_length=64)
    activate_now: bool = Field(default=True, alias="activateNow")
    milestones: list[TemplateMilestoneInput] = Field(min_length=1, max_length=50)

    # Từ chối mã mốc hoặc thứ tự mốc trùng lặp trong cùng một mẫu.
    @model_validator(mode="after")
    def validate_milestones(self) -> "CreateInstallationTemplateRequest":
        codes = [milestone.code.casefold() for milestone in self.milestones]
        sequences = [milestone.sequence for milestone in self.milestones]
        if len(codes) != len(set(codes)) or len(sequences) != len(set(sequences)):
            raise ValueError("Mã hoặc thứ tự mốc không được trùng trong cùng mẫu.")
        return self


# Nhận mã mẫu cần gán vào một dự án cụ thể.
class AssignProjectTemplateRequest(BaseModel):
    model_config = ConfigDict(extra="forbid", populate_by_name=True)

    template_id: UUID = Field(alias="templateId")


# Cung cấp bộ mốc và chỉ mục lắp đặt chuẩn QT-KT-01 cho thang kính và hố gạch.
def _default_qt_kt_templates() -> list[CreateInstallationTemplateRequest]:
    return [
        CreateInstallationTemplateRequest(
            shaft_type="GLASS",
            version="QT-KT-01-V1",
            activate_now=True,
            milestones=[
                TemplateMilestoneInput(
                    code="M01_FRAME",
                    name="Bước 7-8: Rà soát & Lắp khung thép",
                    sequence=1,
                    required=True,
                    scope_label="Thang kính — BM-06",
                    items=[
                        TemplateItemInput(
                            code="FRAME_PRE_CHECK",
                            description=(
                                "Đạt điều kiện TRƯỚC khi khung về "
                                "(pit sạch, chống thấm, chưa làm đá)"
                            ),
                            sequence=1,
                            required=True,
                        ),
                        TemplateItemInput(
                            code="FRAME_INSTALLED",
                            description="Dựng khung, bọc khung hoàn chỉnh và chụp ảnh báo cáo",
                            sequence=2,
                            required=True,
                        ),
                        TemplateItemInput(
                            code="FRAME_GAP_CHECK",
                            description=(
                                "Kiểm tra khe hở thang bộ và nhắc chủ nhà chưa làm đá mặt tiền"
                            ),
                            sequence=3,
                            required=True,
                        ),
                    ],
                ),
                TemplateMilestoneInput(
                    code="M02_MECHANICAL_UD",
                    name="Bước 9-10: Lắp cơ khí & Điện lần 1 (UD)",
                    sequence=2,
                    required=True,
                    scope_label="Thang kính — BM-07 & BM-09 phần 1",
                    items=[
                        TemplateItemInput(
                            code="MECH_PRE_CHECK",
                            description=(
                                "Đạt điều kiện nhận thang, điện 3P và xác nhận thanh toán 90%"
                            ),
                            sequence=1,
                            required=True,
                        ),
                        TemplateItemInput(
                            code="MECH_UD_READY",
                            description="Lắp đặt cơ khí đạt đoạn chạy UD, giữ nguyên bạt bọc khung",
                            sequence=2,
                            required=True,
                        ),
                        TemplateItemInput(
                            code="ELECTRIC_UD_PASSED",
                            description="Đấu nối điện lần 1 và kiểm tra chạy UD ổn định",
                            sequence=3,
                            required=True,
                        ),
                    ],
                ),
                TemplateMilestoneInput(
                    code="M03_MECHANICAL_FINISH",
                    name="Bước 11: Cơ khí hoàn thiện",
                    sequence=3,
                    required=True,
                    scope_label="Thang kính — BM-07 phần sau",
                    items=[
                        TemplateItemInput(
                            code="MECH_FULL_DONE",
                            description=(
                                "Hoàn thiện toàn bộ hạng mục cơ khí, inox cửa tầng không xước"
                            ),
                            sequence=1,
                            required=True,
                        ),
                        TemplateItemInput(
                            code="MECH_PHOTOS_UPLOADED",
                            description=(
                                "Chụp đủ ảnh nghiệm thu cơ khí và mặt tiền trước khi lắp kính"
                            ),
                            sequence=2,
                            required=True,
                        ),
                    ],
                ),
                TemplateMilestoneInput(
                    code="M04_GLASS",
                    name="Bước 12: Ốp đá mặt tiền & Lắp kính",
                    sequence=4,
                    required=True,
                    scope_label="Thang kính — BM-08",
                    items=[
                        TemplateItemInput(
                            code="GLASS_PRE_READY",
                            description="Đã ốp đá mặt tiền, hoàn thiện trát/sơn má và thạch cao",
                            sequence=1,
                            required=True,
                        ),
                        TemplateItemInput(
                            code="GLASS_INSTALLED",
                            description=(
                                "Lắp kính, nẹp góc, nẹp sập, bơm keo và vệ sinh vách kính đạt chuẩn"
                            ),
                            sequence=2,
                            required=True,
                        ),
                        TemplateItemInput(
                            code="GLASS_SALE_CHECKED",
                            description=(
                                "Kinh doanh xem hình thức và ghi phát sinh (nếu có) vào BM-10"
                            ),
                            sequence=3,
                            required=True,
                        ),
                    ],
                ),
                TemplateMilestoneInput(
                    code="M05_ELECTRIC_HANDOVER",
                    name="Bước 13-14: Điện hoàn thiện, Kiểm định & Bàn giao",
                    sequence=5,
                    required=True,
                    scope_label="Thang kính — BM-09 phần 2-4",
                    items=[
                        TemplateItemInput(
                            code="ELECTRIC_AUTO_STABLE",
                            description=(
                                "Thang chạy tự động ổn định qua tất cả tầng, đủ thiết bị an toàn"
                            ),
                            sequence=1,
                            required=True,
                        ),
                        TemplateItemInput(
                            code="INSPECTION_HANDOVER",
                            description=(
                                "Hoàn tất kiểm định độc lập, bàn giao khách và xác nhận đủ 100%"
                            ),
                            sequence=2,
                            required=True,
                        ),
                    ],
                ),
            ],
        ),
        CreateInstallationTemplateRequest(
            shaft_type="MASONRY",
            version="QT-KT-01-V1",
            activate_now=True,
            milestones=[
                TemplateMilestoneInput(
                    code="M01_MECHANICAL_UD",
                    name="Bước 7, 9-10: Nhận thang, Cơ khí & Điện lần 1 (UD)",
                    sequence=1,
                    required=True,
                    scope_label="Thang hố gạch — BM-07 & BM-09 phần 1",
                    items=[
                        TemplateItemInput(
                            code="MECH_PRE_CHECK",
                            description=(
                                "Đạt điều kiện nhận thang (cửa thô, điện 3P, pit sạch) "
                                "và thanh toán 90%"
                            ),
                            sequence=1,
                            required=True,
                        ),
                        TemplateItemInput(
                            code="MECH_UD_READY",
                            description="Lắp đặt cơ khí đạt đoạn chạy UD",
                            sequence=2,
                            required=True,
                        ),
                        TemplateItemInput(
                            code="ELECTRIC_UD_PASSED",
                            description="Đấu nối điện lần 1 và chạy thử UD thành công",
                            sequence=3,
                            required=True,
                        ),
                    ],
                ),
                TemplateMilestoneInput(
                    code="M02_MECHANICAL_FINISH",
                    name="Bước 11: Cơ khí hoàn thiện",
                    sequence=2,
                    required=True,
                    scope_label="Thang hố gạch — BM-07 phần sau",
                    items=[
                        TemplateItemInput(
                            code="MECH_FULL_DONE",
                            description=(
                                "Hoàn thiện toàn bộ cơ khí, inox cửa tầng không xước "
                                "và đủ ảnh nghiệm thu"
                            ),
                            sequence=1,
                            required=True,
                        ),
                    ],
                ),
                TemplateMilestoneInput(
                    code="M03_CLADDING",
                    name="Bước 12: Ốp đá/gạch & Khoan mặt gọi tầng",
                    sequence=3,
                    required=True,
                    scope_label="Thang hố gạch — BM-07 mục hố gạch",
                    items=[
                        TemplateItemInput(
                            code="SILL_PROTECTED_CLADDING",
                            description=(
                                "Dán băng dính sill cửa (nếu ốp gạch) "
                                "và hoàn thiện ốp mặt tiền cửa/PM"
                            ),
                            sequence=1,
                            required=True,
                        ),
                        TemplateItemInput(
                            code="CALL_PANEL_HOLES",
                            description="Khoan lỗ lắp mặt gọi tầng đúng hướng dẫn kỹ thuật",
                            sequence=2,
                            required=True,
                        ),
                    ],
                ),
                TemplateMilestoneInput(
                    code="M04_ELECTRIC_HANDOVER",
                    name="Bước 13-14: Điện hoàn thiện, Kiểm định & Bàn giao",
                    sequence=4,
                    required=True,
                    scope_label="Thang hố gạch — BM-09 phần 2-4",
                    items=[
                        TemplateItemInput(
                            code="ELECTRIC_AUTO_STABLE",
                            description=(
                                "Thang chạy tự động ổn định qua tất cả tầng, đủ thiết bị an toàn"
                            ),
                            sequence=1,
                            required=True,
                        ),
                        TemplateItemInput(
                            code="INSPECTION_HANDOVER",
                            description=(
                                "Hoàn tất kiểm định độc lập, bàn giao khách và xác nhận đủ 100%"
                            ),
                            sequence=2,
                            required=True,
                        ),
                    ],
                ),
            ],
        ),
    ]


# Ghi một mẫu checklist cùng các mốc và chỉ mục vào database trong transaction hiện tại.
def _insert_template(
    db: Session,
    payload: CreateInstallationTemplateRequest,
    actor_id: UUID,
) -> dict[str, Any]:
    if payload.activate_now:
        execute_query(
            db,
            sql_queries.SQL_INSERT_TEMPLATE_1,
            {"shaft_type": payload.shaft_type},
        )
    template = query_one(
        db,
        sql_queries.SQL_INSERT_TEMPLATE_2,
        {
            "shaft_type": payload.shaft_type,
            "version": payload.version,
            "status": "ACTIVE" if payload.activate_now else "DRAFT",
            "created_by": actor_id,
            "activate_now": payload.activate_now,
        },
    )
    if template is None:
        raise RuntimeError("Không tạo được mẫu checklist lắp đặt.")
    for milestone in payload.milestones:
        milestone_row = query_one(
            db,
            sql_queries.SQL_INSERT_TEMPLATE_3,
            {
                "template_id": template["templateId"],
                "code": milestone.code,
                "name": milestone.name,
                "sequence": milestone.sequence,
                "required": milestone.required,
                "scope_label": milestone.scope_label,
            },
        )
        if milestone_row is None:
            raise RuntimeError("Không tạo được mốc checklist mẫu.")
        for item in milestone.items:
            execute_query(
                db,
                sql_queries.SQL_INSERT_TEMPLATE_4,
                {
                    "milestone_id": milestone_row["id"],
                    "code": item.code,
                    "description": item.description,
                    "sequence": item.sequence,
                    "required": item.required,
                },
            )
    return template
