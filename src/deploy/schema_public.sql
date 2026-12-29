BEGIN;

\set role_service_debezium_username `cat /run/secrets/postgres-role-service-debezium-username`
\set role_service_reccoom_username `cat /run/secrets/postgres-role-service-reccoom-username`
\set role_service_vibetype_username `cat /run/secrets/postgres-role-service-vibetype-username`

CREATE SCHEMA vibetype;

COMMENT ON SCHEMA vibetype IS 'Is used by PostGraphile.';

GRANT USAGE ON SCHEMA vibetype TO
  vibetype_anonymous,
  vibetype_account,
  :role_service_debezium_username,
  :role_service_reccoom_username,
  :role_service_vibetype_username;

-- Extensions live in `public`, which SECURITY DEFINER functions keep on their search path.
REVOKE CREATE ON SCHEMA public FROM PUBLIC;

COMMIT;
