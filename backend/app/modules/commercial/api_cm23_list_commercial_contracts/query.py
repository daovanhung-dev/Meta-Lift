"""Các câu SQL của API hồ sơ thương mại."""

SELECT_STAFF_RESPONSIBILITIES_01 = """SELECT user_id FROM metalift.staff_responsibilities
           WHERE user_id=:user AND responsibility='ACCOUNTING' AND revoked_at IS NULL"""

SELECT_CONTRACTS_02 = """SELECT c.id,c.sale_id AS "saleId",c.project_id AS "projectId",
                      c.status,c.total_amount AS "totalAmount",
                      cr.customer_name AS "customerName",cr.service_name AS "serviceName"
               FROM metalift.contracts c
               JOIN metalift.contract_creation_requests cr ON cr.id=c.request_id
               WHERE c.status='SIGNED' ORDER BY c.updated_at DESC,c.id"""

SELECT_CONTRACTS_03 = """SELECT c.id,c.sale_id AS "saleId",c.project_id AS "projectId",
                      c.status,c.total_amount AS "totalAmount",
                      cr.customer_name AS "customerName",cr.service_name AS "serviceName"
               FROM metalift.contracts c
               JOIN metalift.contract_creation_requests cr ON cr.id=c.request_id
               WHERE c.status='SIGNED' AND c.sale_id=:sale
               ORDER BY c.updated_at DESC,c.id"""
