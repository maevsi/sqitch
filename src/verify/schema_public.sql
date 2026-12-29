BEGIN;

\set role_service_debezium_username `cat /run/secrets/postgres-role-service-debezium-username`
SET local role.debezium_username TO :'role_service_debezium_username';
\set role_service_reccoom_username `cat /run/secrets/postgres-role-service-reccoom-username`
SET local role.reccoom_username TO :'role_service_reccoom_username';
\set role_service_vibetype_username `cat /run/secrets/postgres-role-service-vibetype-username`
SET local role.vibetype_username TO :'role_service_vibetype_username';

DO $$
BEGIN
  ASSERT (SELECT pg_catalog.has_schema_privilege('vibetype_account', 'vibetype', 'USAGE'));
  ASSERT (SELECT pg_catalog.has_schema_privilege('vibetype_anonymous', 'vibetype', 'USAGE'));
  ASSERT (SELECT pg_catalog.has_schema_privilege(current_setting('role.reccoom_username'), 'vibetype', 'USAGE'));
  ASSERT (SELECT pg_catalog.has_schema_privilege(current_setting('role.vibetype_username'), 'vibetype', 'USAGE'));
  ASSERT (SELECT pg_catalog.has_schema_privilege(current_setting('role.debezium_username'), 'vibetype', 'USAGE'));
END $$;

ROLLBACK;
