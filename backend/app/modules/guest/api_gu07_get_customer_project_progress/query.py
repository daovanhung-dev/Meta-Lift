"""Các câu SQL tạo timeline tiến độ Customer từ nguồn nghiệp vụ đã ghi."""

SQL_STAGE = """
SELECT p.stage FROM metalift.projects p
JOIN metalift.project_customer_links pcl ON pcl.project_id = p.id
WHERE p.id = :project_id AND pcl.customer_account_id = :customer_id
"""

SQL_EVENTS = """
SELECT * FROM (
  SELECT vs.id::text || '_VISIT_SCHEDULED' AS "eventId",
         'VISIT_SCHEDULED'::text AS "eventType", vs.created_at AS "occurredAt",
         s.id AS "siteId", s.address AS "siteAddress",
         'Đã lên lịch ' || vs.purpose AS title,
         vs.id AS "scheduleId", NULL::uuid AS "siteVisitId", NULL::uuid AS "milestoneId"
  FROM metalift.visit_schedules vs
  JOIN metalift.sites s ON s.id = vs.site_id
  WHERE vs.project_id = :project_id AND vs.status = 'SCHEDULED'
  UNION ALL
  SELECT v.id::text || '_SITE_VISIT_COMPLETED', 'SITE_VISIT_COMPLETED', v.visited_at,
         s.id, s.address, 'Buổi công trình đã hoàn tất',
         v.schedule_id, v.id, NULL::uuid
  FROM metalift.site_visits v
  JOIN metalift.sites s ON s.id = v.site_id
  WHERE v.project_id = :project_id AND v.status = 'COMPLETED'
    AND v.visit_recognized AND v.review_status IN ('NOT_REQUIRED', 'APPROVED', 'OVERRIDDEN')
  UNION ALL
  SELECT cr.id::text || '_OH_REPORT_COMPLETED', 'OH_REPORT_COMPLETED', cr.completed_at,
         s.id, s.address, 'Báo cáo OH đã hoàn tất',
         NULL::uuid, cr.site_visit_id, NULL::uuid
  FROM metalift.construction_reports cr
  JOIN metalift.sites s ON s.id = cr.site_id
  WHERE cr.project_id = :project_id AND cr.completed_at IS NOT NULL
  UNION ALL
  SELECT im.id::text || '_INSTALLATION_MILESTONE_COMPLETED',
         'INSTALLATION_MILESTONE_COMPLETED', im.completed_at,
         im.site_id, s.address, im.name,
         NULL::uuid, NULL::uuid, im.id
  FROM metalift.installation_milestones im
  JOIN metalift.installation_plans ip ON ip.id = im.plan_id
  LEFT JOIN metalift.sites s ON s.id = im.site_id
  WHERE ip.project_id = :project_id AND im.completed_at IS NOT NULL
  UNION ALL
  SELECT ip.id::text || '_INSTALLATION_COMPLETED', 'INSTALLATION_COMPLETED',
         ip.completed_at, NULL::uuid, NULL::text, 'Lắp đặt đã hoàn tất',
         NULL::uuid, NULL::uuid, NULL::uuid
  FROM metalift.installation_plans ip
  WHERE ip.project_id = :project_id AND ip.completed_at IS NOT NULL
  UNION ALL
  SELECT sws.site_id::text || '_QT_KT_STEP_' || sws.step_number::text,
         'QT_KT_STEP_COMPLETED', sws.completed_at, sw.site_id, s.address,
         'Hoàn tất bước ' || sws.step_number::text || ': ' || CASE sws.step_number
           WHEN 1 THEN 'Tiếp nhận và phân công'
           WHEN 2 THEN 'Hướng dẫn làm pit'
           WHEN 3 THEN 'L1 kiểm tra pit'
           WHEN 4 THEN 'L2 và lượt giữa'
           WHEN 5 THEN 'L3 kiểm tra OH'
           WHEN 6 THEN 'L4 chốt sản xuất'
           WHEN 7 THEN 'Rà soát trước khi về hàng'
           WHEN 8 THEN 'Lắp khung'
           WHEN 9 THEN 'Lắp cơ khí'
           WHEN 10 THEN 'Điện lần 1 và chạy UD'
           WHEN 11 THEN 'Cơ khí hoàn thiện'
           WHEN 12 THEN 'Ốp đá, gạch và lắp kính'
           WHEN 13 THEN 'Điện hoàn thiện'
           WHEN 14 THEN 'Kiểm định và bàn giao'
           WHEN 15 THEN 'Chuyển bảo trì'
           WHEN 16 THEN 'Thực hiện bảo trì'
           ELSE 'Quy trình kỹ thuật' END,
         NULL::uuid, NULL::uuid, NULL::uuid
  FROM metalift.site_workflow_steps sws
  JOIN metalift.site_workflows sw ON sw.site_id = sws.site_id
  JOIN metalift.sites s ON s.id = sw.site_id
  WHERE sw.project_id = :project_id AND sws.status = 'COMPLETED'
) events
WHERE (CAST(:site_id AS UUID) IS NULL OR "siteId" = :site_id)
  AND (CAST(:from_at AS TIMESTAMPTZ) IS NULL OR "occurredAt" >= :from_at)
  AND (CAST(:to_at AS TIMESTAMPTZ) IS NULL OR "occurredAt" <= :to_at)
ORDER BY "occurredAt" ASC, "eventId" ASC
LIMIT :limit OFFSET :offset
"""

SQL_COUNT = """
SELECT count(*) AS total FROM (
  SELECT vs.id AS event_id, vs.created_at AS occurred_at, vs.site_id
  FROM metalift.visit_schedules vs
  WHERE vs.project_id = :project_id AND vs.status = 'SCHEDULED'
  UNION ALL
  SELECT v.id, v.visited_at, v.site_id
  FROM metalift.site_visits v
  WHERE v.project_id = :project_id AND v.status = 'COMPLETED'
    AND v.visit_recognized AND v.review_status IN ('NOT_REQUIRED', 'APPROVED', 'OVERRIDDEN')
  UNION ALL
  SELECT cr.id, cr.completed_at, cr.site_id
  FROM metalift.construction_reports cr
  WHERE cr.project_id = :project_id AND cr.completed_at IS NOT NULL
  UNION ALL
  SELECT im.id, im.completed_at, im.site_id
  FROM metalift.installation_milestones im
  JOIN metalift.installation_plans ip ON ip.id = im.plan_id
  WHERE ip.project_id = :project_id AND im.completed_at IS NOT NULL
  UNION ALL
  SELECT ip.id, ip.completed_at, NULL::uuid
  FROM metalift.installation_plans ip
  WHERE ip.project_id = :project_id AND ip.completed_at IS NOT NULL
  UNION ALL
  SELECT sws.site_id, sws.completed_at, sws.site_id
  FROM metalift.site_workflow_steps sws
  JOIN metalift.site_workflows sw ON sw.site_id = sws.site_id
  WHERE sw.project_id = :project_id AND sws.status = 'COMPLETED'
) events
WHERE (CAST(:site_id AS UUID) IS NULL OR site_id = :site_id)
  AND (CAST(:from_at AS TIMESTAMPTZ) IS NULL OR occurred_at >= :from_at)
  AND (CAST(:to_at AS TIMESTAMPTZ) IS NULL OR occurred_at <= :to_at)
"""
