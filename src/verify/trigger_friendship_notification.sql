BEGIN;

DO $$
BEGIN
  ASSERT (SELECT count(*) FROM pg_catalog.pg_trigger WHERE tgrelid = 'vibetype.friendship'::regclass AND tgname IN ('notification_accepted', 'notification_requested')) = 2;
END $$;

ROLLBACK;
