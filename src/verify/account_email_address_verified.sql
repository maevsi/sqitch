BEGIN;

-- in /test/logic/scenario/model/account/policy.sql

SELECT email_address_verified FROM vibetype.account WHERE FALSE;

SELECT 'vibetype_private.trigger_account_email_address_verified()'::regprocedure;

SELECT 1/count(*) FROM pg_catalog.pg_policies WHERE schemaname = 'vibetype' AND tablename = 'account' AND policyname = 'account_select' AND qual LIKE '%email_address_verified%';

ROLLBACK;
