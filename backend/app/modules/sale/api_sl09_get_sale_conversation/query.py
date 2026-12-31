"""Các câu SQL của API Sale."""

SQL_01 = """SELECT c.id AS "conversationId", c.lead_id AS "leadId", c.sale_id AS "saleId",
          c.kind, c.channel, c.occurred_at AS "occurredAt", c.content_text AS "contentText",
          left(coalesce(c.content_text, c.transcript_text), 240) AS "contentPreview",
          c.content_ref AS "contentRef", c.recording_ref AS "audioRef",
          c.analysis_status AS "analysisStatus", c.consent_captured AS "consentCaptured",
          c.consented_at AS "consentedAt", c.created_at AS "createdAt"
          FROM metalift.lead_communications c JOIN metalift.leads l ON l.id = c.lead_id
          WHERE c.id = :conversation_id AND l.sale_id = :sale_id"""
