BEGIN;

\set role_service_reccoom_username `cat /run/secrets/postgres-role-service-reccoom-username`

-- The recommendation engine manages the tables in this schema with its own migrations, for which its role has to own them.
-- Both the schema and the tables exist already where those migrations ran as superuser.
CREATE SCHEMA IF NOT EXISTS reccoom;

COMMENT ON SCHEMA reccoom IS 'Is used by the recommendation engine.';

ALTER SCHEMA reccoom OWNER TO :"role_service_reccoom_username";

-- The migrations keep their version here, but their role may not create anything in `public`.
CREATE TABLE IF NOT EXISTS public.alembic_version (
  version_num VARCHAR(32) NOT NULL,
  CONSTRAINT alembic_version_pkc PRIMARY KEY (version_num)
);

COMMENT ON TABLE public.alembic_version IS 'The version of the recommendation engine''s migrations.';

ALTER TABLE public.alembic_version OWNER TO :"role_service_reccoom_username";

SELECT format('ALTER TABLE %s OWNER TO %I', oid::regclass, :'role_service_reccoom_username')
FROM pg_catalog.pg_class
WHERE relnamespace = 'reccoom'::regnamespace AND relkind = 'r'\gexec

COMMIT;
