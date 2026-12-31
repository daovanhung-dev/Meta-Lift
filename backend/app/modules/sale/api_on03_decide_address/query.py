"""Các câu SQL của API thông tin chủ nhà."""

SQL_01 = """UPDATE metalift.projects SET address_status=:status,address_note=:note
        WHERE id=:id AND address_status='PENDING' AND address_revision=:revision
        AND EXISTS (SELECT 1 FROM metalift.project_customer_links
                    WHERE project_id=:id AND customer_account_id=:actor)
        RETURNING sale_id"""

SQL_02 = """INSERT INTO metalift.sale_notifications
        (recipient_sale_id,kind,message,reference_type,reference_id)
        VALUES (:sale,'ADDRESS_CHANGE',:message,'PROJECT',:id)"""

SQL_03 = """INSERT INTO metalift.audit_events(actor_id,actor_role,action,entity_type,entity_id)
        VALUES (:actor,'CUSTOMER',:action,'PROJECT',:id)"""
