BEGIN;

SELECT is_discoverable FROM vibetype.account WHERE false;

DO $$
BEGIN
  ASSERT (SELECT pg_catalog.has_column_privilege('vibetype_account', 'vibetype.account', 'is_discoverable', 'UPDATE'));
  ASSERT (SELECT pg_catalog.has_function_privilege('vibetype_anonymous', 'vibetype.account_search(TEXT)', 'EXECUTE'));
  ASSERT (SELECT pg_catalog.has_function_privilege('vibetype_anonymous', 'vibetype.account_search_match(TEXT)', 'EXECUTE'));
END $$;

ROLLBACK;
