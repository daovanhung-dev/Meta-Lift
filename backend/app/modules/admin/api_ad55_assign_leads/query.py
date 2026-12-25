from uuid import UUID

from sqlalchemy.orm import Session

from app.core.database import execute_query, query_many, query_one


# Tải Sale hợp lệ để kiểm tra trạng thái và phạm vi phân công.
def find_sale(db: Session, sale_id: UUID) -> dict[str, object] | None:
    return query_one(
        db,
        """SELECT id, display_name, is_active FROM metalift.user_accounts
           WHERE id = :sale_id AND role = 'SALE' FOR SHARE""",
        {"sale_id": sale_id},
    )


# Khóa và tải Lead chưa được phân công theo danh sách ID.
def find_unassigned_leads(db: Session, lead_ids: list[UUID]) -> list[dict[str, object]]:
    return query_many(
        db,
        """SELECT id FROM metalift.leads
           WHERE id = ANY(CAST(:lead_ids AS UUID[])) AND sale_id IS NULL
           ORDER BY id FOR UPDATE""",
        {"lead_ids": lead_ids},
    )


# Giao các Lead chưa phân công cho Sale và trả ID đã cập nhật.
def assign_leads(db: Session, *, lead_ids: list[UUID], sale_id: UUID) -> list[dict[str, object]]:
    return query_many(
        db,
        """UPDATE metalift.leads SET sale_id = :sale_id, updated_at = clock_timestamp()
           WHERE id = ANY(CAST(:lead_ids AS UUID[])) AND sale_id IS NULL
           RETURNING id AS "leadId", sale_id AS "saleId" """,
        {"lead_ids": lead_ids, "sale_id": sale_id},
    )


# Ghi audit metadata cho từng Lead được giao Sale.
def insert_assignment_audit(
    db: Session, *, actor_id: UUID, actor_role: str, lead_id: UUID, sale_id: UUID
) -> None:
    execute_query(
        db,
        """INSERT INTO metalift.audit_events
           (actor_id, actor_role, action, entity_type, entity_id, changes)
           VALUES (:actor_id, :actor_role, 'LEAD_ASSIGNED', 'LEAD', :lead_id,
                   jsonb_build_object('saleId', :sale_id))""",
        {"actor_id": actor_id, "actor_role": actor_role, "lead_id": lead_id, "sale_id": sale_id},
    )

    execute_query(
        db,
        """INSERT INTO metalift.sale_notifications
           (recipient_sale_id, kind, message, reference_type, reference_id)
           VALUES (:sale_id, 'LEAD_ASSIGNED', 'Bạn có khách hàng mới cần chăm sóc.',
                   'LEAD', :lead_id)""",
        {"sale_id": sale_id, "lead_id": lead_id},
    )
