\echo test_account_registration...

BEGIN;

SAVEPOINT function_privileges_for_roles;
DO $$
BEGIN
  IF NOT (SELECT pg_catalog.has_function_privilege('vibetype_account', 'vibetype.account_registration(DATE, TEXT, TEXT, UUID, TEXT, TEXT, TEXT)', 'EXECUTE')) THEN
    RAISE EXCEPTION 'Test function_privileges_for_roles failed: vibetype_account does not have EXECUTE privilege';
  END IF;

  IF NOT (SELECT pg_catalog.has_function_privilege('vibetype_anonymous', 'vibetype.account_registration(DATE, TEXT, TEXT, UUID, TEXT, TEXT, TEXT)', 'EXECUTE')) THEN
    RAISE EXCEPTION 'Test function_privileges_for_roles failed: vibetype_anonymous does not have EXECUTE privilege';
  END IF;
END $$;
ROLLBACK TO SAVEPOINT function_privileges_for_roles;

SAVEPOINT account_registration;
DO $$
DECLARE
  _legal_term_id UUID;
BEGIN
  _legal_term_id := vibetype_test.legal_term_select_by_singleton();
  PERFORM vibetype.account_registration('1970-01-01', 'email@example.com', 'en', _legal_term_id, 'password', 'username');
END $$;
ROLLBACK TO SAVEPOINT account_registration;

SAVEPOINT birth_date_age;
DO $$
DECLARE
  _legal_term_id UUID;
BEGIN
  _legal_term_id := vibetype_test.legal_term_select_by_singleton();
  PERFORM vibetype.account_registration(CURRENT_DATE, 'email@example.com', 'en', _legal_term_id, 'password', 'username');
  RAISE EXCEPTION 'Test failed: Birth date age not enforced';
EXCEPTION WHEN SQLSTATE 'VTBDA' THEN
  NULL;
END $$;
ROLLBACK TO SAVEPOINT birth_date_age;

SAVEPOINT password_length;
DO $$
DECLARE
  _legal_term_id UUID;
BEGIN
  _legal_term_id := vibetype_test.legal_term_select_by_singleton();
  PERFORM vibetype.account_registration('1970-01-01', 'email@example.com', 'en', _legal_term_id, 'short', 'username');
  RAISE EXCEPTION 'Test failed: Password length not enforced';
EXCEPTION WHEN SQLSTATE 'VTPLL' THEN
  NULL;
END $$;
ROLLBACK TO SAVEPOINT password_length;

SAVEPOINT username_uniqueness;
DO $$
DECLARE
  _legal_term_id UUID;
BEGIN
  _legal_term_id := vibetype_test.legal_term_select_by_singleton();
  PERFORM vibetype.account_registration('1970-01-01', 'diff@example.com', 'en', _legal_term_id, 'password', 'username-duplicate');
  PERFORM vibetype.account_registration('1970-01-01', 'erent@example.com', 'en', _legal_term_id, 'password', 'username-duplicate');
  RAISE EXCEPTION 'Test failed: Duplicate username not enforced';
EXCEPTION WHEN SQLSTATE 'VTAUV' THEN
  NULL;
END $$;
ROLLBACK TO SAVEPOINT username_uniqueness;

SAVEPOINT username_uniqueness_case;
DO $$
DECLARE
  _legal_term_id UUID;
BEGIN
  _legal_term_id := vibetype_test.legal_term_select_by_singleton();
  PERFORM vibetype.account_registration('1970-01-01', 'case-a@example.com', 'en', _legal_term_id, 'password', 'case-user');
  PERFORM vibetype.account_registration('1970-01-01', 'case-b@example.com', 'en', _legal_term_id, 'password', 'Case-User');
  RAISE EXCEPTION 'Test failed: Username differing only in case not rejected';
EXCEPTION WHEN SQLSTATE 'VTAUV' THEN
  NULL;
END $$;
ROLLBACK TO SAVEPOINT username_uniqueness_case;

