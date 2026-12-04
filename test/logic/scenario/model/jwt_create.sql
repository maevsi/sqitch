\echo test_jwt_create...

BEGIN;

SAVEPOINT privileges;
DO $$
BEGIN
  IF NOT (SELECT pg_catalog.has_function_privilege('vibetype_account', 'vibetype.jwt_create(TEXT, TEXT)', 'EXECUTE')) THEN
    RAISE EXCEPTION 'Test privileges failed: vibetype_account does not have EXECUTE privilege';
  END IF;

  IF NOT (SELECT pg_catalog.has_function_privilege('vibetype_anonymous', 'vibetype.jwt_create(TEXT, TEXT)', 'EXECUTE')) THEN
    RAISE EXCEPTION 'Test privileges failed: vibetype_anonymous does not have EXECUTE privilege';
  END IF;
END $$;
ROLLBACK TO SAVEPOINT privileges;

SAVEPOINT username_success;
DO $$
DECLARE
  _jwt vibetype.jwt;
BEGIN
  PERFORM vibetype_test.account_registration_verified ('username', 'email@example.com');

  _jwt := vibetype.jwt_create('username', 'password');

  IF _jwt IS NULL THEN
    RAISE EXCEPTION 'Test failed: Authentication should have returned a JWT';
  END IF;

  IF _jwt.username <> 'username' THEN
    RAISE EXCEPTION 'Test failed: JWT contains an incorrect username';
  END IF;
END $$;
ROLLBACK TO SAVEPOINT username_success;

SAVEPOINT username_incorrect;
DO $$
DECLARE
  _jwt vibetype.jwt;

BEGIN
  PERFORM vibetype_test.account_registration_verified ('username', 'email@example.com');

  BEGIN
    _jwt := vibetype.jwt_create('username_incorrect', 'password');
  EXCEPTION WHEN no_data_found THEN
    NULL;
  END;
END $$;
ROLLBACK TO SAVEPOINT username_incorrect;

SAVEPOINT username_password_incorrect;
DO $$
DECLARE
  _jwt vibetype.jwt;
BEGIN
  PERFORM vibetype_test.account_registration_verified ('username', 'email@example.com');

  BEGIN
    _jwt := vibetype.jwt_create('username', 'password_incorrect');
  EXCEPTION WHEN no_data_found THEN
    NULL;
  END;

  IF _jwt IS NOT NULL THEN
    RAISE EXCEPTION 'Test failed: Authentication should not have returned a JWT';
  END IF;
END $$;
ROLLBACK TO SAVEPOINT username_password_incorrect;

SAVEPOINT email_success;
DO $$
DECLARE
  _jwt vibetype.jwt;
BEGIN
  PERFORM vibetype_test.account_registration_verified ('username', 'email@example.com');
  _jwt := vibetype.jwt_create('email@example.com', 'password');

  IF _jwt IS NULL THEN
    RAISE EXCEPTION 'Test failed: Authentication should have returned a JWT';
  END IF;

  IF _jwt.username <> 'username' THEN
    RAISE EXCEPTION 'Test failed: JWT contains an incorrect user name';
  END IF;
END $$;
ROLLBACK TO SAVEPOINT email_success;

SAVEPOINT email_incorrect;
DO $$
DECLARE
  _jwt vibetype.jwt;
BEGIN
  PERFORM vibetype_test.account_registration_verified ('username', 'email@example.com');

  BEGIN
    _jwt := vibetype.jwt_create('email_incorrect@example.com', 'password');
  EXCEPTION WHEN no_data_found THEN
    NULL;
  END;

  IF _jwt IS NOT NULL THEN
    RAISE EXCEPTION 'Test failed: Authentication should not have returned a JWT';
  END IF;
END $$;
ROLLBACK TO SAVEPOINT email_incorrect;

SAVEPOINT email_password_incorrect;
DO $$
DECLARE
  _jwt vibetype.jwt;
BEGIN
  PERFORM vibetype_test.account_registration_verified ('username', 'email@example.com');

  BEGIN
    _jwt := vibetype.jwt_create('email@example.com', 'password_incorrect');
  EXCEPTION WHEN no_data_found THEN
    NULL;
  END;

  IF _jwt IS NOT NULL THEN
    RAISE EXCEPTION 'Test failed: Authentication should not have returned a JWT';
  END IF;
