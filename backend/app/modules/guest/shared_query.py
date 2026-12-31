"""Các câu SQL dùng chung theo nghiệp vụ."""

SQL_HAS_PROJECT_LINK_1 = (
    "SELECT 1 AS linked FROM metalift.project_customer_links\n"
    "           WHERE project_id = :project_id AND customer_account_id = "
    ":customer_id"
)


SQL_SITE_BELONGS_TO_PROJECT_1 = (
    "SELECT 1 AS belongs FROM metalift.sites WHERE id = :site_id AND project_id = :project_id"
)


SQL_AUDIT_GUEST_ACTION_1 = (
    "INSERT INTO metalift.audit_events\n"
    "           (actor_id, actor_role, action, entity_type, entity_id)\n"
    "           VALUES (:actor_id, :actor_role, :action, :entity_type, "
    ":entity_id)"
)


SQL_ENQUEUE_INITIAL_SURVEY_NOTIFICATIONS_1 = (
    "INSERT INTO metalift.guest_notifications\n"
    "           (recipient_user_id, kind, message, reference_type, "
    "reference_id)\n"
    "           SELECT pcl.customer_account_id, "
    "'INITIAL_SURVEY_SCHEDULED',\n"
    "                  :message,\n"
    "                  'VISIT_SCHEDULE', vs.id\n"
    "           FROM metalift.project_customer_links pcl\n"
    "           JOIN metalift.visit_schedules vs ON vs.project_id = "
    "pcl.project_id\n"
    "           WHERE pcl.project_id = :project_id\n"
    "             AND vs.purpose = 'INITIAL_SURVEY'\n"
    "             AND vs.status = 'SCHEDULED'\n"
    "             AND (CAST(:schedule_id AS UUID) IS NULL OR vs.id = "
    ":schedule_id)\n"
    "           ON CONFLICT (recipient_user_id, kind, reference_type, "
    "reference_id) DO NOTHING"
)
