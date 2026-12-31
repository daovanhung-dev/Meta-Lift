"""Các câu SQL của API hồ sơ thương mại."""

INSERT_COMMERCIAL_PROFILES_01 = """INSERT INTO metalift.commercial_profiles
           (id,company_name,company_address,tax_code,representative,bank_name,
            bank_account_name,bank_account_number,updated_by,updated_at)
           VALUES (1,:name,:address,:tax,:representative,:bank,:account_name,:account,:actor,
                   clock_timestamp())
           ON CONFLICT (id) DO UPDATE SET company_name=EXCLUDED.company_name,
             company_address=EXCLUDED.company_address,tax_code=EXCLUDED.tax_code,
             representative=EXCLUDED.representative,bank_name=EXCLUDED.bank_name,
             bank_account_name=EXCLUDED.bank_account_name,
             bank_account_number=EXCLUDED.bank_account_number,updated_by=EXCLUDED.updated_by,
             updated_at=clock_timestamp()
           RETURNING company_name AS "companyName",company_address AS "companyAddress",
             tax_code AS "taxCode",representative,bank_name AS "bankName",
             bank_account_name AS "bankAccountName",bank_account_number AS "bankAccountNumber",
             updated_at AS "updatedAt" """
