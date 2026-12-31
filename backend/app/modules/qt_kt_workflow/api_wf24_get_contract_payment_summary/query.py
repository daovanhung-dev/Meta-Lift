"""Các câu SQL của API quy trình kỹ thuật."""

SELECT_CONTRACTS_01 = """
SELECT id,sale_id,status,total_amount FROM metalift.contracts WHERE id=:id"""

SELECT_CONTRACT_PAYMENT_RECEIPTS_02 = """
SELECT id,installment,amount,payment_reference AS "paymentReference",
                  evidence_refs AS "evidenceRefs",received_at AS "receivedAt",
                  recorded_by AS "recordedBy",confirmed_at AS "confirmedAt",
                  confirmed_by AS "confirmedBy"
           FROM metalift.contract_payment_receipts WHERE contract_id=:contract
           ORDER BY received_at,id"""