END $$;
ROLLBACK TO SAVEPOINT email_password_incorrect;

SAVEPOINT username_case_insensitive;
DO $$
DECLARE
  _jwt vibetype.jwt;
BEGIN
  PERFORM vibetype_test.account_registration_verified ('username', 'email@example.com');

  _jwt := vibetype.jwt_create('UserName', 'password');

  IF _jwt IS NULL THEN
    RAISE EXCEPTION 'Test failed: Authentication with a differently cased username should have returned a JWT';
  END IF;

  IF _jwt.username <> 'username' THEN
    RAISE EXCEPTION 'Test failed: JWT contains an incorrect username';
  END IF;
END $$;
ROLLBACK TO SAVEPOINT username_case_insensitive;

SAVEPOINT email_case_insensitive;
DO $$
DECLARE
  _jwt vibetype.jwt;
BEGIN
  PERFORM vibetype_test.account_registration_verified ('username', 'email@example.com');

  _jwt := vibetype.jwt_create('EMail@Example.COM', 'password');

  IF _jwt IS NULL THEN
    RAISE EXCEPTION 'Test failed: Authentication with a differently cased email address should have returned a JWT';
  END IF;

  IF _jwt.username <> 'username' THEN
    RAISE EXCEPTION 'Test failed: JWT contains an incorrect username';
  END IF;
END $$;
ROLLBACK TO SAVEPOINT email_case_insensitive;

SAVEPOINT email_not_verified;
DO $$
DECLARE
  _legal_term_id UUID;
BEGIN
  _legal_term_id := vibetype_test.legal_term_select_by_singleton();
  PERFORM vibetype.account_registration('1970-01-01', 'email@example.com', 'en', _legal_term_id, 'password', 'username');

  BEGIN
    PERFORM vibetype.jwt_create('username', 'password');
    RAISE EXCEPTION 'Test failed: Authentication of an unverified account should have raised';
  EXCEPTION WHEN SQLSTATE 'VTAEV' THEN
    NULL;
  END;

  BEGIN
    PERFORM vibetype.jwt_create('EMAIL@example.com', 'password');
    RAISE EXCEPTION 'Test failed: Authentication of an unverified account by email address should have raised';
  EXCEPTION WHEN SQLSTATE 'VTAEV' THEN
    NULL;
  END;
END $$;
ROLLBACK TO SAVEPOINT email_not_verified;

SAVEPOINT email_not_verified_password_incorrect;
DO $$
DECLARE
  _legal_term_id UUID;
BEGIN
  _legal_term_id := vibetype_test.legal_term_select_by_singleton();
  PERFORM vibetype.account_registration('1970-01-01', 'email@example.com', 'en', _legal_term_id, 'password', 'username');

  IF vibetype.jwt_create('username', 'password_incorrect') IS NOT NULL THEN
    RAISE EXCEPTION 'Test failed: Authentication should not have returned a JWT';
  END IF;
END $$;
ROLLBACK TO SAVEPOINT email_not_verified_password_incorrect;

SAVEPOINT throttle_blocks_correct_password;
DO $$
BEGIN
  PERFORM vibetype_test.account_registration_verified ('username', 'email@example.com');

  FOR i IN 1..5 LOOP
    IF vibetype.jwt_create('username', 'password_incorrect') IS NOT NULL THEN
      RAISE EXCEPTION 'Test failed: Authentication should not have returned a JWT';
    END IF;
  END LOOP;

  BEGIN
    PERFORM vibetype.jwt_create('username', 'password');
    RAISE EXCEPTION 'Test failed: The sixth attempt should have been throttled';
  EXCEPTION WHEN SQLSTATE 'VTRLE' THEN
    NULL;
  END;
END $$;
ROLLBACK TO SAVEPOINT throttle_blocks_correct_password;

SAVEPOINT throttle_below_limit;
DO $$
BEGIN
  PERFORM vibetype_test.account_registration_verified ('username', 'email@example.com');

  FOR i IN 1..4 LOOP
    PERFORM vibetype.jwt_create('username', 'password_incorrect');
  END LOOP;

  IF vibetype.jwt_create('username', 'password') IS NULL THEN
    RAISE EXCEPTION 'Test failed: Four failures should not throttle';
  END IF;
