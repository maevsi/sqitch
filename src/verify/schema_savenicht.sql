BEGIN;

\set role_service_savenicht_username `cat /run/secrets/postgres-role-service-savenicht-username`

SET LOCAL role.service_savenicht_username TO :'role_service_savenicht_username';

DO $$
BEGIN
  ASSERT (SELECT pg_catalog.has_schema_privilege(current_setting('role.service_savenicht_username'), 'savenicht', 'USAGE'));
  ASSERT (SELECT pg_catalog.has_schema_privilege(current_setting('role.service_savenicht_username'), 'savenicht', 'CREATE'));
END $$;

ROLLBACK;
