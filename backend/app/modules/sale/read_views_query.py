"""Các câu SQL dùng chung theo nghiệp vụ."""

SQL_LIST_SALE_PROJECT_VISIT_SCHEDULES_1 = (
    "SELECT id FROM metalift.projects WHERE id = :project_id AND sale_id = :sale_id"
)
