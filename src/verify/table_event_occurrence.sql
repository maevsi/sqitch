BEGIN;

SELECT id,
       "end",
       event_id,
       is_cancelled,
       recurrence_id,
       start,
       created_at
FROM vibetype.event_occurrence WHERE FALSE;

SELECT 1/(COUNT(*) = 2)::INTEGER
FROM pg_indexes
WHERE schemaname = 'vibetype' AND indexname IN ('idx_event_occurrence_event_id_start', 'idx_event_occurrence_start');

SELECT 1/(COUNT(*) = 4)::INTEGER
FROM pg_policies
WHERE schemaname = 'vibetype' AND tablename = 'event_occurrence';

ROLLBACK;

BEGIN;

\set role_service_vibetype_username `cat /run/secrets/postgres-role-service-vibetype-username`
SET local role.vibetype_username TO :'role_service_vibetype_username';

DO $$
BEGIN
  ASSERT (SELECT pg_catalog.has_table_privilege('vibetype_account', 'vibetype.event_occurrence', 'SELECT'));
  ASSERT (SELECT pg_catalog.has_table_privilege('vibetype_account', 'vibetype.event_occurrence', 'DELETE'));
  ASSERT (SELECT pg_catalog.has_column_privilege('vibetype_account', 'vibetype.event_occurrence', 'event_id', 'INSERT'));
  ASSERT (SELECT pg_catalog.has_column_privilege('vibetype_account', 'vibetype.event_occurrence', 'recurrence_id', 'INSERT'));
  ASSERT NOT (SELECT pg_catalog.has_column_privilege('vibetype_account', 'vibetype.event_occurrence', 'id', 'INSERT'));
  ASSERT NOT (SELECT pg_catalog.has_column_privilege('vibetype_account', 'vibetype.event_occurrence', 'created_at', 'INSERT'));
  ASSERT (SELECT pg_catalog.has_column_privilege('vibetype_account', 'vibetype.event_occurrence', 'is_cancelled', 'UPDATE'));
  ASSERT (SELECT pg_catalog.has_column_privilege('vibetype_account', 'vibetype.event_occurrence', 'start', 'UPDATE'));
  ASSERT NOT (SELECT pg_catalog.has_column_privilege('vibetype_account', 'vibetype.event_occurrence', 'event_id', 'UPDATE'));
  ASSERT NOT (SELECT pg_catalog.has_column_privilege('vibetype_account', 'vibetype.event_occurrence', 'recurrence_id', 'UPDATE'));
  ASSERT (SELECT pg_catalog.has_table_privilege('vibetype_anonymous', 'vibetype.event_occurrence', 'SELECT'));
  ASSERT NOT (SELECT pg_catalog.has_table_privilege('vibetype_anonymous', 'vibetype.event_occurrence', 'INSERT'));
  ASSERT NOT (SELECT pg_catalog.has_table_privilege('vibetype_anonymous', 'vibetype.event_occurrence', 'UPDATE'));
  ASSERT NOT (SELECT pg_catalog.has_table_privilege('vibetype_anonymous', 'vibetype.event_occurrence', 'DELETE'));
  ASSERT NOT (SELECT pg_catalog.has_table_privilege(current_setting('role.vibetype_username'), 'vibetype.event_occurrence', 'SELECT'));
  ASSERT NOT (SELECT pg_catalog.has_table_privilege(current_setting('role.vibetype_username'), 'vibetype.event_occurrence', 'INSERT'));
END $$;

ROLLBACK;
