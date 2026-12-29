BEGIN;

\set role_service_debezium_username `cat /run/secrets/postgres-role-service-debezium-username`
SET local role.debezium_username TO :'role_service_debezium_username';

DO $$
BEGIN
  ASSERT NOT (SELECT pg_catalog.has_schema_privilege('vibetype_account', 'vibetype_private', 'USAGE'));
  ASSERT NOT (SELECT pg_catalog.has_schema_privilege('vibetype_anonymous', 'vibetype_private', 'USAGE'));
  ASSERT (SELECT pg_catalog.has_schema_privilege(current_setting('role.debezium_username'), 'vibetype_private', 'USAGE'));
END $$;

ROLLBACK;
