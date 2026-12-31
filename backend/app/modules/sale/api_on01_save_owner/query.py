"""Các câu SQL của API thông tin chủ nhà."""

SQL_01 = """SELECT p.customer_id,p.owner_phone,p.address_status,
        p.address_revision,l.customer_account_id FROM metalift.projects p
        LEFT JOIN metalift.project_customer_links l ON l.project_id=p.id
        WHERE p.id=:project AND p.sale_id=:sale AND p.stage='HANDOVER'
        AND EXISTS (SELECT 1 FROM metalift.contracts c
                    WHERE c.project_id=p.id AND c.status='SIGNED')
        FOR UPDATE OF p"""

SQL_FIND_EXISTING_BY_PHONE = """SELECT id, username, role, is_active
        FROM metalift.user_accounts
        WHERE phone=:phone
        LIMIT 1
        FOR UPDATE"""

SQL_02 = """INSERT INTO metalift.user_accounts
                (username,phone,display_name,role,password_hash,is_active,first_login_pending)
                VALUES (:username,:phone,:fullName,'CUSTOMER',:password,true,true) RETURNING id"""

SQL_03 = """UPDATE metalift.chat_invites SET revoked_at=now()
                WHERE lead_id=(SELECT source_lead_id FROM metalift.customers WHERE id=:customer)"""

SQL_04 = """UPDATE metalift.chat_messages SET
                sender_id=coalesce(sender_id,:account),recipient_id=coalesce(recipient_id,:account)
                WHERE lead_id=(SELECT source_lead_id FROM metalift.customers WHERE id=:customer)
                AND (sender_id IS NULL OR recipient_id IS NULL)"""

SQL_05 = """INSERT INTO metalift.project_customer_links
                (project_id,customer_id,customer_account_id,linked_by,link_source)
                VALUES (:project,:customer,:account,:sale,'SIGNED_CONTRACT')"""

SQL_06 = """UPDATE metalift.customers SET customer_account_id=:account,
                full_name=:fullName, updated_at=now() WHERE id=:customer"""

SQL_07 = """UPDATE metalift.projects SET owner_full_name=:fullName,
            owner_address=:address,address_status='PENDING',address_note=NULL,
            address_revision=address_revision+1 WHERE id=:project"""

SQL_08 = """UPDATE metalift.customers SET address=:address,updated_at=now()
            WHERE id=:customer"""

SQL_09 = """UPDATE metalift.sites SET address=:address,floor_count=:floorCount
            WHERE project_id=:project"""

SQL_10 = """INSERT INTO metalift.sites(project_id,address,floor_count)
            SELECT :project,:address,:floorCount WHERE NOT EXISTS
            (SELECT 1 FROM metalift.sites WHERE project_id=:project)"""
