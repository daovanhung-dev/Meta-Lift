"""Provision two source-backed installation templates in an isolated QA database."""

from __future__ import annotations

import argparse
import os
from dataclasses import dataclass
from typing import Literal

from sqlalchemy import text
from sqlalchemy.engine import Connection, make_url

from app.core.config import Settings
from app.core.database import build_engine


# Mô tả một mục checklist bất biến để so sánh dữ liệu đã seed với nội dung mong đợi.
@dataclass(frozen=True, slots=True)
class ChecklistItemSpec:
    code: str
    description: str
    sequence: int
    required: bool = True


# Mô tả mốc, phạm vi nghiệp vụ và các mục phải hoàn thành của một mẫu lắp đặt.
@dataclass(frozen=True, slots=True)
class MilestoneSpec:
    code: str
    name: str
    sequence: int
    required: bool
    scope_label: str
    items: tuple[ChecklistItemSpec, ...]


# Mô tả một phiên bản template QA theo nhánh loại thang.
@dataclass(frozen=True, slots=True)
class InstallationTemplateSpec:
    shaft_type: str
    version: str
    milestones: tuple[MilestoneSpec, ...]


# Báo xung đột để CLI dừng mà không sửa template hoặc dự án đã tồn tại.
class ProvisionConflict(RuntimeError):
    """Raised when QA already contains a different or inactive template version."""


