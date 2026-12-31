"""Các câu SQL của API hồ sơ thương mại."""

SELECT_LIFT_PROPOSALS_01 = """SELECT p.id,p.lead_id AS "leadId",l.full_name AS "customerName",
                  p.version,p.status,p.payload,p.created_at AS "createdAt",
                  drawing.id AS "drawingId",drawing.status AS "drawingStatus",
                  drawing.error_code AS "drawingErrorCode"
           FROM metalift.lift_proposals p
           JOIN metalift.leads l ON l.id=p.lead_id
           LEFT JOIN LATERAL (
               SELECT d.id,d.status,d.error_code
               FROM metalift.commercial_documents d
               WHERE d.parent_type='PROPOSAL' AND d.parent_id=p.id
                 AND d.document_type='DRAWING'
               ORDER BY d.version DESC LIMIT 1
           ) drawing ON TRUE
           WHERE p.sale_id=:sale
           ORDER BY p.created_at DESC,p.id DESC"""
