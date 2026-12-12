BEGIN;

\set role_service_savenicht_username `cat /run/secrets/postgres-role-service-savenicht-username`

-- The savenicht tables in this schema are owned by Alembic, so the schema is not created by the
-- role's change in a deployed database; creating it conditionally keeps the migration idempotent.
CREATE SCHEMA IF NOT EXISTS savenicht;

COMMENT ON SCHEMA savenicht IS 'Contains the tables of the savenicht extraction worker and is not used by PostGraphile.';

GRANT USAGE, CREATE ON SCHEMA savenicht TO :"role_service_savenicht_username";

COMMIT;
