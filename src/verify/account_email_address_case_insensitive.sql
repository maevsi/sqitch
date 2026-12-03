BEGIN;

-- in /test/logic/scenario/model/jwt_create.sql

SELECT 1/count(*) FROM pg_catalog.pg_indexes WHERE schemaname = 'vibetype_private' AND indexname = 'idx_account_email_address_lower';

ROLLBACK;
