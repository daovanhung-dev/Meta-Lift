"""Các câu SQL của API quy trình kỹ thuật."""

SELECT_CONTRACTS_01 = """SELECT id,project_id,sale_id,status,total_amount
           FROM metalift.contracts WHERE id=:id FOR UPDATE"""

SELECT_CONTRACT_PAYMENT_RECEIPTS_02 = """SELECT id,contract_id,installment,amount,confirmed_at
           FROM metalift.contract_payment_receipts WHERE idempotency_key=:key"""

INSERT_CONTRACT_PAYMENT_RECEIPTS_03 = """INSERT INTO metalift.contract_payment_receipts
           (idempotency_key,contract_id,installment,amount,payment_reference,evidence_refs,
            received_at,recorded_by)
           VALUES (:key,:contract,:installment,:amount,:reference,CAST(:evidence AS jsonb),
                   :received,:actor)
           RETURNING id AS "receiptId",installment,amount,received_at AS "receivedAt",
                     confirmed_at AS "confirmedAt" """
