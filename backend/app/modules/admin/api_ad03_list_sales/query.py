"""Các câu SQL phục vụ API này."""

SQL_001 = """
        FROM metalift.user_accounts a
        LEFT JOIN LATERAL (
            SELECT count(*) AS lead_count,
                count(*) FILTER (WHERE ci.potential = 'HOT') AS hot,
                count(*) FILTER (WHERE ci.potential = 'WARM') AS warm,
                count(*) FILTER (WHERE ci.potential = 'COOL') AS cool,
                count(*) FILTER (WHERE ci.potential = 'COLD') AS cold,
                count(*) FILTER (WHERE ci.potential = 'NOT_INTERESTED') AS not_interested,
                count(*) FILTER (WHERE ci.potential IS NULL) AS unknown,
                max(l.updated_at) AS last_activity
            FROM metalift.leads l
            LEFT JOIN LATERAL (
                SELECT potential FROM metalift.customer_insights
                WHERE lead_id = l.id ORDER BY analyzed_at DESC LIMIT 1
            ) ci ON TRUE
            WHERE l.sale_id = a.id
        ) leads ON TRUE
        LEFT JOIN LATERAL (
            SELECT count(*) AS evaluation_count, avg(score) AS average_score,
                count(*) FILTER (
                    WHERE (CAST(:from_at AS TIMESTAMPTZ) IS NULL OR evaluated_at >= :from_at)
                      AND (CAST(:to_at AS TIMESTAMPTZ) IS NULL OR evaluated_at < :to_at)
                ) AS reporting_evaluation_count,
                max(evaluated_at) AS last_evaluated
            FROM metalift.care_evaluations WHERE sale_id = a.id
        ) evaluations ON TRUE
        WHERE {_arg0}
    """

SQL_002 = """
        SELECT a.id AS "saleId", a.display_name AS "displayName",
            leads.lead_count AS "leadCount",
            evaluations.evaluation_count AS "careEvaluationCount",
            evaluations.reporting_evaluation_count AS "careEvaluationSampleCount",
            evaluations.average_score AS "averageCareScore",
            jsonb_build_object('HOT', leads.hot, 'WARM', leads.warm, 'COOL', leads.cool,
                'COLD', leads.cold, 'UNKNOWN', leads.unknown,
                'NOT_INTERESTED', leads.not_interested) AS "potentialCounts",
            GREATEST(leads.last_activity, evaluations.last_evaluated) AS "lastActivityAt"
        {_arg0}
        ORDER BY a.display_name, a.id LIMIT :limit OFFSET :offset
    """

SQL_003 = """SELECT count(*) AS total {_arg0}"""
