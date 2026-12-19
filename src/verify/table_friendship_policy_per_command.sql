BEGIN;

DO $$
BEGIN
  ASSERT (SELECT count(*) FROM pg_catalog.pg_policies WHERE schemaname = 'vibetype' AND tablename = 'friendship' AND policyname IN ('friendship_delete', 'friendship_insert', 'friendship_select', 'friendship_update')) = 4;
END $$;

ROLLBACK;
