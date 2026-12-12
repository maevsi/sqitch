BEGIN;

\set role_service_savenicht_username `cat /run/secrets/postgres-role-service-savenicht-username`

-- The tables in this schema are owned by Alembic, which may still be running against this database.
-- Revoke the role's privileges instead of dropping the schema, so that a schema with objects stays.
REVOKE USAGE, CREATE ON SCHEMA savenicht FROM :"role_service_savenicht_username";

COMMIT;
