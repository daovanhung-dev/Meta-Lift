"""Các câu SQL của API Sale."""

SQL_01 = """WITH lead_potential AS (
             SELECT l.id, coalesce(ci.potential, 'UNKNOWN') AS potential
             FROM metalift.leads l
             LEFT JOIN LATERAL (
                 SELECT potential FROM metalift.customer_insights
                 WHERE lead_id = l.id ORDER BY analyzed_at DESC, id DESC LIMIT 1
             ) ci ON TRUE WHERE l.sale_id = :sale_id
           )
           SELECT count(*) AS total,
             count(*) FILTER (WHERE potential = 'HOT') AS "HOT",
             count(*) FILTER (WHERE potential = 'WARM') AS "WARM",
             count(*) FILTER (WHERE potential = 'COOL') AS "COOL",
             count(*) FILTER (WHERE potential = 'COLD') AS "COLD",
             count(*) FILTER (WHERE potential = 'UNKNOWN') AS "UNKNOWN",
             count(*) FILTER (WHERE potential = 'NOT_INTERESTED') AS "NOT_INTERESTED"
           FROM lead_potential"""

SQL_02 = """SELECT
             (SELECT count(*) FROM metalift.contract_creation_requests
               WHERE sale_id = :sale_id AND status = 'PENDING') AS "pendingContractRequests",
             (SELECT count(*) FROM metalift.contract_creation_requests
               WHERE sale_id = :sale_id AND status = 'NEEDS_INFO') AS "needsInfoContractRequests",
             (SELECT count(*) FROM metalift.contract_signing_records sr
               JOIN metalift.contracts c ON c.id = sr.contract_id
               WHERE c.sale_id = :sale_id AND sr.status = 'SCHEDULED'
                 AND sr.planned_date >= :today AND sr.planned_date < :week_end)
               AS "upcomingSigningRecords",
             (SELECT count(*) FROM metalift.handover_supports hs
               JOIN metalift.projects p ON p.id = hs.project_id
               WHERE p.sale_id = :sale_id AND hs.status = 'OPEN') AS "openHandoverSupports",
             (SELECT count(*) FROM metalift.sale_notifications
               WHERE recipient_sale_id = :sale_id AND read_at IS NULL)
               AS "unreadNotifications\""""
