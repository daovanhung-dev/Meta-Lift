"""Các câu SQL của API quy trình kỹ thuật."""

SELECT_USER_ACCOUNTS_01 = (
    """SELECT id FROM metalift.user_accounts WHERE id=:id AND role='TECHNICIAN' AND is_active"""
)

UPDATE_SITE_WORKFLOWS_02 = """
UPDATE metalift.site_workflows SET house_type=:house,elevator_type=:elevator,
           floor_count=:floors,technician_id=:technician,legacy_review_required=FALSE,
           review_completed_at=clock_timestamp(),updated_at=clock_timestamp()
           WHERE site_id=:site"""

UPDATE_SITE_WORKFLOW_STEPS_03 = """UPDATE metalift.site_workflow_steps SET status='COMPLETED',
           completed_at=clock_timestamp(),completed_by=:actor,
           reason='Đã được TP Kỹ thuật đối chiếu từ hồ sơ quy trình cũ',
           updated_at=clock_timestamp()
           WHERE site_id=:site AND step_number=ANY(CAST(:steps AS smallint[]))"""

UPDATE_SITE_WORKFLOWS_04 = """
UPDATE metalift.site_workflows SET current_step=:step WHERE site_id=:site"""

UPDATE_SITES_05 = """UPDATE metalift.sites SET floor_count=:floors WHERE id=:site"""

INSERT_SITE_WORKFLOW_ASSIGNMENTS_06 = """
INSERT INTO metalift.site_workflow_assignments(site_id,technician_id,assigned_by,reason)
           VALUES (:site,:technician,:actor,'Đối chiếu quy trình QT-KT-01')"""