# Khai báo dữ liệu QA bám theo QT-KT-01 Draft 2, chỉ gồm giai đoạn lắp đặt 10-14.
QA_INSTALLATION_TEMPLATES = (
    InstallationTemplateSpec(
        shaft_type="GLASS",
        version="QA-D2",
        milestones=(
            MilestoneSpec(
                code="STEP_10_UD",
                name="Điện lần 1 và chạy UD",
                sequence=10,
                required=True,
                scope_label=(
                    "QA ONLY; nguồn QT-KT-01 Draft 2 V261226, bước 10. Vai trò: đội điện; "
                    "trưởng phòng kỹ thuật điều phối. Điều kiện: đội cơ khí đã báo và được "
                    "điều đội điện. Đạt khi thang chạy được bằng nút ấn tay. Biểu mẫu: BM-09 "
                    "phần 1. Mốc này theo dõi checklist; phân quyền và trạng thái workflow "
                    "vẫn do site workflow hiện hành xử lý."
                ),
                items=(
                    ChecklistItemSpec(
                        code="BM09_PART_1",
                        description=(
                            "Ghi nhận điện lần 1 và xác nhận thang chạy bằng nút ấn tay "
                            "theo BM-09 phần 1."
                        ),
                        sequence=1,
                    ),
                ),
            ),
            MilestoneSpec(
                code="STEP_11_MECHANICAL_COMPLETE",
                name="Cơ khí hoàn thiện",
                sequence=11,
                required=True,
                scope_label=(
                    "QA ONLY; nguồn QT-KT-01 Draft 2 V261226, bước 11. Vai trò: đội cơ khí "
                    "và kỹ thuật phụ trách. Điều kiện: đội điện báo UD đã xong. Đạt khi cơ "
                    "khí hoàn thiện và inox cửa tầng không xước. Biểu mẫu: BM-07 và ảnh."
                ),
                items=(
                    ChecklistItemSpec(
                        code="BM07_MECHANICAL_FINAL",
                        description=(
                            "Ghi nhận phần cơ khí hoàn thiện và kiểm tra inox cửa tầng theo BM-07."
                        ),
                        sequence=1,
                    ),
                ),
            ),
            MilestoneSpec(
                code="STEP_12_BRANCH_FINISH",
                name="Ốp hoàn thiện và lắp kính",
                sequence=12,
                required=True,
                scope_label=(
                    "QA ONLY; nhánh GLASS theo QT-KT-01 Draft 2 V261226, bước 12. Vai trò: "
                    "chủ nhà, xây dựng, đội kính, kỹ thuật phụ trách và kinh doanh kiểm tra "
                    "hình thức. Điều kiện: cơ khí hoàn thiện. Đạt khi kính, nẹp, keo và vệ "
                    "sinh được kiểm tra theo BM-08. Phát sinh phải ghi BM-10."
                ),
                items=(
                    ChecklistItemSpec(
                        code="BM08_GLASS_BRANCH",
                        description=(
                            "Ghi nhận đo và lắp kính, nẹp, keo, vệ sinh; kiểm tra chất lượng "
                            "theo BM-08."
                        ),
                        sequence=1,
                    ),
                    ChecklistItemSpec(
                        code="BM10_GLASS_EXCEPTION",
                        description=(
                            "Ghi nhận lỗi kính vào BM-10 kèm bằng chứng hoặc xác nhận không "
                            "có lỗi trong lượt QA."
                        ),
                        sequence=2,
                    ),
                ),
            ),
            MilestoneSpec(
                code="STEP_13_FINAL_ELECTRICAL",
                name="Điện hoàn thiện",
                sequence=13,
                required=True,
                scope_label=(
                    "QA ONLY; nguồn QT-KT-01 Draft 2 V261226, bước 13. Vai trò: đội điện. "
                    "Điều kiện: nhánh GLASS đã lắp kính. Đạt khi thang chạy tự động ổn định. "
                    "Biểu mẫu: BM-09 phần 2."
                ),
                items=(
                    ChecklistItemSpec(
                        code="BM09_PART_2",
                        description=(
                            "Ghi nhận điện hoàn thiện và xác nhận vận hành tự động ổn định "
                            "theo BM-09 phần 2."
                        ),
                        sequence=1,
                    ),
                ),
            ),
            MilestoneSpec(
                code="STEP_14_INSPECTION_HANDOVER",
                name="Kiểm định và bàn giao",
                sequence=14,
                required=True,
                scope_label=(
                    "QA ONLY; nguồn QT-KT-01 Draft 2 V261226, bước 14. Vai trò: trưởng phòng "
                    "kỹ thuật, đơn vị kiểm định độc lập, đội điện, kinh doanh và kế toán. "
                    "Điều kiện: điện hoàn thiện. Chỉ đạt khi kiểm định đạt, đã bàn giao và "
                    "ghi nhận đủ khoản 10% cuối. Biểu mẫu: BM-09 phần 3 và 4; hồ sơ kiểm định "
                    "được lưu riêng. Workflow hiện hành giữ các cổng kiểm định, bàn giao và "
                    "thanh toán; dòng checklist này không thay thế chúng."
                ),
                items=(
                    ChecklistItemSpec(
                        code="BM09_PART_3_INSPECTION",
                        description=(
                            "Ghi kết quả kiểm định đạt và bàn giao theo BM-09 phần 3; hồ sơ "
                            "kiểm định QA phải là synthetic."
                        ),
                        sequence=1,
                    ),
                    ChecklistItemSpec(
                        code="BM09_PART_4_PAYMENT",
                        description=(
                            "Ghi trạng thái thu đủ 10% cuối trong QA theo BM-09 phần 4 trước "
                            "khi chuyển bảo trì."
                        ),
                        sequence=2,
                    ),
                ),
            ),
        ),
    ),
    InstallationTemplateSpec(
        shaft_type="MASONRY",
        version="QA-D2",
        milestones=(
            MilestoneSpec(
                code="STEP_10_UD",
                name="Điện lần 1 và chạy UD",
                sequence=10,
                required=True,
                scope_label=(
                    "QA ONLY; nguồn QT-KT-01 Draft 2 V261226, bước 10. Vai trò: đội điện; "
                    "trưởng phòng kỹ thuật điều phối. Điều kiện: đội cơ khí đã báo và được "
                    "điều đội điện. Đạt khi thang chạy được bằng nút ấn tay. Biểu mẫu: BM-09 "
                    "phần 1. Mốc này theo dõi checklist; phân quyền và trạng thái workflow "
                    "vẫn do site workflow hiện hành xử lý."
                ),
                items=(
                    ChecklistItemSpec(
                        code="BM09_PART_1",
                        description=(
                            "Ghi nhận điện lần 1 và xác nhận thang chạy bằng nút ấn tay "
                            "theo BM-09 phần 1."
                        ),
                        sequence=1,
                    ),
                ),
            ),
            MilestoneSpec(
                code="STEP_11_MECHANICAL_COMPLETE",
                name="Cơ khí hoàn thiện",
                sequence=11,
                required=True,
                scope_label=(
                    "QA ONLY; nguồn QT-KT-01 Draft 2 V261226, bước 11. Vai trò: đội cơ khí "
                    "và kỹ thuật phụ trách. Điều kiện: đội điện báo UD đã xong. Đạt khi cơ "
                    "khí hoàn thiện và inox cửa tầng không xước. Biểu mẫu: BM-07 và ảnh."
                ),
                items=(
                    ChecklistItemSpec(
                        code="BM07_MECHANICAL_FINAL",
                        description=(
                            "Ghi nhận phần cơ khí hoàn thiện và kiểm tra inox cửa tầng theo BM-07."
                        ),
                        sequence=1,
                    ),
                ),
            ),
            MilestoneSpec(
                code="STEP_12_BRANCH_FINISH",
                name="Ốp đá hoặc gạch hố thang",
                sequence=12,
                required=True,
                scope_label=(
                    "QA ONLY; nhánh MASONRY theo QT-KT-01 Draft 2 V261226, bước 12. Vai trò: "
                    "chủ nhà, đội xây hoặc ốp đá, kỹ thuật phụ trách. Điều kiện: cơ khí "
                    "hoàn thiện. Với gạch, dán băng bảo vệ sill trước khi ốp; với đá thì "
                    "không cần. Đạt khi các mục hố gạch BM-07 hoàn tất và lỗ mặt gọi tầng "
                    "được khoan theo hướng dẫn kỹ thuật. Phát sinh ghi BM-10."
                ),
                items=(
                    ChecklistItemSpec(
                        code="BM07_MASONRY_BRANCH",
                        description=(
                            "Ghi nhận hoàn thiện hố gạch hoặc ốp đá theo BM-07; với gạch, "
                            "bảo vệ sill trước khi ốp."
                        ),
                        sequence=1,
                    ),
                    ChecklistItemSpec(
                        code="CALL_STATION_OPENING",
                        description=(
                            "Ghi nhận lỗ mặt gọi tầng được khoan theo hướng dẫn kỹ thuật."
                        ),
                        sequence=2,
                    ),
                    ChecklistItemSpec(
                        code="BM10_MASONRY_EXCEPTION",
                        description=(
                            "Ghi nhận phát sinh thi công vào BM-10 kèm bằng chứng hoặc xác "
                            "nhận không có phát sinh trong lượt QA."
                        ),
                        sequence=3,
                    ),
                ),
            ),
            MilestoneSpec(
                code="STEP_13_FINAL_ELECTRICAL",
                name="Điện hoàn thiện",
                sequence=13,
                required=True,
                scope_label=(
                    "QA ONLY; nguồn QT-KT-01 Draft 2 V261226, bước 13. Vai trò: đội điện. "
                    "Điều kiện: nhánh MASONRY đã ốp xong và khoan lỗ mặt gọi tầng. Đạt khi "
                    "thang chạy tự động ổn định. Biểu mẫu: BM-09 phần 2."
                ),
                items=(
                    ChecklistItemSpec(
                        code="BM09_PART_2",
                        description=(
                            "Ghi nhận điện hoàn thiện và xác nhận vận hành tự động ổn định "
                            "theo BM-09 phần 2."
                        ),
                        sequence=1,
                    ),
                ),
            ),
            MilestoneSpec(
                code="STEP_14_INSPECTION_HANDOVER",
                name="Kiểm định và bàn giao",
                sequence=14,
                required=True,
                scope_label=(
                    "QA ONLY; nguồn QT-KT-01 Draft 2 V261226, bước 14. Vai trò: trưởng phòng "
                    "kỹ thuật, đơn vị kiểm định độc lập, đội điện, kinh doanh và kế toán. "
                    "Điều kiện: điện hoàn thiện. Chỉ đạt khi kiểm định đạt, đã bàn giao và "
                    "ghi nhận đủ khoản 10% cuối. Biểu mẫu: BM-09 phần 3 và 4; hồ sơ kiểm định "
                    "được lưu riêng. Workflow hiện hành giữ các cổng kiểm định, bàn giao và "
                    "thanh toán; dòng checklist này không thay thế chúng."
                ),
                items=(
                    ChecklistItemSpec(
                        code="BM09_PART_3_INSPECTION",
                        description=(
                            "Ghi kết quả kiểm định đạt và bàn giao theo BM-09 phần 3; hồ sơ "
                            "kiểm định QA phải là synthetic."
                        ),
                        sequence=1,
                    ),
                    ChecklistItemSpec(
                        code="BM09_PART_4_PAYMENT",
                        description=(
                            "Ghi trạng thái thu đủ 10% cuối trong QA theo BM-09 phần 4 trước "
                            "khi chuyển bảo trì."
                        ),
                        sequence=2,
                    ),
                ),
            ),
        ),
    ),
)


