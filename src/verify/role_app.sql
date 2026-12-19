BEGIN;

\set role_service_postgraphile_username `cat /run/secrets/postgres-role-service-postgraphile-username`
SET local role.vibetype_postgraphile_username TO :'role_service_postgraphile_username';

DO $$
BEGIN
  ASSERT (SELECT pg_catalog.pg_has_role(current_setting('role.vibetype_postgraphile_username'), 'vibetype_app', 'SET'));
  ASSERT NOT (SELECT pg_catalog.pg_has_role(current_setting('role.vibetype_postgraphile_username'), 'vibetype_app', 'USAGE'));
END $$;

ROLLBACK;
