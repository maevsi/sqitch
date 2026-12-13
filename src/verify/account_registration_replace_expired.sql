BEGIN;

-- in /test/logic/scenario/model/account_registration.sql

SELECT 1/count(*) FROM pg_catalog.pg_proc WHERE oid = 'vibetype.account_registration(DATE, TEXT, TEXT, UUID, TEXT, TEXT, TEXT)'::regprocedure AND prosrc LIKE '%_expired_account_id%';

ROLLBACK;
