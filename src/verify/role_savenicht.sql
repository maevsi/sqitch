BEGIN;

\set role_service_savenicht_username `cat /run/secrets/postgres-role-service-savenicht-username`

SET LOCAL role.service_savenicht_username TO :'role_service_savenicht_username';

DO $$
BEGIN
  ASSERT (SELECT rolcanlogin AND NOT rolinherit
          FROM pg_catalog.pg_roles
          WHERE rolname = current_setting('role.service_savenicht_username'));
END $$;

ROLLBACK;
