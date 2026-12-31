"""Các câu SQL của API Sale."""

SQL_01 = """FROM metalift.leads l
      LEFT JOIN LATERAL (SELECT ci.potential, ci.analyzed_at FROM metalift.customer_insights ci
        WHERE ci.lead_id = l.id ORDER BY ci.analyzed_at DESC, ci.id DESC LIMIT 1) insight ON TRUE
      LEFT JOIN LATERAL (SELECT max(c.occurred_at) AS last_at
        FROM metalift.lead_communications c WHERE c.lead_id = l.id) activity ON TRUE
      WHERE l.sale_id = :sale_id
        AND (CAST(:q AS TEXT) IS NULL OR l.full_name ILIKE :q OR l.phone ILIKE :q
             OR l.address ILIKE :q)
        AND (CAST(:potential AS TEXT) IS NULL
             OR coalesce(insight.potential, 'UNKNOWN') = :potential)
        AND (CAST(:from_at AS TIMESTAMPTZ) IS NULL
             OR coalesce(activity.last_at, l.created_at) >= :from_at)
        AND (CAST(:to_at AS TIMESTAMPTZ) IS NULL
             OR coalesce(activity.last_at, l.created_at) <= :to_at)"""

SQL_02 = """SELECT l.id AS "leadId", l.phone, l.full_name AS "fullName", l.age,
      l.address, l.objective, l.initial_potential AS "initialPotential",
      l.care_status AS "careStatus",
      insight.potential AS "latestPotential", coalesce(activity.last_at, l.created_at)
        AS "lastActivityAt" """

SQL_03 = """ ORDER BY coalesce(activity.last_at, l.created_at) DESC, """

SQL_04 = """SELECT count(*) AS total """
