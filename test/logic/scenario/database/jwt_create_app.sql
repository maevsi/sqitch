\echo test_jwt_create_app...

BEGIN;

SAVEPOINT jwt_create_app_success;
DO $$
DECLARE
  _account_id UUID;
  _app_id UUID;
  _jwt vibetype.jwt;
  _secret TEXT;
BEGIN
  _account_id := vibetype_test.account_registration_verified('creator', 'creator@example.com');
  _app_id := vibetype_test.app_create(_account_id, 'App');

  PERFORM vibetype_test.invoker_set(_account_id);
  _secret := vibetype.app_secret_create(_app_id);
  PERFORM vibetype_test.invoker_set_previous();

  _jwt := vibetype.jwt_create_app(_app_id, _secret);

  IF _jwt IS NULL THEN
    RAISE EXCEPTION 'Test failed: the right credentials should return a token';
  END IF;

  IF _jwt.role <> 'vibetype_app' OR _jwt.sub <> _app_id THEN
    RAISE EXCEPTION 'Test failed: the token should carry the app role and the app id as its subject';
  END IF;

  IF _jwt.username IS NOT NULL OR _jwt.guests IS NOT NULL OR _jwt.attendances IS NOT NULL OR _jwt.language IS NOT NULL THEN
    RAISE EXCEPTION 'Test failed: the token should carry no further claims';
  END IF;

  IF _jwt.jti IS NULL THEN
    RAISE EXCEPTION 'Test failed: the token should have an id';
  END IF;

  IF _jwt.exp NOT BETWEEN EXTRACT(EPOCH FROM CURRENT_TIMESTAMP + INTERVAL '59 minutes') AND EXTRACT(EPOCH FROM CURRENT_TIMESTAMP + INTERVAL '1 hour') THEN
    RAISE EXCEPTION 'Test failed: the token should expire after an hour';
  END IF;

  IF EXISTS (SELECT 1 FROM vibetype_private.jwt WHERE id = _jwt.jti) THEN
    RAISE EXCEPTION 'Test failed: an app token should not be stored among the account sessions';
  END IF;
END $$;
ROLLBACK TO SAVEPOINT jwt_create_app_success;

SAVEPOINT jwt_create_app_failure;
DO $$
DECLARE
  _account_id UUID;
  _app_id UUID;
  _secret TEXT;
BEGIN
  _account_id := vibetype_test.account_registration_verified('creator', 'creator@example.com');
  _app_id := vibetype_test.app_create(_account_id, 'App');

  IF vibetype.jwt_create_app(_app_id, 'secret') IS NOT NULL THEN
    RAISE EXCEPTION 'Test failed: an app without a secret should get no token';
  END IF;

  PERFORM vibetype_test.invoker_set(_account_id);
  _secret := vibetype.app_secret_create(_app_id);
  PERFORM vibetype_test.invoker_set_previous();

  IF vibetype.jwt_create_app(_app_id, 'secret') IS NOT NULL THEN
    RAISE EXCEPTION 'Test failed: a wrong secret should get no token';
  END IF;

  IF vibetype.jwt_create_app(_app_id, upper(_secret)) IS NOT NULL THEN
    RAISE EXCEPTION 'Test failed: the secret should be case sensitive';
  END IF;

  IF vibetype.jwt_create_app(gen_random_uuid(), _secret) IS NOT NULL THEN
    RAISE EXCEPTION 'Test failed: the secret of another app should get no token';
  END IF;

  IF vibetype.jwt_create_app(_app_id, '') IS NOT NULL THEN
    RAISE EXCEPTION 'Test failed: an empty secret should get no token';
  END IF;
END $$;
ROLLBACK TO SAVEPOINT jwt_create_app_failure;

SAVEPOINT jwt_create_app_rate_limit;
DO $$
DECLARE
  _account_id UUID;
  _app_id UUID;
  _i INTEGER;
  _secret TEXT;
BEGIN
  _account_id := vibetype_test.account_registration_verified('creator', 'creator@example.com');
  _app_id := vibetype_test.app_create(_account_id, 'App');

  PERFORM vibetype_test.invoker_set(_account_id);
  _secret := vibetype.app_secret_create(_app_id);
  PERFORM vibetype_test.invoker_set_previous();

  FOR _i IN 1..5 LOOP
    PERFORM vibetype.jwt_create_app(_app_id, 'wrong');
  END LOOP;

  BEGIN
    PERFORM vibetype.jwt_create_app(_app_id, _secret);
    RAISE EXCEPTION 'Test failed: too many wrong attempts should limit further ones';
  EXCEPTION WHEN SQLSTATE 'VTRLE' THEN
    NULL;
  END;
END $$;
ROLLBACK TO SAVEPOINT jwt_create_app_rate_limit;

SAVEPOINT jwt_create_app_rate_limit_unknown;
DO $$
DECLARE
  _app_id UUID := gen_random_uuid();
  _i INTEGER;
BEGIN
  FOR _i IN 1..5 LOOP
    PERFORM vibetype.jwt_create_app(_app_id, 'wrong');
  END LOOP;

  BEGIN
    PERFORM vibetype.jwt_create_app(_app_id, 'wrong');
    RAISE EXCEPTION 'Test failed: an unknown app should be limited like a known one';
  EXCEPTION WHEN SQLSTATE 'VTRLE' THEN
    NULL;
  END;
END $$;
ROLLBACK TO SAVEPOINT jwt_create_app_rate_limit_unknown;

SAVEPOINT jwt_create_app_rate_limit_clear;
DO $$
DECLARE
  _account_id UUID;
  _app_id UUID;
  _i INTEGER;
  _secret TEXT;
BEGIN
  _account_id := vibetype_test.account_registration_verified('creator', 'creator@example.com');
  _app_id := vibetype_test.app_create(_account_id, 'App');

  PERFORM vibetype_test.invoker_set(_account_id);
  _secret := vibetype.app_secret_create(_app_id);
  PERFORM vibetype_test.invoker_set_previous();

  FOR _i IN 1..4 LOOP
    PERFORM vibetype.jwt_create_app(_app_id, 'wrong');
  END LOOP;

  PERFORM vibetype.jwt_create_app(_app_id, _secret);

  IF EXISTS (SELECT 1 FROM vibetype_private.rate_limit WHERE action = 'jwt_create_app' AND key = _app_id::TEXT) THEN
    RAISE EXCEPTION 'Test failed: a success should reset the counter';
  END IF;
END $$;
ROLLBACK TO SAVEPOINT jwt_create_app_rate_limit_clear;

SAVEPOINT jwt_create_app_privileges;
DO $$
BEGIN
  IF NOT (SELECT pg_catalog.has_function_privilege('vibetype_anonymous', 'vibetype.jwt_create_app(UUID, TEXT)', 'EXECUTE')) THEN
    RAISE EXCEPTION 'Test privileges failed: vibetype_anonymous does not have EXECUTE privilege';
  END IF;

  IF (SELECT pg_catalog.has_function_privilege('vibetype_app', 'vibetype.jwt_create_app(UUID, TEXT)', 'EXECUTE')) THEN
    RAISE EXCEPTION 'Test privileges failed: vibetype_app has EXECUTE privilege';
  END IF;
END $$;
ROLLBACK TO SAVEPOINT jwt_create_app_privileges;

ROLLBACK;
