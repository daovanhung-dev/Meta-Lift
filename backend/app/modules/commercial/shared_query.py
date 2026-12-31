"""Các câu SQL dùng chung trong nghiệp vụ thương mại."""

PRICE_BOOK_DETAIL_1 = """SELECT id,name,version,vat_rate_basis_points AS "vatRateBasisPoints",
                  valid_from AS "validFrom",valid_until AS "validUntil",status,
                  created_at AS "createdAt",approved_by AS "approvedBy"
           FROM metalift.commercial_price_books WHERE id=:id"""

PRICE_BOOK_DETAIL_2 = """SELECT id,code,label,unit,unit_price AS "unitPrice",
                  elevator_type AS "elevatorType",capacity_from_kg AS "capacityFromKg",
                  capacity_to_kg AS "capacityToKg",base_stops AS "baseStops",
                  stop_unit_price AS "stopUnitPrice",is_required AS required
           FROM metalift.commercial_price_items WHERE price_book_id=:id
           ORDER BY sort_order,code"""

REQUIRE_LEAD_OWNER_1 = """SELECT id,full_name AS "fullName",phone,address,age
           FROM metalift.leads WHERE id=:lead AND sale_id=:sale"""

QUEUE_DOCUMENT_1 = """SELECT company_name AS "companyName",company_address AS "companyAddress",
                  tax_code AS "taxCode",representative,bank_name AS "bankName",
                  bank_account_name AS "bankAccountName",
                  bank_account_number AS "bankAccountNumber"
           FROM metalift.commercial_profiles WHERE id=1"""

QUEUE_DOCUMENT_2 = """
SELECT COALESCE(max(version),0)+1 AS version FROM metalift.commercial_documents
           WHERE parent_type=:type AND parent_id=:id AND document_type=:document_type"""

QUEUE_DOCUMENT_3 = """INSERT INTO metalift.commercial_documents
           (document_type,parent_type,parent_id,version,snapshot,created_by)
           VALUES (:document_type,:parent_type,:parent_id,:version,CAST(:snapshot AS jsonb),:actor)
           RETURNING id,document_type AS "documentType",parent_type AS "parentType",
                     parent_id AS "parentId",version,status,created_at AS "createdAt" """

QUOTATION_SNAPSHOT_1 = """
SELECT q.id,q.version,q.line_items,q.subtotal,q.discount_amount,q.discount_reason,
                  q.vat_rate_basis_points,q.vat_amount,q.total_amount,q.valid_until,
                  l.full_name,l.phone,l.address
           FROM metalift.commercial_quotations q JOIN metalift.leads l ON l.id=q.lead_id
           WHERE q.id=:id"""

ENSURE_PAYMENT_REQUEST_1 = """SELECT c.id,c.total_amount,c.sale_id,c.status,
                  cr.customer_name,cr.customer_address,cr.service_name
           FROM metalift.contracts c
           JOIN metalift.contract_creation_requests cr ON cr.id=c.request_id
           WHERE c.id=:id FOR UPDATE OF c"""

ENSURE_PAYMENT_REQUEST_2 = """SELECT id,contract_id AS "contractId",installment,
                  target_percent AS "targetPercent",cumulative_due AS "cumulativeDue",
                  amount,status,sequence_number AS "sequenceNumber"
           FROM metalift.commercial_payment_requests
           WHERE contract_id=:contract AND installment=:installment
             AND status IN ('DRAFT','ISSUED','SENT')
           ORDER BY sequence_number DESC LIMIT 1"""

ENSURE_PAYMENT_REQUEST_3 = """SELECT COALESCE(sum(amount),0) AS amount
           FROM metalift.contract_payment_receipts
           WHERE contract_id=:contract AND installment=ANY(CAST(:installments AS text[]))
             AND confirmed_at IS NOT NULL"""

ENSURE_PAYMENT_REQUEST_4 = """SELECT COALESCE(sum(amount),0) AS amount
           FROM metalift.contract_payment_receipts
           WHERE contract_id=:contract AND installment=ANY(CAST(:installments AS text[]))
             AND confirmed_at IS NULL"""

