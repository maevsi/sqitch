BEGIN;

-- in /test/logic/scenario/database/email/constraints.sql

SELECT 1/count(*)
FROM pg_catalog.pg_index
WHERE indexrelid = 'vibetype_private.idx_email_address_hash'::regclass
  AND indisunique;

ROLLBACK;
