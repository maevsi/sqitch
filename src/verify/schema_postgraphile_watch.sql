BEGIN;

DO $$
BEGIN
  ASSERT (SELECT count(*) = 2 FROM pg_catalog.pg_event_trigger WHERE evtname IN ('postgraphile_watch_ddl', 'postgraphile_watch_drop') AND evtenabled = 'O');
END $$;

ROLLBACK;
