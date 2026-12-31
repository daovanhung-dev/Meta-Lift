"""Các câu SQL của API quy trình kỹ thuật."""

SELECT_SITE_WORKFLOWS_01 = """SELECT w.site_id AS "siteId",w.project_id AS "projectId",
                  s.address AS "siteAddress",w.current_step AS "currentStep",
                  w.house_type AS "houseType",w.elevator_type AS "elevatorType",
                  w.floor_count AS "floorCount",
                  w.legacy_review_required AS "legacyReviewRequired"
           FROM metalift.site_workflows w
           JOIN metalift.sites s ON s.id=w.site_id AND s.project_id=w.project_id
           JOIN metalift.projects p ON p.id=w.project_id
           WHERE (CAST(:role AS TEXT)='ADMIN' AND CAST(:scope AS TEXT)='GLOBAL')
              OR (CAST(:role AS TEXT)='SALE' AND p.sale_id=:actor)
              OR (CAST(:role AS TEXT)='TECHNICIAN' AND w.technician_id=:actor)
              OR (CAST(:role AS TEXT)='CUSTOMER' AND EXISTS (
                    SELECT 1 FROM metalift.project_customer_links pcl
                    WHERE pcl.project_id=p.id AND pcl.customer_account_id=:actor))
              OR EXISTS (SELECT 1 FROM metalift.staff_responsibilities sr
                    WHERE sr.user_id=:actor AND sr.revoked_at IS NULL)
           ORDER BY s.created_at DESC,s.id"""