# Quyết định chỉ tạo mới khi chưa tồn tại; template đã có phải khớp nguyên trạng.
def template_action(
    existing_status: str | None,
    existing_milestones: tuple[MilestoneSpec, ...] | None,
    expected: InstallationTemplateSpec,
) -> Literal["create", "reuse"]:
    if existing_status is None and existing_milestones is None:
        return "create"
    if existing_status == "ACTIVE" and existing_milestones == expected.milestones:
        return "reuse"
    raise ProvisionConflict(
        f"{expected.shaft_type}/{expected.version} already exists with different content "
        "or is not active; existing data was left unchanged."
    )


# Ngăn CLI chạy ngoài QA đã xác nhận hoặc bằng tài khoản database khác ứng dụng.
def validate_qa_target(
    app_env: str,
    database_name: str,
    database_role: str,
    database_host: str | None,
    database_port: int | None,
    qa_instance_id: str,
    confirmed_qa_only: bool,
) -> None:
    if not confirmed_qa_only:
        raise ProvisionConflict("Pass --confirm-qa-only to write QA template data.")
    if (
        app_env != "test"
        or database_name != "metalift"
        or database_role != "metalift_app"
        or database_host != "postgres"
        or database_port != 5432
        or qa_instance_id != "metalift-bd-qa"
    ):
        raise ProvisionConflict(
            "Refusing writes unless the confirmed metalift-bd-qa instance, its postgres:5432 "
            "database, APP_ENV=test, database=metalift, and role=metalift_app all match."
        )


