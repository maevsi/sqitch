\echo test_schema_reccoom...

BEGIN;

-- The recommendation engine's migrations run as its role, see https://github.com/maevsi/reccoom/tree/main/src/migrations.
SET LOCAL ROLE reccoom;

SAVEPOINT migrate;
DO $$
BEGIN
  CREATE EXTENSION IF NOT EXISTS vector;
  CREATE TABLE reccoom.test (embeddings public.vector(3) NOT NULL);
  CREATE INDEX ON reccoom.test USING hnsw (embeddings public.vector_cosine_ops);
  INSERT INTO reccoom.test VALUES ('[1,2,3]');
  PERFORM embeddings OPERATOR(public.<=>) '[3,2,1]' FROM reccoom.test;
  INSERT INTO public.alembic_version VALUES ('test');
END $$;
ROLLBACK TO SAVEPOINT migrate;

SAVEPOINT public_denied;
DO $$
BEGIN
  BEGIN
    CREATE TABLE public.test (id INTEGER);
  EXCEPTION WHEN insufficient_privilege THEN
    RETURN;
  END;

  RAISE EXCEPTION 'Test failed: the recommendation engine can create tables in the public schema.';
END $$;
ROLLBACK TO SAVEPOINT public_denied;

ROLLBACK;
