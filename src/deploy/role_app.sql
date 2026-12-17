BEGIN;

\set role_service_postgraphile_username `cat /run/secrets/postgres-role-service-postgraphile-username`

DO $$
BEGIN
  IF NOT EXISTS (SELECT FROM pg_catalog.pg_roles WHERE rolname = 'vibetype_app') THEN
    CREATE ROLE vibetype_app;
  END IF;
END $$;

-- Without inheriting, requests that carry no token and run as the connection role neither gain the app's privileges nor fall under its policies.
GRANT vibetype_app TO :role_service_postgraphile_username WITH INHERIT FALSE, SET TRUE;

GRANT USAGE ON SCHEMA vibetype TO vibetype_app;

COMMIT;
