BEGIN;

-- in /test/logic/scenario/model/account/policy.sql

SELECT 'vibetype_private.account_unverified_ids()'::regprocedure;

SELECT 1/count(*) FROM pg_catalog.pg_policies WHERE schemaname = 'vibetype' AND tablename = 'account' AND policyname = 'account_select' AND qual LIKE '%account_unverified_ids%';

ROLLBACK;