END $$;
ROLLBACK TO SAVEPOINT throttle_below_limit;

SAVEPOINT throttle_shared_by_username_and_email;
DO $$
BEGIN
  PERFORM vibetype_test.account_registration_verified ('username', 'email@example.com');

  PERFORM vibetype.jwt_create('username', 'password_incorrect');
  PERFORM vibetype.jwt_create('email@example.com', 'password_incorrect');
  PERFORM vibetype.jwt_create('USERNAME', 'password_incorrect');
  PERFORM vibetype.jwt_create('EMAIL@example.com', 'password_incorrect');
  PERFORM vibetype.jwt_create('username', 'password_incorrect');

  IF vibetype_test.rate_limit_count('jwt_create') <> 5 OR array_length(vibetype_test.rate_limit_keys('jwt_create'), 1) <> 1 THEN
    RAISE EXCEPTION 'Test failed: Username and email address should share one counter';
  END IF;

  BEGIN
    PERFORM vibetype.jwt_create('email@example.com', 'password');
    RAISE EXCEPTION 'Test failed: The email address should have been throttled';
  EXCEPTION WHEN SQLSTATE 'VTRLE' THEN
    NULL;
  END;
END $$;
ROLLBACK TO SAVEPOINT throttle_shared_by_username_and_email;

SAVEPOINT throttle_unknown_identifier;
DO $$
DECLARE
  _key TEXT := encode(sha256(convert_to('unknown@example.com', 'UTF8')), 'hex');
BEGIN
  FOR i IN 1..5 LOOP
    IF vibetype.jwt_create('Unknown@Example.com', 'password_incorrect') IS NOT NULL THEN
      RAISE EXCEPTION 'Test failed: Authentication should not have returned a JWT';
    END IF;
  END LOOP;

  IF vibetype_test.rate_limit_keys('jwt_create') <> ARRAY[_key] THEN
    RAISE EXCEPTION 'Test failed: The stored key should be the hash of the lowercased identifier';
  END IF;

  BEGIN
    PERFORM vibetype.jwt_create('unknown@example.com', 'password_incorrect');
    RAISE EXCEPTION 'Test failed: An unknown identifier should be throttled';
  EXCEPTION WHEN SQLSTATE 'VTRLE' THEN
    NULL;
  END;
END $$;
ROLLBACK TO SAVEPOINT throttle_unknown_identifier;

SAVEPOINT throttle_success_clears_counter;
DO $$
BEGIN
  PERFORM vibetype_test.account_registration_verified ('username', 'email@example.com');

  FOR i IN 1..4 LOOP
    PERFORM vibetype.jwt_create('username', 'password_incorrect');
  END LOOP;

  IF vibetype.jwt_create('username', 'password') IS NULL THEN
    RAISE EXCEPTION 'Test failed: Authentication should have returned a JWT';
  END IF;

  IF vibetype_test.rate_limit_count('jwt_create') <> 0 THEN
    RAISE EXCEPTION 'Test failed: A successful sign-in should clear the counter';
  END IF;
END $$;
ROLLBACK TO SAVEPOINT throttle_success_clears_counter;

SAVEPOINT throttle_wait_expires;
DO $$
BEGIN
  PERFORM vibetype_test.account_registration_verified ('username', 'email@example.com');

  FOR i IN 1..5 LOOP
    PERFORM vibetype.jwt_create('username', 'password_incorrect');
  END LOOP;

  PERFORM vibetype_test.rate_limit_age(INTERVAL '30 seconds');

  BEGIN
    PERFORM vibetype.jwt_create('username', 'password');
    RAISE EXCEPTION 'Test failed: The wait of one minute should not have passed yet';
  EXCEPTION WHEN SQLSTATE 'VTRLE' THEN
    NULL;
  END;

  PERFORM vibetype_test.rate_limit_age(INTERVAL '31 seconds');

  IF vibetype.jwt_create('username', 'password') IS NULL THEN
    RAISE EXCEPTION 'Test failed: Authentication should work again after the wait';
  END IF;
