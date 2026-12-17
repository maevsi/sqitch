BEGIN;

-- in /test/logic/scenario/model/app_access.sql

SELECT 'vibetype_private.app_event_ids()'::regprocedure;

SELECT 1/count(*) FROM pg_catalog.pg_policies WHERE schemaname = 'vibetype' AND policyname IN ('attendance_select_app', 'contact_select_app', 'event_select_app', 'guest_select_app');

ROLLBACK;
