BEGIN;

\set role_service_debezium_password `cat /run/secrets/postgres-role-service-debezium-password`
\set role_service_debezium_username `cat /run/secrets/postgres-role-service-debezium-username`

SET LOCAL role.service_debezium_password TO :'role_service_debezium_password';
SET LOCAL role.service_debezium_username TO :'role_service_debezium_username';

DO $$
DECLARE
  _username text := current_setting('role.service_debezium_username');
  _options text := format('LOGIN PASSWORD %L BYPASSRLS REPLICATION', current_setting('role.service_debezium_password'));
BEGIN
  IF EXISTS (SELECT FROM pg_catalog.pg_roles WHERE rolname = _username) THEN
    EXECUTE format('ALTER ROLE %I %s', _username, _options);
  ELSE
    EXECUTE format('CREATE ROLE %I %s', _username, _options);
  END IF;
END $$;

COMMIT;