# Đọc toàn bộ milestone/item để lần chạy lại có thể kiểm tra đúng từng trường đã seed.
def read_milestones(connection: Connection, template_id: object) -> tuple[MilestoneSpec, ...]:
    rows = connection.execute(
        text(
            """SELECT id, code, name, sequence, required, scope_label
               FROM metalift.installation_template_milestones
               WHERE template_id = :template_id ORDER BY sequence, code"""
        ),
        {"template_id": template_id},
    ).mappings()
    milestones: list[MilestoneSpec] = []
    for row in rows:
        item_rows = connection.execute(
            text(
                """SELECT code, description, sequence, required
                   FROM metalift.installation_template_items
                   WHERE milestone_template_id = :milestone_id ORDER BY sequence, code"""
            ),
            {"milestone_id": row["id"]},
        ).mappings()
        milestones.append(
            MilestoneSpec(
                code=str(row["code"]),
                name=str(row["name"]),
                sequence=int(row["sequence"]),
                required=bool(row["required"]),
                scope_label=str(row["scope_label"] or ""),
                items=tuple(
                    ChecklistItemSpec(
                        code=str(item["code"]),
                        description=str(item["description"]),
                        sequence=int(item["sequence"]),
                        required=bool(item["required"]),
                    )
                    for item in item_rows
                ),
            )
        )
    return tuple(milestones)


