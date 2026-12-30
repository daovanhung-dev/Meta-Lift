"""API Admin quản trị mẫu checklist lắp đặt theo QT-KT-01."""

from typing import Annotated, Any, Literal
from uuid import UUID

from fastapi import APIRouter, Depends, Path, Query, Request
from fastapi.responses import JSONResponse
from pydantic import BaseModel, ConfigDict, Field, model_validator
from sqlalchemy.exc import IntegrityError
from sqlalchemy.orm import Session

from app.core.database import execute_query, get_db, query_many, query_one
from app.core.responses import ApiResponse, error_response, success_response
from app.core.security.authorization import AuthenticatedPrincipal
from app.modules.admin.shared import _audit, get_global_admin

router = APIRouter(prefix="/admin", tags=["admin"])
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
            """UPDATE metalift.installation_checklist_templates
               SET status = 'RETIRED'
               WHERE shaft_type = :shaft_type AND status = 'ACTIVE'""",
            {"shaft_type": payload.shaft_type},
        )
    template = query_one(
        db,
        """INSERT INTO metalift.installation_checklist_templates
           (shaft_type, version, status, created_by, activated_at)
           VALUES (:shaft_type, :version, :status, :created_by,
                   CASE WHEN :activate_now THEN clock_timestamp() ELSE NULL END)
           RETURNING id AS "templateId", shaft_type AS "shaftType", version, status,
                     created_at AS "createdAt", activated_at AS "activatedAt" """,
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
            """INSERT INTO metalift.installation_template_milestones
               (template_id, code, name, sequence, required, scope_label)
               VALUES (:template_id, :code, :name, :sequence, :required, :scope_label)
               RETURNING id""",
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
                """INSERT INTO metalift.installation_template_items
                   (milestone_template_id, code, description, sequence, required)
                   VALUES (:milestone_id, :code, :description, :sequence, :required)""",
                {
                    "milestone_id": milestone_row["id"],
                    "code": item.code,
                    "description": item.description,
                    "sequence": item.sequence,
                    "required": item.required,
                },
            )
    return template


# Liệt kê mẫu checklist lắp đặt; mặc định trả mẫu ACTIVE để tương thích màn phân công.
@router.get("/installation-templates", response_model=ApiResponse)
def list_installation_templates(
    request: Request,
    db: DB,
    admin: Admin,
    include_all: Annotated[bool, Query(alias="includeAll")] = False,
) -> ApiResponse:
    rows = query_many(
        db,
        """SELECT t.id AS "templateId", t.shaft_type AS "shaftType", t.version,
                  t.status, t.created_at AS "createdAt", t.activated_at AS "activatedAt",
                  (SELECT count(*) FROM metalift.installation_template_milestones m
                   WHERE m.template_id = t.id) AS "milestoneCount",
                  (SELECT count(*) FROM metalift.installation_template_items i
                   JOIN metalift.installation_template_milestones m
                     ON m.id = i.milestone_template_id
                   WHERE m.template_id = t.id) AS "itemCount"
           FROM metalift.installation_checklist_templates t
           WHERE (:include_all = TRUE OR t.status = 'ACTIVE')
           ORDER BY t.shaft_type, CASE t.status WHEN 'ACTIVE' THEN 0 WHEN 'DRAFT' THEN 1 ELSE 2 END,
                    t.created_at DESC""",
        {"include_all": include_all},
    )
    return success_response(data=rows, settings=request.app.state.settings)


# Tạo mới một mẫu checklist lắp đặt tùy chỉnh và tùy chọn kích hoạt ngay.
@router.post("/installation-templates", response_model=ApiResponse, status_code=201)
def create_installation_template(
    payload: CreateInstallationTemplateRequest,
    request: Request,
    db: DB,
    admin: Admin,
) -> ApiResponse | JSONResponse:
    settings = request.app.state.settings
    try:
        template = _insert_template(db, payload, admin.user_id)
        _audit(
            db,
            actor_id=admin.user_id,
            action="INSTALLATION_TEMPLATE_CREATED",
            entity_type="INSTALLATION_TEMPLATE",
            entity_id=template["templateId"],
            reason=f"{payload.shaft_type}:{payload.version}",
        )
        db.commit()
        return success_response(
            business_code=settings.constants.created, data=template, settings=settings
        )
    except IntegrityError:
        db.rollback()
        return error_response(
            status_code=409,
            business_code=settings.constants.resource_conflict,
            message="Loại thang và phiên bản mẫu này đã tồn tại.",
            settings=settings,
        )
    except Exception:
        db.rollback()
        raise


# Khởi tạo an toàn (idempotent) 2 bộ mẫu chuẩn QT-KT-01 cho thang kính và thang hố gạch.
@router.post("/installation-templates/seed-defaults", response_model=ApiResponse)
def seed_default_installation_templates(
    request: Request,
    db: DB,
    admin: Admin,
) -> ApiResponse:
    settings = request.app.state.settings
    results: list[dict[str, Any]] = []
    try:
        for spec in _default_qt_kt_templates():
            existing_active = query_one(
                db,
                """SELECT id AS "templateId", shaft_type AS "shaftType", version, status,
                          created_at AS "createdAt", activated_at AS "activatedAt"
                   FROM metalift.installation_checklist_templates
                   WHERE shaft_type = :shaft_type AND status = 'ACTIVE' LIMIT 1""",
                {"shaft_type": spec.shaft_type},
            )
            if existing_active is not None:
                results.append({**existing_active, "seeded": False})
                continue
            existing_same = query_one(
                db,
                """SELECT id AS "templateId"
                   FROM metalift.installation_checklist_templates
                   WHERE shaft_type = :shaft_type AND version = :version LIMIT 1""",
                {"shaft_type": spec.shaft_type, "version": spec.version},
            )
            if existing_same is not None:
                activated = query_one(
                    db,
                    """UPDATE metalift.installation_checklist_templates
                       SET status = 'ACTIVE', activated_at = clock_timestamp()
                       WHERE id = :id
                       RETURNING id AS "templateId", shaft_type AS "shaftType", version, status,
                                 created_at AS "createdAt", activated_at AS "activatedAt" """,
                    {"id": existing_same["templateId"]},
                )
                if activated is not None:
                    results.append({**activated, "seeded": False})
                continue
            created = _insert_template(db, spec, admin.user_id)
            _audit(
                db,
                actor_id=admin.user_id,
                action="INSTALLATION_TEMPLATE_SEEDED",
                entity_type="INSTALLATION_TEMPLATE",
                entity_id=created["templateId"],
                reason=f"{spec.shaft_type}:{spec.version}",
            )
            results.append({**created, "seeded": True})
        db.commit()
        return success_response(data=results, settings=settings)
    except Exception:
        db.rollback()
        raise


