BEGIN;

\set role_service_reccoom_username `cat /run/secrets/postgres-role-service-reccoom-username`

SET LOCAL role.service_reccoom_username TO :'role_service_reccoom_username';

DO $$
DECLARE
  _username name := current_setting('role.service_reccoom_username');
BEGIN
  ASSERT (SELECT nspowner = to_regrole(quote_ident(_username)) FROM pg_catalog.pg_namespace WHERE nspname = 'reccoom');
  ASSERT (SELECT relowner = to_regrole(quote_ident(_username)) FROM pg_catalog.pg_class WHERE oid = 'public.alembic_version'::regclass);
  ASSERT NOT EXISTS (
    SELECT FROM pg_catalog.pg_class
    WHERE relnamespace = 'reccoom'::regnamespace AND relkind = 'r' AND relowner <> to_regrole(quote_ident(_username))
  );
END $$;

ROLLBACK;
