BEGIN;

SELECT 'vibetype_private.trigger_report_notification()'::regprocedure;

DO $$
BEGIN
  ASSERT (SELECT EXISTS (SELECT 1 FROM pg_catalog.pg_trigger WHERE tgrelid = 'vibetype.report'::regclass AND tgname = 'notification'));
END $$;

ROLLBACK;
