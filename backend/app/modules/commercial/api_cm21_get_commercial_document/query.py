"""Các câu SQL của API hồ sơ thương mại."""

SELECT_COMMERCIAL_DOCUMENTS_01 = """
SELECT d.id,d.document_type AS "documentType",d.parent_type AS "parentType",
                  d.parent_id AS "parentId",d.version,d.status,d.error_code AS "errorCode",
                  d.created_at AS "createdAt",d.completed_at AS "completedAt",
                  COALESCE(q.sale_id,p.sale_id,c.sale_id,contract_owner.sale_id,
                           receipt_owner.sale_id) AS "saleId"
           FROM metalift.commercial_documents d
           LEFT JOIN metalift.commercial_quotations q
             ON d.parent_type='QUOTATION' AND q.id=d.parent_id
           LEFT JOIN metalift.lift_proposals p
             ON d.parent_type='PROPOSAL' AND p.id=d.parent_id
           LEFT JOIN metalift.contracts c
             ON d.parent_type='CONTRACT' AND c.id=d.parent_id
           LEFT JOIN metalift.commercial_payment_requests pr
             ON d.parent_type='PAYMENT_REQUEST' AND pr.id=d.parent_id
           LEFT JOIN metalift.contracts contract_owner ON contract_owner.id=pr.contract_id
           LEFT JOIN metalift.contract_payment_receipts r
             ON d.parent_type='PAYMENT_RECEIPT' AND r.id=d.parent_id
           LEFT JOIN metalift.contracts receipt_owner ON receipt_owner.id=r.contract_id
           WHERE d.id=:id"""