# Tạo template cùng toàn bộ mốc và item trong transaction QA đang mở.
def insert_template(
    connection: Connection,
    expected: InstallationTemplateSpec,
    actor_id: object,
) -> None:
    template_id = connection.execute(
        text(
            """INSERT INTO metalift.installation_checklist_templates
               (shaft_type, version, status, created_by, activated_at)
               VALUES (:shaft_type, :version, 'ACTIVE', :actor_id, clock_timestamp())
               RETURNING id"""
        ),
        {
            "shaft_type": expected.shaft_type,
            "version": expected.version,
            "actor_id": actor_id,
        },
    ).scalar_one()
    for milestone_spec in expected.milestones:
        milestone_id = connection.execute(
            text(
                """INSERT INTO metalift.installation_template_milestones
                   (template_id, code, name, sequence, required, scope_label)
                   VALUES (:template_id, :code, :name, :sequence, :required, :scope_label)
                   RETURNING id"""
            ),
            {
                "template_id": template_id,
                "code": milestone_spec.code,
                "name": milestone_spec.name,
                "sequence": milestone_spec.sequence,
                "required": milestone_spec.required,
                "scope_label": milestone_spec.scope_label,
            },
        ).scalar_one()
        for item in milestone_spec.items:
            connection.execute(
                text(
                    """INSERT INTO metalift.installation_template_items
                       (milestone_template_id, code, description, sequence, required)
                       VALUES (:milestone_id, :code, :description, :sequence, :required)"""
                ),
                {
                    "milestone_id": milestone_id,
                    "code": item.code,
                    "description": item.description,
                    "sequence": item.sequence,
                    "required": item.required,
                },
            )


# Kiểm tra mục tiêu, xác nhận một template cũ hoặc thêm template mới mà không cập nhật hàng cũ.
def provision(connection: Connection, actor_id: object) -> tuple[int, int]:
    connection.execute(
        text(
            "SELECT pg_advisory_xact_lock(hashtextextended("
            "'metalift.qa.installation_template_seed', 0))"
        )
    )
    created = 0
    reused = 0
    for expected in QA_INSTALLATION_TEMPLATES:
        existing = (
            connection.execute(
                text(
                    """SELECT id, status FROM metalift.installation_checklist_templates
                   WHERE shaft_type = :shaft_type AND version = :version"""
                ),
                {"shaft_type": expected.shaft_type, "version": expected.version},
            )
            .mappings()
            .one_or_none()
        )
        if existing is not None:
            action = template_action(
                str(existing["status"]),
                read_milestones(connection, existing["id"]),
                expected,
            )
            if action == "reuse":
                reused += 1
                continue
        else:
            active_other_version = connection.execute(
                text(
                    """SELECT version FROM metalift.installation_checklist_templates
                       WHERE shaft_type = :shaft_type AND status = 'ACTIVE'"""
                ),
                {"shaft_type": expected.shaft_type},
            ).scalar_one_or_none()
            if active_other_version is not None:
                raise ProvisionConflict(
                    f"{expected.shaft_type} already has active version "
                    f"{active_other_version}; existing data was left unchanged."
                )
            insert_template(connection, expected, actor_id)
            created += 1
    return created, reused


# Chạy CLI chỉ sau khi người vận hành xác nhận QA và kết nối hiện tại trỏ đúng role/database.
def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument(
        "--confirm-qa-only",
        action="store_true",
        help="required explicit confirmation that the target is isolated QA",
    )
    args = parser.parse_args()
    settings = Settings()
    if settings.app_env != "test":
        parser.error("APP_ENV must be test for this QA-only command.")
    engine = build_engine(settings)
    try:
        with engine.begin() as connection:
            target = connection.execute(text("SELECT current_database(), current_user")).one()
            database_url = make_url(settings.database_url.get_secret_value())
            validate_qa_target(
                settings.app_env,
                str(target[0]),
                str(target[1]),
                database_url.host,
                database_url.port,
                os.environ.get("METALIFT_QA_INSTANCE_ID", ""),
                args.confirm_qa_only,
            )
            actor_id = (
                connection.execute(
                    text(
                        """SELECT id FROM metalift.user_accounts
                       WHERE display_name = 'QA Administrator' AND role = 'ADMIN' AND is_active
                       ORDER BY created_at, id"""
                    )
                )
                .scalars()
                .all()
            )
            if len(actor_id) != 1:
                raise ProvisionConflict(
                    "Expected exactly one active synthetic QA Administrator; no data was changed."
                )
            created, reused = provision(connection, actor_id[0])
    except ProvisionConflict as error:
        parser.exit(status=2, message=f"QA template provisioning stopped: {error}\n")
    finally:
        engine.dispose()
    print(f"QA template provisioning complete: created={created}, already_exact={reused}.")
    return 0


# Trả mã thoát tường minh cho lệnh provision chạy trực tiếp từ shell QA.
if __name__ == "__main__":
    raise SystemExit(main())
