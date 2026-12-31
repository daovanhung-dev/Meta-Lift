"""Các câu SQL của API Sale."""

SQL_01 = """SELECT l.id AS "leadId", l.sale_id AS "saleId", l.phone, l.full_name AS "fullName",
          l.age, l.address, l.objective, l.initial_potential AS "initialPotential",
          l.care_status AS "careStatus",
          ci.potential AS "latestPotential", l.created_at AS "createdAt",
          l.updated_at AS "updatedAt", activity.last_at AS "lastConversationAt",
          activity.last_at AS "lastActivityAt",
          CASE WHEN ci.id IS NULL THEN NULL ELSE jsonb_build_object(
            'insightId', ci.id, 'conversationId', ci.communication_id, 'potential', ci.potential,
            'sentiment', ci.sentiment, 'analyzedAt', ci.analyzed_at) END AS "latestInsight"
          FROM metalift.leads l
          LEFT JOIN LATERAL (SELECT id, communication_id, potential, sentiment, analyzed_at
            FROM metalift.customer_insights WHERE lead_id = l.id
            ORDER BY analyzed_at DESC, id DESC LIMIT 1) ci ON TRUE
          LEFT JOIN LATERAL (SELECT max(occurred_at) AS last_at
            FROM metalift.lead_communications WHERE lead_id = l.id) activity ON TRUE
          WHERE l.id = :lead_id AND l.sale_id = :sale_id"""
