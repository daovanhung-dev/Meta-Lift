"""Các câu SQL phục vụ API này."""

SQL_001 = """
            SELECT id, project_id, status FROM metalift.project_requests
            WHERE id = :request_id FOR UPDATE
            """

SQL_002 = """
            SELECT id, role, is_active, display_name FROM metalift.user_accounts
            WHERE id = :id FOR SHARE
            """

SQL_003 = """
            SELECT id, technician_id FROM metalift.technical_assignments
            WHERE project_id = :project_id AND status = 'ACTIVE' FOR UPDATE
            """

SQL_004 = """
            INSERT INTO metalift.technical_assignments
                (request_id, project_id, technician_id, assigned_by, status, reason)
            VALUES (:request_id, :project_id, :technician_id, :assigned_by, 'ACTIVE', :reason)
            RETURNING id AS "assignmentId", request_id AS "requestId",
                project_id AS "projectId", technician_id AS "technicianId",
                assigned_by AS "assignedBy", assigned_at AS "assignedAt", status, reason
            """

SQL_005 = """UPDATE metalift.project_requests SET status = 'ASSIGNED' WHERE id = :id"""

SQL_006 = """UPDATE metalift.technical_assignments SET status = 'REPLACED' WHERE id = :id"""

SQL_007 = """
                SELECT ta.id AS "assignmentId", ta.request_id AS "requestId",
                    ta.project_id AS "projectId", ta.technician_id AS "technicianId",
                    tech.display_name AS "technicianName", ta.assigned_by AS "assignedBy",
                    ta.assigned_at AS "assignedAt", ta.status, ta.reason
                FROM metalift.technical_assignments ta
                JOIN metalift.user_accounts tech ON tech.id = ta.technician_id
                WHERE ta.id = :id
                """


VIEW__ASSIGN_PROJECT_COMMAND_1 = (
    "SELECT id FROM metalift.installation_checklist_templates\n"
    "                WHERE id=:template AND status='ACTIVE' FOR SHARE"
)


VIEW__ASSIGN_PROJECT_COMMAND_2 = (
    "INSERT INTO metalift.project_installation_template_assignments\n"
    "                (project_id,template_id,assigned_by) VALUES "
    "(:project,:template,:actor)\n"
    "                ON CONFLICT (project_id) DO NOTHING"
)


VIEW__ASSIGN_PROJECT_COMMAND_3 = (
    "INSERT INTO metalift.engineer_notifications\n"
    "               (recipient_technician_id, kind, message, "
    "reference_type, reference_id)\n"
    "               VALUES (:technician_id, 'PROJECT_ASSIGNED',\n"
    "                       'Bạn được phân công vào một dự án mới.', "
    "'PROJECT', :project_id)"
)


VIEW__ASSIGN_PROJECT_COMMAND_4 = (
    "UPDATE metalift.projects SET stage = 'INITIAL_SURVEY'\n"
    "               WHERE id = :project_id AND stage = 'HANDOVER'\n"
    "                 AND EXISTS (SELECT 1 FROM metalift.sites WHERE "
    "project_id = :project_id)"
)
