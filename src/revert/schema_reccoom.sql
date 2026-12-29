BEGIN;

DROP TABLE public.alembic_version;

-- Fails while the recommendation engine still has tables in it.
DROP SCHEMA reccoom;

COMMIT;
