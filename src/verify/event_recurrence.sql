BEGIN;

SELECT recurrence_dates,
       recurrence_exception_dates,
       recurrence_rule
FROM vibetype.event WHERE FALSE;

SELECT 1/(COUNT(*) = 4)::INTEGER
FROM pg_constraint
WHERE conrelid = 'vibetype.event'::regclass
  AND conname IN ('event_recurrence_dates_check', 'event_recurrence_exception_dates_check', 'event_recurrence_rule_check', 'event_recurrence_rule_until_count_check');

DO $$
BEGIN
  ASSERT (SELECT pg_catalog.has_column_privilege('vibetype_account', 'vibetype.event', 'recurrence_dates', 'INSERT'));
  ASSERT (SELECT pg_catalog.has_column_privilege('vibetype_account', 'vibetype.event', 'recurrence_exception_dates', 'INSERT'));
  ASSERT (SELECT pg_catalog.has_column_privilege('vibetype_account', 'vibetype.event', 'recurrence_rule', 'INSERT'));
  ASSERT (SELECT pg_catalog.has_column_privilege('vibetype_account', 'vibetype.event', 'recurrence_dates', 'UPDATE'));
  ASSERT (SELECT pg_catalog.has_column_privilege('vibetype_account', 'vibetype.event', 'recurrence_exception_dates', 'UPDATE'));
  ASSERT (SELECT pg_catalog.has_column_privilege('vibetype_account', 'vibetype.event', 'recurrence_rule', 'UPDATE'));
  ASSERT NOT (SELECT pg_catalog.has_column_privilege('vibetype_anonymous', 'vibetype.event', 'recurrence_rule', 'INSERT'));
  ASSERT NOT (SELECT pg_catalog.has_column_privilege('vibetype_anonymous', 'vibetype.event', 'recurrence_rule', 'UPDATE'));
END $$;

ROLLBACK;
