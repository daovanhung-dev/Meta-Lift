"""Các câu SQL của API hồ sơ thương mại."""

SELECT_COMMERCIAL_DOCUMENTS_01 = """
SELECT d.id,d.status,COALESCE(q.sale_id,p.sale_id,c.sale_id,owner.sale_id) AS "saleId"
           FROM metalift.commercial_documents d
           LEFT JOIN metalift.commercial_quotations q
             ON d.parent_type='QUOTATION' AND q.id=d.parent_id
           LEFT JOIN metalift.lift_proposals p
             ON d.parent_type='PROPOSAL' AND p.id=d.parent_id
           LEFT JOIN metalift.contracts c
             ON d.parent_type='CONTRACT' AND c.id=d.parent_id
           LEFT JOIN metalift.commercial_payment_requests pr
             ON d.parent_type='PAYMENT_REQUEST' AND pr.id=d.parent_id
           LEFT JOIN metalift.contracts owner ON owner.id=pr.contract_id
           LEFT JOIN metalift.contract_payment_receipts r
             ON d.parent_type='PAYMENT_RECEIPT' AND r.id=d.parent_id
           LEFT JOIN metalift.contracts receipt_owner ON receipt_owner.id=r.contract_id
           WHERE d.id=:id"""

SELECT_COMMERCIAL_DOCUMENTS_02 = """SELECT c.sale_id FROM metalift.commercial_documents d
               JOIN metalift.contract_payment_receipts r ON d.parent_id=r.id
               JOIN metalift.contracts c ON c.id=r.contract_id
               WHERE d.id=:id AND d.parent_type='PAYMENT_RECEIPT'"""

SELECT_MEDIA_ASSETS_03 = """SELECT count(*) AS total FROM metalift.media_assets
               WHERE media_ref=ANY(CAST(:refs AS text[])) AND owner_user_id=:sale"""

INSERT_COMMERCIAL_DOCUMENT_DELIVERIES_04 = """INSERT INTO metalift.commercial_document_deliveries
           (document_id,sale_id,channel,external_reference,evidence_refs,delivered_at)
           VALUES (:document,:sale,:channel,:reference,CAST(:evidence AS jsonb),:delivered)
           RETURNING id,document_id AS "documentId",channel,
                     external_reference AS "externalReference",evidence_refs AS "evidenceRefs",
                     delivered_at AS "deliveredAt" """
