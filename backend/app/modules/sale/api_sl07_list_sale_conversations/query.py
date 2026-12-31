"""Các câu SQL của API Sale."""

SQL_01 = """SELECT id FROM metalift.leads WHERE id = :lead_id AND sale_id = :sale_id"""

SQL_02 = """FROM metalift.lead_communications c WHERE c.lead_id = :lead_id
      AND c.sale_id = :sale_id AND (CAST(:kind AS TEXT) IS NULL OR c.kind = :kind)
      AND (CAST(:channel AS TEXT) IS NULL OR c.channel = :channel)
      AND (CAST(:from_at AS TIMESTAMPTZ) IS NULL OR c.occurred_at >= :from_at)
      AND (CAST(:to_at AS TIMESTAMPTZ) IS NULL OR c.occurred_at <= :to_at)"""

SQL_03 = """SELECT c.id AS "conversationId", c.lead_id AS "leadId",
          c.sale_id AS "saleId",
          c.kind, c.channel, c.occurred_at AS "occurredAt",
          left(coalesce(c.content_text, c.transcript_text), 240) AS "contentPreview",
          c.content_ref AS "contentRef", c.recording_ref AS "audioRef",
          c.analysis_status AS "analysisStatus", c.created_at AS "createdAt" """

SQL_04 = """ ORDER BY c.occurred_at DESC, c.id DESC LIMIT :limit OFFSET :offset"""

SQL_05 = """SELECT count(*) AS total """
