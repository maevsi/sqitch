BEGIN;

\set role_service_reccoom_username `cat /run/secrets/postgres-role-service-reccoom-username`
SET LOCAL role.reccoom_username TO :'role_service_reccoom_username';

DO $$
BEGIN
  ASSERT (SELECT pg_catalog.has_table_privilege(current_setting('role.reccoom_username'), 'vibetype.address', 'SELECT'));
  ASSERT (SELECT pg_catalog.has_table_privilege(current_setting('role.reccoom_username'), 'vibetype.preference_event_location', 'SELECT'));
END $$;

ROLLBACK;
