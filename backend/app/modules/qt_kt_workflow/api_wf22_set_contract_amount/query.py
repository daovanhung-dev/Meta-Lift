"""Các câu SQL của API quy trình kỹ thuật."""

SELECT_CONTRACTS_01 = """SELECT id,project_id,sale_id,status,total_amount
           FROM metalift.contracts WHERE id=:id FOR UPDATE"""

SELECT_CONTRACT_PAYMENT_RECEIPTS_02 = """
SELECT COALESCE(sum(amount),0) AS total
FROM metalift.contract_payment_receipts WHERE contract_id=:id"""

UPDATE_CONTRACTS_03 = """UPDATE metalift.contracts SET total_amount=:amount,
           updated_at=clock_timestamp() WHERE id=:id"""
