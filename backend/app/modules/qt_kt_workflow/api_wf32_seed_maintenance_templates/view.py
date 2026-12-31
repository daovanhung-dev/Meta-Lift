"""View và dữ liệu mẫu chuẩn cho checklist bảo trì BM-11 theo Bảng 6B."""

import json
from typing import Any
from uuid import UUID

from fastapi import HTTPException, Request
from sqlalchemy.orm import Session

from app.core.database import execute_query, query_one
from app.core.responses import ApiResponse, success_response
from app.modules.qt_kt_workflow.api_wf32_seed_maintenance_templates import query
from app.modules.qt_kt_workflow.shared import DB, Principal, _has_responsibility

_COMMON_BM11_ITEMS: tuple[str, ...] = (
    "Kiểm tra phòng máy, máy kéo, phanh điện từ và tủ điều khiển",
    "Kiểm tra cáp tải, puly, bộ khống chế vượt tốc và cân bằng đối trọng",
    "Kiểm tra ray dẫn hướng, guốc trượt và bổ sung dầu bôi trơn",
    "Kiểm tra nóc cabin, hộp điều khiển sửa chữa và vệ sinh nóc thang",
    "Kiểm tra hoạt động cửa tầng, cửa cabin, cảm biến an toàn (photocell) và khóa cửa",
    "Kiểm tra bảng gọi tầng, bảng điều khiển cabin, đèn chiếu sáng, quạt và chuông/intercom cứu hộ",
    "Kiểm tra hệ thống cứu hộ tự động (ARD) và các công tắc giới hạn hành trình",
    "Kiểm tra hố PIT, giảm chấn, công tắc dừng khẩn cấp, độ khô ráo và vệ sinh hố PIT",
    "Kiểm tra chạy thử toàn hành trình (độ êm, độ bằng tầng, độ rung lắc và tiếng ồn)",
)

_GLASS_ONLY_BM11_ITEM = "Kiểm tra khung thép, kính bao che, keo/nẹp kính và độ kín khít"


# Trả danh sách hạng mục BM-11 đã duyệt theo đúng loại thang (10 mục GLASS, 9 mục MASONRY).
def default_bm11_items(elevator_type: str) -> list[str]:
    if elevator_type == "GLASS":
        return [*_COMMON_BM11_ITEMS, _GLASS_ONLY_BM11_ITEM]
    if elevator_type == "MASONRY":
        return list(_COMMON_BM11_ITEMS)
    raise ValueError(f"Loại thang không hợp lệ: {elevator_type}")


# Nạp hai mẫu BM-11 chuẩn ở trạng thái ACTIVE nếu chưa tồn tại mẫu đang hiệu lực.
def seed_bm11_templates(db: Session, actor_id: UUID) -> list[dict[str, Any]]:
    results: list[dict[str, Any]] = []
    for elevator_type in ("GLASS", "MASONRY"):
        execute_query(db, query.LOCK_KEY, {"lock_key": f"qt-kt-bm11:{elevator_type}"})
        active = query_one(db, query.FIND_ACTIVE_TEMPLATE, {"type": elevator_type})
        if active is not None:
            results.append(active | {"action": "reused"})
            continue
        previous = query_one(db, query.FIND_MAX_VERSION, {"type": elevator_type})
        version = int(previous["version"] or 0) + 1 if previous else 1
        created = query_one(
            db,
            query.INSERT_ACTIVE_TEMPLATE,
            {
                "type": elevator_type,
                "version": version,
                "items": json.dumps(default_bm11_items(elevator_type), ensure_ascii=False),
                "actor": actor_id,
            },
        )
        if created is None:
            raise RuntimeError("Không tạo được mẫu bảo trì BM-11 chuẩn.")
        results.append(created | {"action": "created"})
    return results


# Cho phép Admin toàn cục hoặc Trưởng phòng Kỹ thuật nạp mẫu BM-11 chuẩn.
def seed_default_maintenance_templates(
    principal: Principal,
    db: DB,
    request: Request,
) -> ApiResponse:
    allowed = (principal.role == "ADMIN" and principal.admin_scope == "GLOBAL") or (
        _has_responsibility(db, principal.user_id, "TECHNICAL_MANAGER")
    )
    if not allowed:
        raise HTTPException(
            status_code=403,
            detail="Chỉ Admin toàn hệ thống hoặc TP Kỹ thuật được nạp mẫu BM-11 chuẩn.",
        )
    templates = seed_bm11_templates(db, principal.user_id)
    db.commit()
    return success_response(
        message="Đã nạp mẫu bảo trì BM-11 chuẩn.",
        data=templates,
        settings=request.app.state.settings,
    )
