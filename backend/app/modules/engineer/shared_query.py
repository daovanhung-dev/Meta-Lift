"""Các câu SQL dùng chung theo nghiệp vụ."""

SQL_PROJECT_READ_ACCESS_1 = "SELECT id FROM metalift.projects WHERE id = :project_id"


SQL_PROJECT_READ_ACCESS_2 = (
    "SELECT id, status FROM metalift.technical_assignments\n"
    "           WHERE project_id = :project_id AND technician_id = "
    ":technician_id\n"
    "           ORDER BY assigned_at DESC, id DESC LIMIT 1"
)
