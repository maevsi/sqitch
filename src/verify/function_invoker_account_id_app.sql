BEGIN;

-- in /test/logic/scenario/model/app_access.sql

SELECT 1/count(*) FROM pg_catalog.pg_proc WHERE oid = 'vibetype.invoker_account_id()'::regprocedure AND prosrc LIKE '%vibetype_app%';

ROLLBACK;
