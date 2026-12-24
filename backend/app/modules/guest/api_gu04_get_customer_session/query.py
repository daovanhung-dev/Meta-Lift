"""Các câu SQL lấy session Customer."""

SQL_SESSION = """
SELECT account.id AS "userId", account.display_name AS "displayName",
       account.phone, account.phone_verified_at AS "phoneVerifiedAt",
       (SELECT count(*) FROM metalift.project_customer_links pcl
        WHERE pcl.customer_account_id = account.id) AS "linkedProjectCount"
FROM metalift.user_accounts account
WHERE account.id = :customer_id AND account.role = 'CUSTOMER' AND account.is_active
"""
