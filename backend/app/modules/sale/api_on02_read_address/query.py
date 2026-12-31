"""Các câu SQL của API thông tin chủ nhà."""

SQL_01 = """SELECT p.owner_address AS address,p.address_status AS status,
        p.address_revision AS revision,p.address_note AS note FROM metalift.projects p
        JOIN metalift.project_customer_links l ON l.project_id=p.id
        WHERE p.id=:id AND l.customer_account_id=:actor"""
