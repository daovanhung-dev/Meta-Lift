"""Các câu SQL của API hồ sơ thương mại."""

INSERT_COMMERCIAL_PROFILES_01 = """
INSERT INTO metalift.commercial_profiles
    (id, company_name, company_address, tax_code, representative, contact_info,
     bank_name, bank_account_name, bank_account_number, updated_by, updated_at)
VALUES (1, :name, :address, :tax, :representative, :contact_info, '', '', '', :actor,
        clock_timestamp())
ON CONFLICT (id) DO UPDATE SET
    company_name = EXCLUDED.company_name,
    company_address = EXCLUDED.company_address,
    tax_code = EXCLUDED.tax_code,
    representative = EXCLUDED.representative,
    contact_info = EXCLUDED.contact_info,
    bank_name = '',
    bank_account_name = '',
    bank_account_number = '',
    updated_by = EXCLUDED.updated_by,
    updated_at = clock_timestamp()
RETURNING company_name AS "companyName",
          company_address AS "companyAddress",
          tax_code AS "taxCode",
          representative,
          contact_info AS "contactInfo",
          updated_at AS "updatedAt"
"""
