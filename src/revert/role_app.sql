BEGIN;

REVOKE USAGE ON SCHEMA vibetype FROM vibetype_app;

DROP ROLE vibetype_app;

COMMIT;
