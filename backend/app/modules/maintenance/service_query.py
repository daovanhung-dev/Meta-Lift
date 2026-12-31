"""Các câu SQL dùng chung theo nghiệp vụ."""

SQL_SCHEDULE_1 = (
    "SELECT p.id AS project,p.customer_id,sp.technician_id,sp.admin_id,\n"
    "        sp.interval_months FROM metalift.service_plans sp JOIN "
    "metalift.sites s ON s.id=sp.site_id\n"
    "        JOIN metalift.projects p ON p.id=s.project_id WHERE s.id=:site"
)


SQL_SCHEDULE_2 = (
    "INSERT INTO metalift.service_schedules\n"
    "        (project_id,site_id,customer_id,technician_id,service_kind,sch"
    "eduled_at,created_by)\n"
    "        VALUES (:project,:site,:customer_id,:technician_id,'MAINTENANC"
    "E',:date,:admin_id)\n"
    "        RETURNING id"
)


SQL_DUE_1 = (
    "SELECT ss.site_id,s.latitude,s.longitude FROM "
    "metalift.service_schedules ss\n"
    "        JOIN metalift.sites s ON s.id=ss.site_id JOIN "
    "metalift.service_plans sp ON sp.site_id=s.id\n"
    "        WHERE ss.id=:id AND ss.technician_id=:tech AND "
    "ss.status='SCHEDULED'\n"
    "        AND ss.service_kind='MAINTENANCE'\n"
    "        AND ss.scheduled_at<=COALESCE(CAST(:today AS DATE),\n"
    "            timezone('Asia/Ho_Chi_Minh',now())::date)\n"
    "        FOR UPDATE OF ss"
)
