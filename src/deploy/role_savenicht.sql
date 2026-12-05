BEGIN;

\set role_service_savenicht_password `cat /run/secrets/postgres-role-service-savenicht-password`
\set role_service_savenicht_username `cat /run/secrets/postgres-role-service-savenicht-username`

SET LOCAL role.service_savenicht_password TO :'role_service_savenicht_password';
SET LOCAL role.service_savenicht_username TO :'role_service_savenicht_username';

DO $$
DECLARE
  _username text := current_setting('role.service_savenicht_username');
  _options text := format('LOGIN PASSWORD %L NOINHERIT', current_setting('role.service_savenicht_password'));
BEGIN
  IF EXISTS (SELECT FROM pg_catalog.pg_roles WHERE rolname = _username) THEN
    EXECUTE format('ALTER ROLE %I %s', _username, _options);
  ELSE
    EXECUTE format('CREATE ROLE %I %s', _username, _options);
  END IF;
END $$;

-- The extraction tables in this schema are owned by Alembic, so the schema is not created here in a
-- deployed database; creating it conditionally keeps the role self-sufficient and the migration idempotent.
CREATE SCHEMA IF NOT EXISTS vibetype_private;

GRANT USAGE ON SCHEMA vibetype_private TO :"role_service_savenicht_username";

COMMENT ON ROLE :"role_service_savenicht_username" IS 'Service role for the savenicht extraction worker.';

COMMIT;
