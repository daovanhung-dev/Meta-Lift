BEGIN;

-- Cho phép Admin lưu Lead chưa được phân cho Sale.
ALTER TABLE metalift.leads ALTER COLUMN sale_id DROP NOT NULL;

COMMIT;
