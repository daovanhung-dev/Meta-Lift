"""Các câu SQL dùng chung theo nghiệp vụ."""

SQL_GET_ACTIVE_ADMIN_1 = (
    "\n"
    "            SELECT id, role, is_active, admin_scope\n"
    "            FROM metalift.user_accounts\n"
    "            WHERE id = :user_id\n"
    "            "
)


SQL_GET_ACTIVE_ADMIN_2 = (
    "\n"
    "                SELECT sale_id\n"
    "                FROM metalift.admin_managed_sales\n"
    "                WHERE admin_id = :admin_id\n"
    "                ORDER BY sale_id\n"
    "                "
)


SQL_GET_ACTIVE_ROLE_1 = (
    "SELECT id, role, is_active FROM metalift.user_accounts WHERE id = "
    ":user_id AND NOT first_login_pending"
)


SQL_GET_ACTIVE_MEDIA_USER_1 = (
    "SELECT id, role, is_active, admin_scope FROM metalift.user_accounts "
    "WHERE id = :user_id AND NOT first_login_pending"
)


SQL_GET_ACTIVE_MEDIA_USER_2 = (
    "SELECT sale_id FROM metalift.admin_managed_sales WHERE admin_id = :admin_id"
)
