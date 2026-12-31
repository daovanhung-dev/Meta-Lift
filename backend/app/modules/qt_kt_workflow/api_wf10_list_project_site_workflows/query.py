"""Các câu SQL của API quy trình kỹ thuật."""

SELECT_PROJECTS_01 = """SELECT p.id FROM metalift.projects p
           WHERE p.id=:project AND (
             (CAST(:role AS TEXT)='ADMIN' AND CAST(:scope AS TEXT)='GLOBAL')
             OR (CAST(:role AS TEXT)='SALE' AND p.sale_id=:actor)
             OR (CAST(:role AS TEXT)='TECHNICIAN' AND EXISTS (
               SELECT 1 FROM metalift.site_workflows sw
               WHERE sw.project_id=p.id AND sw.technician_id=:actor))
             OR (CAST(:role AS TEXT)='CUSTOMER' AND EXISTS (
               SELECT 1 FROM metalift.project_customer_links pcl
               WHERE pcl.project_id=p.id AND pcl.customer_account_id=:actor))
             OR EXISTS (SELECT 1 FROM metalift.staff_responsibilities sr
               WHERE sr.user_id=:actor AND sr.revoked_at IS NULL))"""

SELECT_SITE_WORKFLOW_STEPS_02 = """SELECT w.site_id AS "siteId",s.address AS "siteAddress",
                  w.current_step AS "currentStep",w.house_type AS "houseType",
                  w.elevator_type AS "elevatorType",w.floor_count AS "floorCount",
                  w.legacy_review_required AS "legacyReviewRequired",
                  (SELECT count(*) FROM metalift.site_workflow_steps sws
                   WHERE sws.site_id=w.site_id AND sws.status IN ('COMPLETED','SKIPPED'))
                    AS "completedStepCount"
           FROM metalift.site_workflows w
           JOIN metalift.sites s ON s.id=w.site_id AND s.project_id=w.project_id
           WHERE w.project_id=:project ORDER BY s.created_at,s.id"""
