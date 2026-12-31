"""Các câu SQL của API quy trình kỹ thuật."""

SELECT_CONTRACTS_01 = """
SELECT id,project_id,total_amount FROM metalift.contracts WHERE id=:id FOR UPDATE"""

SELECT_CONTRACT_PAYMENT_RECEIPTS_02 = """
SELECT id,installment,amount,confirmed_at FROM metalift.contract_payment_receipts
           WHERE id=:receipt AND contract_id=:contract FOR UPDATE"""

SELECT_CONTRACT_PAYMENT_RECEIPTS_03 = """SELECT COALESCE(sum(amount),0) AS total
           FROM metalift.contract_payment_receipts
           WHERE contract_id=:contract AND confirmed_at IS NOT NULL"""

UPDATE_CONTRACT_PAYMENT_RECEIPTS_04 = """UPDATE metalift.contract_payment_receipts
           SET confirmed_at=clock_timestamp(),confirmed_by=:actor
           WHERE id=:receipt AND contract_id=:contract AND confirmed_at IS NULL
           RETURNING id AS "receiptId",installment,amount,confirmed_at AS "confirmedAt" """

SELECT_SITES_05 = """SELECT id FROM metalift.sites WHERE project_id=:project"""
