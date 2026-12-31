"""Các câu SQL dùng chung theo nghiệp vụ."""

SQL_AUDIT_SALE_1 = (
    "INSERT INTO metalift.audit_events\n"
    "           (actor_id, actor_role, action, entity_type, entity_id)\n"
    "           VALUES (:actor_id, 'SALE', :action, :entity_type, "
    ":entity_id)"
)


SQL_AUDIT_SALE_READ_1 = (
    "INSERT INTO metalift.audit_events\n"
    "           (actor_id, actor_role, action, entity_type, entity_id)\n"
    "           VALUES (:actor_id, 'SALE', :action, :entity_type, "
    ":entity_id)"
)