-- The connection role cannot write accounts directly, so the unique index that backs the check is inspected instead.
SAVEPOINT username_uniqueness_case_index;
DO $$
BEGIN
  IF NOT EXISTS (
    SELECT 1
    FROM pg_index
    JOIN pg_class ON pg_class.oid = pg_index.indexrelid
    WHERE pg_class.relname = 'idx_account_username_lower'
      AND pg_index.indrelid = 'vibetype.account'::regclass
      AND pg_index.indisunique
      AND pg_get_indexdef(pg_index.indexrelid) LIKE '%(lower(username))%'
  ) THEN
    RAISE EXCEPTION 'Test failed: Unique index on lower(username) missing';
  END IF;
END $$;
ROLLBACK TO SAVEPOINT username_uniqueness_case_index;

SAVEPOINT username_distinct_case;
DO $$
DECLARE
  _legal_term_id UUID;
BEGIN
  _legal_term_id := vibetype_test.legal_term_select_by_singleton();
  PERFORM vibetype.account_registration('1970-01-01', 'dist-a@example.com', 'en', _legal_term_id, 'password', 'distinct-one');
  PERFORM vibetype.account_registration('1970-01-01', 'dist-b@example.com', 'en', _legal_term_id, 'password', 'Distinct-Two');
END $$;
ROLLBACK TO SAVEPOINT username_distinct_case;

SAVEPOINT email_uniqueness;
DO $$
DECLARE
  _legal_term_id UUID;
BEGIN
  _legal_term_id := vibetype_test.legal_term_select_by_singleton();
  PERFORM vibetype.account_registration('1970-01-01', 'duplicate@example.com', 'en', _legal_term_id, 'password', 'username-diff');
  PERFORM vibetype.account_registration('1970-01-01', 'duplicate@example.com', 'en', _legal_term_id, 'password', 'username-erent');
END $$;
ROLLBACK TO SAVEPOINT email_uniqueness;

SAVEPOINT email_uniqueness_case_insensitive;
DO $$
DECLARE
  _legal_term_id UUID;
BEGIN
  _legal_term_id := vibetype_test.legal_term_select_by_singleton();
  PERFORM vibetype.account_registration('1970-01-01', 'duplicate@example.com', 'en', _legal_term_id, 'password', 'username-diff');
  PERFORM vibetype.account_registration('1970-01-01', 'Duplicate@Example.COM', 'en', _legal_term_id, 'password', 'username-erent');

  IF vibetype_test.account_count_by_email_address_lower('duplicate@example.com') <> 1 THEN
    RAISE EXCEPTION 'Test failed: an email address differing only in case should not have created a second account';
  END IF;

  IF EXISTS (SELECT 1 FROM vibetype.account WHERE username = 'username-erent') THEN
    RAISE EXCEPTION 'Test failed: the duplicate registration should have returned silently';
  END IF;
END $$;
ROLLBACK TO SAVEPOINT email_uniqueness_case_insensitive;

SAVEPOINT username_null;
DO $$
DECLARE
  _legal_term_id UUID;
BEGIN
  _legal_term_id := vibetype_test.legal_term_select_by_singleton();
  PERFORM vibetype.account_registration('1970-01-01', 'email@example.com', 'en', _legal_term_id, 'password', NULL);
  RAISE EXCEPTION 'Test failed: NULL username allowed';
EXCEPTION WHEN OTHERS THEN
  NULL;
END $$;
ROLLBACK TO SAVEPOINT username_null;

SAVEPOINT username_length;
DO $$
DECLARE
  _legal_term_id UUID;
BEGIN
  _legal_term_id := vibetype_test.legal_term_select_by_singleton();
  PERFORM vibetype.account_registration('1970-01-01', 'email@example.com', 'en', _legal_term_id, 'password', '');
  RAISE EXCEPTION 'Test failed: Empty username allowed';
EXCEPTION WHEN OTHERS THEN
  NULL;
END $$;
ROLLBACK TO SAVEPOINT username_length;

SAVEPOINT notification;
DO $$
DECLARE
  _legal_term_id UUID;
  _account_id UUID;
BEGIN
  _legal_term_id := vibetype_test.legal_term_select_by_singleton();
  PERFORM vibetype.account_registration('1970-01-01', 'email@example.com', 'en', _legal_term_id, 'password', 'username-8b973f');

  SELECT id INTO _account_id
  FROM vibetype.account
  WHERE username = 'username-8b973f';

  PERFORM vibetype_test.invoker_set(_account_id);