ENSURE_PAYMENT_REQUEST_5 = """SELECT COALESCE(max(cumulative_due),0) AS amount
           FROM metalift.commercial_payment_requests
           WHERE contract_id=:contract AND status IN ('DRAFT','ISSUED','SENT')
             AND target_percent<=:target_percent
             AND (:only_installment IS FALSE OR installment=:installment)"""

ENSURE_PAYMENT_REQUEST_6 = """SELECT COALESCE(max(sequence_number),0)+1 AS next_sequence
           FROM metalift.commercial_payment_requests
           WHERE contract_id=:contract AND installment=:installment"""

ENSURE_PAYMENT_REQUEST_7 = """INSERT INTO metalift.commercial_payment_requests
           (contract_id,site_id,installment,target_percent,cumulative_due,amount,
            sequence_number,created_by)
           VALUES (:contract,:site,:installment,:percent,:due,:amount,:sequence,:actor)
           RETURNING id,contract_id AS "contractId",site_id AS "siteId",installment,
                     target_percent AS "targetPercent",cumulative_due AS "cumulativeDue",
                     amount,status,sequence_number AS "sequenceNumber",
                     created_at AS "createdAt" """

ISSUE_PAYMENT_REQUEST_1 = """UPDATE metalift.commercial_payment_requests SET status='ISSUED',
                  issued_by=:actor,issued_at=clock_timestamp()
           WHERE id=:id AND status='DRAFT'
           RETURNING id,contract_id AS "contractId",installment,amount,status,
                     sequence_number AS "sequenceNumber" """

ISSUE_PAYMENT_REQUEST_2 = """SELECT customer_name,customer_address,service_name
           FROM metalift.contract_creation_requests cr
           JOIN metalift.contracts c ON c.request_id=cr.id WHERE c.id=:contract"""

CREATE_PAYMENT_RECEIPT_DOCUMENT_1 = """
SELECT r.id,r.contract_id,r.installment,r.amount,r.payment_reference,
                  r.received_at,r.confirmed_at,c.sale_id,cr.customer_name,cr.customer_address,
                  cr.service_name
           FROM metalift.contract_payment_receipts r
           JOIN metalift.contracts c ON c.id=r.contract_id
           JOIN metalift.contract_creation_requests cr ON cr.id=c.request_id
           WHERE r.id=:id AND r.confirmed_at IS NOT NULL FOR UPDATE OF r"""

CREATE_PAYMENT_RECEIPT_DOCUMENT_2 = """SELECT id,document_type AS "documentType",status,version
           FROM metalift.commercial_documents
           WHERE parent_type='PAYMENT_RECEIPT' AND parent_id=:id
             AND document_type='PAYMENT_RECEIPT' ORDER BY version DESC LIMIT 1"""

CREATE_PAYMENT_RECEIPT_DOCUMENT_3 = """
UPDATE metalift.contract_payment_receipts SET confirmation_document_id=:document
           WHERE id=:receipt AND confirmation_document_id IS NULL"""

SETTLE_PAYMENT_REQUESTS_1 = """UPDATE metalift.commercial_payment_requests pr SET status='SATISFIED'
           WHERE pr.contract_id=:contract AND pr.status='SENT'
             AND (SELECT COALESCE(sum(r.amount),0)
                  FROM metalift.contract_payment_receipts r
                  WHERE r.contract_id=pr.contract_id AND r.confirmed_at IS NOT NULL)
                 >= pr.cumulative_due"""

REQUIRE_CONTRACT_FINANCE_ACCESS_1 = (
    """SELECT id,sale_id,total_amount,status FROM metalift.contracts WHERE id=:id"""
)

REQUIRE_CONTRACT_FINANCE_ACCESS_2 = """SELECT user_id FROM metalift.staff_responsibilities
           WHERE user_id=:user AND responsibility='ACCOUNTING' AND revoked_at IS NULL"""
