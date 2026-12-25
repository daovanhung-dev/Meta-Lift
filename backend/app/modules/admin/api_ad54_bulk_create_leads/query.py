from uuid import UUID

from sqlalchemy.orm import Session

from app.core.database import execute_query, query_one


# Tìm Lead dùng số điện thoại đã chuẩn hóa trong toàn hệ thống.
def find_lead_by_phone(db: Session, phone: str) -> dict[str, object] | None:
    execute_query(db, "SELECT pg_advisory_xact_lock(hashtext(:phone))", {"phone": phone})
    return query_one(
        db,
        "SELECT id FROM metalift.leads WHERE phone = :phone LIMIT 1",
        {"phone": phone},
    )


# Tạo Lead chưa phân công và trả dữ liệu định danh an toàn.
def insert_unassigned_lead(db: Session, row: dict[str, object]) -> dict[str, object]:
    return (
        query_one(
            db,
            """INSERT INTO metalift.leads
           (sale_id, phone, full_name, age, address, objective, initial_potential)
           VALUES (NULL, :phone, :full_name, :age, :address, :objective, :potential)
           RETURNING id AS "leadId", phone, full_name AS "fullName" """,
            row,
        )
        or {}
    )


# Ghi audit metadata cho một Lead mới mà không lưu toàn bộ hồ sơ.
def insert_audit(db: Session, *, actor_id: UUID, actor_role: str, lead_id: UUID, row: int) -> None:
    execute_query(
        db,
        """INSERT INTO metalift.audit_events
           (actor_id, actor_role, action, entity_type, entity_id, changes)
           VALUES (:actor_id, :actor_role, 'LEAD_CREATED', 'LEAD', :lead_id,
                   jsonb_build_object('source', 'ADMIN_BULK_IMPORT', 'rowNumber', :row))""",
        {"actor_id": actor_id, "actor_role": actor_role, "lead_id": lead_id, "row": row},
    )
