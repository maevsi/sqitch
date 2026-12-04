\echo test_account_password_reset_request...

BEGIN;

SAVEPOINT function_privileges_for_roles;
DO $$
BEGIN
  IF NOT (SELECT pg_catalog.has_function_privilege('vibetype_account', 'vibetype.account_password_reset_request(TEXT, TEXT, TEXT)', 'EXECUTE')) THEN
    RAISE EXCEPTION 'Test function_privileges_for_roles failed: vibetype_account does not have EXECUTE privilege';
  END IF;

  IF NOT (SELECT pg_catalog.has_function_privilege('vibetype_anonymous', 'vibetype.account_password_reset_request(TEXT, TEXT, TEXT)', 'EXECUTE')) THEN
    RAISE EXCEPTION 'Test function_privileges_for_roles failed: vibetype_anonymous does not have EXECUTE privilege';
  END IF;
END $$;
ROLLBACK TO SAVEPOINT function_privileges_for_roles;

SAVEPOINT account_password_reset_request;
DO $$
BEGIN
  PERFORM vibetype_test.account_registration_verified('username', 'email@example.com');
  PERFORM vibetype.account_password_reset_request('email@example.com', 'en', 'Europe/Berlin');

  IF vibetype_test.account_password_reset_verification_get('email@example.com') IS NULL THEN
    RAISE EXCEPTION 'Test failed: password reset verification not set';
  END IF;
END $$;
ROLLBACK TO SAVEPOINT account_password_reset_request;

SAVEPOINT time_zone_omitted;
DO $$
BEGIN
  PERFORM vibetype_test.account_registration_verified('username', 'email@example.com');
  PERFORM vibetype.account_password_reset_request('email@example.com', 'en');

  IF vibetype_test.account_password_reset_verification_get('email@example.com') IS NULL THEN
    RAISE EXCEPTION 'Test failed: password reset verification not set when the time zone is omitted';
  END IF;
END $$;
ROLLBACK TO SAVEPOINT time_zone_omitted;

SAVEPOINT time_zone_explicit_null;
DO $$
BEGIN
  PERFORM vibetype_test.account_registration_verified('username', 'email@example.com');
  PERFORM vibetype.account_password_reset_request('email@example.com', 'en', NULL);

  IF vibetype_test.account_password_reset_verification_get('email@example.com') IS NOT NULL THEN
    RAISE EXCEPTION 'Test failed: password reset verification set despite an explicit NULL time zone (function is STRICT)';
  END IF;
END $$;
ROLLBACK TO SAVEPOINT time_zone_explicit_null;

SAVEPOINT unknown_email_address;
DO $$
BEGIN
  PERFORM vibetype.account_password_reset_request('unknown@example.com', 'en');
END $$;
ROLLBACK TO SAVEPOINT unknown_email_address;

SAVEPOINT email_case_insensitive;
DO $$
BEGIN
  PERFORM vibetype_test.account_registration_verified('username', 'email@example.com');
  PERFORM vibetype.account_password_reset_request('EMail@Example.COM', 'en');

  IF vibetype_test.account_password_reset_verification_get('email@example.com') IS NULL THEN
    RAISE EXCEPTION 'Test failed: password reset verification not set for a differently cased email address';
  END IF;
END $$;
ROLLBACK TO SAVEPOINT email_case_insensitive;

SAVEPOINT email_case_duplicates_rejected;
DO $$
BEGIN
  PERFORM vibetype_test.account_registration_verified('username-lower', 'email@example.com');
  PERFORM vibetype_test.account_registration_verified('username-upper', 'email2@example.com');

  BEGIN
    PERFORM vibetype_test.account_email_address_set('username-upper', 'EMAIL@example.com');
    RAISE EXCEPTION 'Test failed: an email address differing only in case was accepted';
  EXCEPTION WHEN unique_violation THEN
    NULL;
  END;
END $$;
ROLLBACK TO SAVEPOINT email_case_duplicates_rejected;

SAVEPOINT rate_limit_known_address;
DO $$
BEGIN
  PERFORM vibetype_test.account_registration_verified('username', 'email@example.com');

  FOR i IN 1..3 LOOP
    PERFORM vibetype.account_password_reset_request('email@example.com', 'en');
  END LOOP;

  BEGIN
    PERFORM vibetype.account_password_reset_request('EMail@Example.com', 'en');
    RAISE EXCEPTION 'Test failed: The fourth request within the window should have been rate limited';
  EXCEPTION WHEN SQLSTATE 'VTRLE' THEN
    NULL;
  END;
END $$;
ROLLBACK TO SAVEPOINT rate_limit_known_address;

SAVEPOINT rate_limit_unknown_address;
DO $$
BEGIN
  FOR i IN 1..3 LOOP
    PERFORM vibetype.account_password_reset_request('unknown@example.com', 'en');
  END LOOP;

  BEGIN
    PERFORM vibetype.account_password_reset_request('unknown@example.com', 'en');
    RAISE EXCEPTION 'Test failed: The fourth request for an unknown address should have been rate limited';
  EXCEPTION WHEN SQLSTATE 'VTRLE' THEN
    NULL;
  END;

  IF vibetype_test.rate_limit_keys('account_password_reset_request') <> ARRAY[encode(sha256(convert_to('unknown@example.com', 'UTF8')), 'hex')] THEN
    RAISE EXCEPTION 'Test failed: The stored key should be the hash of the lowercased address';
  END IF;
END $$;
ROLLBACK TO SAVEPOINT rate_limit_unknown_address;

SAVEPOINT rate_limit_other_address_unaffected;
DO $$
BEGIN
  PERFORM vibetype_test.account_registration_verified('username', 'email@example.com');

  FOR i IN 1..3 LOOP
    PERFORM vibetype.account_password_reset_request('email@example.com', 'en');
  END LOOP;

  PERFORM vibetype.account_password_reset_request('other@example.com', 'en');
END $$;
ROLLBACK TO SAVEPOINT rate_limit_other_address_unaffected;

SAVEPOINT rate_limit_window_expires;
DO $$
BEGIN
  PERFORM vibetype_test.account_registration_verified('username', 'email@example.com');

  FOR i IN 1..3 LOOP
    PERFORM vibetype.account_password_reset_request('email@example.com', 'en');
  END LOOP;

  PERFORM vibetype_test.rate_limit_age(INTERVAL '14 minutes');

  BEGIN
    PERFORM vibetype.account_password_reset_request('email@example.com', 'en');
    RAISE EXCEPTION 'Test failed: The window of 15 minutes should not have passed yet';
  EXCEPTION WHEN SQLSTATE 'VTRLE' THEN
    NULL;
  END;

  PERFORM vibetype_test.rate_limit_age(INTERVAL '2 minutes');

  PERFORM vibetype.account_password_reset_request('email@example.com', 'en');
END $$;
ROLLBACK TO SAVEPOINT rate_limit_window_expires;

ROLLBACK;
