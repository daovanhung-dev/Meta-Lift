"""Các câu SQL của API hồ sơ thương mại."""

SELECT_COMMERCIAL_PROFILES_01 = """
SELECT company_name AS "companyName",company_address AS "companyAddress",
                  tax_code AS "taxCode",representative,bank_name AS "bankName",
                  bank_account_name AS "bankAccountName",
                  bank_account_number AS "bankAccountNumber",updated_at AS "updatedAt"
           FROM metalift.commercial_profiles WHERE id=1"""
