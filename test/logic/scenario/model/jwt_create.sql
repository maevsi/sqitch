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

SAVEPOINT email_case_duplicates_exact_match_preferred;
DO $$
DECLARE
  _jwt vibetype.jwt;
BEGIN
  PERFORM vibetype_test.account_registration_verified ('username-lower', 'email@example.com');
  PERFORM vibetype_test.account_registration_verified ('username-upper', 'EMAIL2@example.com');
  PERFORM vibetype_test.account_email_address_set('username-upper', 'EMAIL@example.com');

  _jwt := vibetype.jwt_create('EMAIL@example.com', 'password');
  IF _jwt.username IS DISTINCT FROM 'username-upper' THEN
    RAISE EXCEPTION 'Test failed: The exact-case email address match should have been preferred';
  END IF;

  _jwt := vibetype.jwt_create('email@example.com', 'password');
  IF _jwt.username IS DISTINCT FROM 'username-lower' THEN
    RAISE EXCEPTION 'Test failed: The exact-case email address match should have been preferred';
  END IF;

  _jwt := vibetype.jwt_create('Email@example.com', 'password');
  IF _jwt.username IS DISTINCT FROM 'username-lower' THEN
    RAISE EXCEPTION 'Test failed: The oldest account should have been picked without an exact-case match';
  END IF;
END $$;
ROLLBACK TO SAVEPOINT email_case_duplicates_exact_match_preferred;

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

ROLLBACK;