END $$;
ROLLBACK TO SAVEPOINT throttle_wait_expires;

SAVEPOINT throttle_wait_grows;
DO $$
BEGIN
  PERFORM vibetype_test.account_registration_verified ('username', 'email@example.com');

  FOR i IN 1..5 LOOP
    PERFORM vibetype.jwt_create('username', 'password_incorrect');
  END LOOP;

  -- the sixth failure doubles the wait to two minutes
  PERFORM vibetype_test.rate_limit_age(INTERVAL '61 seconds');
  PERFORM vibetype.jwt_create('username', 'password_incorrect');
  PERFORM vibetype_test.rate_limit_age(INTERVAL '61 seconds');

  BEGIN
    PERFORM vibetype.jwt_create('username', 'password');
    RAISE EXCEPTION 'Test failed: The wait should have doubled';
  EXCEPTION WHEN SQLSTATE 'VTRLE' THEN
    NULL;
  END;

  PERFORM vibetype_test.rate_limit_age(INTERVAL '60 seconds');

  IF vibetype.jwt_create('username', 'password') IS NULL THEN
    RAISE EXCEPTION 'Test failed: Authentication should work after the doubled wait';
  END IF;
END $$;
ROLLBACK TO SAVEPOINT throttle_wait_grows;

SAVEPOINT throttle_wait_capped;
DO $$
DECLARE
  _key TEXT := encode(sha256(convert_to('unknown@example.com', 'UTF8')), 'hex');
BEGIN
  PERFORM vibetype_test.rate_limit_insert('jwt_create', _key, 1000, CURRENT_TIMESTAMP - INTERVAL '14 minutes');

  BEGIN
    PERFORM vibetype.jwt_create('unknown@example.com', 'password_incorrect');
    RAISE EXCEPTION 'Test failed: A high count should still wait';
  EXCEPTION WHEN SQLSTATE 'VTRLE' THEN
    NULL;
  END;

  PERFORM vibetype_test.rate_limit_age(INTERVAL '2 minutes');

  PERFORM vibetype.jwt_create('unknown@example.com', 'password_incorrect');
END $$;
ROLLBACK TO SAVEPOINT throttle_wait_capped;

SAVEPOINT throttle_old_rows_deleted;
DO $$
BEGIN
  PERFORM vibetype_test.rate_limit_insert('jwt_create', 'old', 1, CURRENT_TIMESTAMP - INTERVAL '25 hours');
  PERFORM vibetype_test.rate_limit_insert('jwt_create', 'recent', 1, CURRENT_TIMESTAMP - INTERVAL '23 hours');

  PERFORM vibetype.jwt_create('unknown@example.com', 'password_incorrect');

  IF 'old' = ANY (vibetype_test.rate_limit_keys('jwt_create')) THEN
    RAISE EXCEPTION 'Test failed: Rows older than a day should have been deleted';
  END IF;

  IF NOT 'recent' = ANY (vibetype_test.rate_limit_keys('jwt_create')) THEN
    RAISE EXCEPTION 'Test failed: Rows younger than a day should have been kept';
  END IF;
END $$;
ROLLBACK TO SAVEPOINT throttle_old_rows_deleted;

SAVEPOINT rate_limit_helpers_not_executable;
DO $$
DECLARE
  _role TEXT;
  _function TEXT;
BEGIN
  FOREACH _role IN ARRAY ARRAY['vibetype_account', 'vibetype_anonymous'] LOOP
    FOREACH _function IN ARRAY ARRAY[
      'vibetype_private.rate_limit_key(TEXT)',
      'vibetype_private.rate_limit_assert(TEXT, TEXT, INTEGER, INTERVAL, INTERVAL)',
      'vibetype_private.rate_limit_hit(TEXT, TEXT)',
      'vibetype_private.rate_limit_clear(TEXT, TEXT)'
    ] LOOP
      IF vibetype_test.rate_limit_function_executable(_role, _function) THEN
        RAISE EXCEPTION 'Test failed: % should not have EXECUTE privilege on %', _role, _function;
      END IF;
    END LOOP;
  END LOOP;
END $$;
ROLLBACK TO SAVEPOINT rate_limit_helpers_not_executable;

ROLLBACK;
