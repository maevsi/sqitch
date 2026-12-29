BEGIN;

\set role_service_debezium_username `cat /run/secrets/postgres-role-service-debezium-username`

SET LOCAL role.service_debezium_username TO :'role_service_debezium_username';

DO $$
BEGIN
  ASSERT (SELECT pg_catalog.pg_has_role(current_setting('role.service_debezium_username'), 'USAGE'));
END $$;

ROLLBACK;
