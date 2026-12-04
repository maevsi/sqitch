BEGIN;

DO $$
BEGIN
  ASSERT (SELECT pg_catalog.has_column_privilege('vibetype_account', 'vibetype.achievement', 'account_id', 'INSERT'));
  ASSERT (SELECT pg_catalog.has_column_privilege('vibetype_account', 'vibetype.achievement', 'achievement', 'INSERT'));
  ASSERT NOT (SELECT pg_catalog.has_column_privilege('vibetype_account', 'vibetype.achievement', 'level', 'INSERT'));
  ASSERT (SELECT pg_catalog.has_table_privilege('vibetype_account', 'vibetype.achievement', 'DELETE'));
  ASSERT NOT (SELECT pg_catalog.has_table_privilege('vibetype_anonymous', 'vibetype.achievement', 'INSERT'));
  ASSERT NOT (SELECT pg_catalog.has_table_privilege('vibetype_anonymous', 'vibetype.achievement', 'DELETE'));
END $$;

ROLLBACK;