# Kích hoạt một mẫu checklist lắp đặt và đưa bản ACTIVE cũ cùng loại thang về RETIRED.
@router.post("/installation-templates/{templateId}/activate", response_model=ApiResponse)
def activate_installation_template(
    template_id: Annotated[UUID, Path(alias="templateId")],
    request: Request,
    db: DB,
    admin: Admin,
) -> ApiResponse | JSONResponse:
    settings = request.app.state.settings
    try:
        target = query_one(
            db,
            """SELECT id, shaft_type, version, status
               FROM metalift.installation_checklist_templates
               WHERE id = :id FOR UPDATE""",
            {"id": template_id},
        )
        if target is None:
            db.rollback()
            return error_response(
                status_code=404,
                business_code=settings.constants.resource_not_found,
                message="Không tìm thấy mẫu checklist lắp đặt.",
                settings=settings,
            )
        execute_query(
            db,
            """UPDATE metalift.installation_checklist_templates
               SET status = 'RETIRED'
               WHERE shaft_type = :shaft_type AND status = 'ACTIVE' AND id <> :id""",
            {"shaft_type": target["shaft_type"], "id": template_id},
        )
        updated = query_one(
            db,
            """UPDATE metalift.installation_checklist_templates
               SET status = 'ACTIVE', activated_at = clock_timestamp()
               WHERE id = :id
               RETURNING id AS "templateId", shaft_type AS "shaftType", version, status,
                         created_at AS "createdAt", activated_at AS "activatedAt" """,
            {"id": template_id},
        )
        _audit(
            db,
            actor_id=admin.user_id,
            action="INSTALLATION_TEMPLATE_ACTIVATED",
            entity_type="INSTALLATION_TEMPLATE",
            entity_id=template_id,
            reason=f"{target['shaft_type']}:{target['version']}",
        )
        db.commit()
        return success_response(data=updated, settings=settings)
    except Exception:
        db.rollback()
        raise


# Gán hoặc cập nhật mẫu checklist lắp đặt cho một dự án chưa khởi tạo InstallationPlan.
@router.post("/projects/{projectId}/installation-template", response_model=ApiResponse)
def assign_project_installation_template(
    project_id: Annotated[UUID, Path(alias="projectId")],
    payload: AssignProjectTemplateRequest,
    request: Request,
    db: DB,
    admin: Admin,
) -> ApiResponse | JSONResponse:
    settings = request.app.state.settings
    try:
        project = query_one(
            db,
            "SELECT id FROM metalift.projects WHERE id = :project_id FOR UPDATE",
            {"project_id": project_id},
        )
        if project is None:
            db.rollback()
            return error_response(
                status_code=404,
                business_code=settings.constants.resource_not_found,
                message="Không tìm thấy dự án.",
                settings=settings,
            )
        existing_plan = query_one(
            db,
            "SELECT id FROM metalift.installation_plans WHERE project_id = :project_id",
            {"project_id": project_id},
        )
        if existing_plan is not None:
            db.rollback()
            return error_response(
                status_code=409,
                business_code=settings.constants.resource_state_conflict,
                message="Dự án đã có kế hoạch lắp đặt, không thể đổi mẫu.",
                settings=settings,
            )
        template = query_one(
            db,
            """SELECT id AS "templateId", shaft_type AS "shaftType", version
               FROM metalift.installation_checklist_templates
               WHERE id = :template_id AND status = 'ACTIVE' FOR SHARE""",
            {"template_id": payload.template_id},
        )
        if template is None:
            db.rollback()
            return error_response(
                status_code=404,
                business_code=settings.constants.resource_not_found,
                message="Không tìm thấy mẫu lắp đặt đang hiệu lực.",
                settings=settings,
            )
        execute_query(
            db,
            """INSERT INTO metalift.project_installation_template_assignments
               (project_id, template_id, assigned_by)
               VALUES (:project_id, :template_id, :actor_id)
               ON CONFLICT (project_id) DO UPDATE
               SET template_id = EXCLUDED.template_id,
                   assigned_by = EXCLUDED.assigned_by,
                   assigned_at = clock_timestamp()""",
            {
                "project_id": project_id,
                "template_id": payload.template_id,
                "actor_id": admin.user_id,
            },
        )
        _audit(
            db,
            actor_id=admin.user_id,
            action="PROJECT_INSTALLATION_TEMPLATE_ASSIGNED",
            entity_type="PROJECT",
            entity_id=project_id,
            reason=f"{template['shaftType']}:{template['version']}",
        )
        db.commit()
        return success_response(data={"projectId": project_id, **template}, settings=settings)
    except Exception:
        db.rollback()
        raise