/* TODO: remove comments when PR "feat(notification)!: inherit invitations" has been merged
  IF NOT EXISTS (
    SELECT 1 FROM vibetype.notification
    WHERE channel = 'account_registration'
      AND payload::jsonb -> 'account' ->> 'username' = 'username-8b973f'
  ) THEN
    RAISE EXCEPTION 'Test failed: Notification not generated';
  END IF;
*/

  PERFORM vibetype_test.invoker_set_previous();

END $$;
ROLLBACK TO SAVEPOINT notification;

SAVEPOINT time_zone;
DO $$
DECLARE
  _legal_term_id UUID;
BEGIN
  _legal_term_id := vibetype_test.legal_term_select_by_singleton();
  PERFORM vibetype.account_registration('1970-01-01', 'email@example.com', 'en', _legal_term_id, 'password', 'username-tz', 'Europe/Berlin');

  IF NOT EXISTS (SELECT 1 FROM vibetype.account WHERE username = 'username-tz') THEN
    RAISE EXCEPTION 'Test failed: account not created when a time zone is given';
  END IF;
END $$;
ROLLBACK TO SAVEPOINT time_zone;

SAVEPOINT time_zone_omitted;
DO $$
DECLARE
  _legal_term_id UUID;
BEGIN
  _legal_term_id := vibetype_test.legal_term_select_by_singleton();
  PERFORM vibetype.account_registration('1970-01-01', 'email@example.com', 'en', _legal_term_id, 'password', 'username-no-tz');

  IF NOT EXISTS (SELECT 1 FROM vibetype.account WHERE username = 'username-no-tz') THEN
    RAISE EXCEPTION 'Test failed: account not created when the time zone is omitted';
  END IF;
END $$;
ROLLBACK TO SAVEPOINT time_zone_omitted;

SAVEPOINT time_zone_explicit_null;
DO $$
DECLARE
  _legal_term_id UUID;
BEGIN
  _legal_term_id := vibetype_test.legal_term_select_by_singleton();
  PERFORM vibetype.account_registration('1970-01-01', 'email@example.com', 'en', _legal_term_id, 'password', 'username-null-tz', NULL);

  IF EXISTS (SELECT 1 FROM vibetype.account WHERE username = 'username-null-tz') THEN
    RAISE EXCEPTION 'Test failed: account created despite an explicit NULL time zone (function is STRICT)';
  END IF;
END $$;
ROLLBACK TO SAVEPOINT time_zone_explicit_null;

SAVEPOINT language;
DO $$
DECLARE
  _legal_term_id UUID;
  _account_id UUID;
BEGIN
  _legal_term_id := vibetype_test.legal_term_select_by_singleton();
  PERFORM vibetype.account_registration('1970-01-01', 'email@example.com', 'de', _legal_term_id, 'password', 'username-lang-de');

  SELECT id INTO _account_id
  FROM vibetype.account
  WHERE username = 'username-lang-de';

  PERFORM vibetype_test.invoker_set(_account_id);

  IF NOT EXISTS (
    SELECT 1
    FROM vibetype.contact c
    WHERE c.account_id = _account_id
      AND c.language = 'de'
  ) THEN
    RAISE EXCEPTION 'Test failed: contact language not set to the registration language';
  END IF;

  PERFORM vibetype_test.invoker_set_previous();
END $$;
ROLLBACK TO SAVEPOINT language;

SAVEPOINT language_invalid;
DO $$
DECLARE
  _legal_term_id UUID;
  _account_id UUID;
BEGIN
  _legal_term_id := vibetype_test.legal_term_select_by_singleton();
  PERFORM vibetype.account_registration('1970-01-01', 'email@example.com', 'fr', _legal_term_id, 'password', 'username-lang-fr');

  SELECT id INTO _account_id
  FROM vibetype.account
  WHERE username = 'username-lang-fr';

  PERFORM vibetype_test.invoker_set(_account_id);

  IF NOT EXISTS (
    SELECT 1
    FROM vibetype.contact c
    WHERE c.account_id = _account_id
      AND c.language IS NULL
  ) THEN
    RAISE EXCEPTION 'Test failed: contact language not left NULL for an unsupported registration language';
  END IF;

  PERFORM vibetype_test.invoker_set_previous();
END $$;
ROLLBACK TO SAVEPOINT language_invalid;

ROLLBACK;
