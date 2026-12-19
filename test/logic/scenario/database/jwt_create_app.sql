\echo test_jwt_create_app...

BEGIN;

SAVEPOINT jwt_create_app_success;
DO $$
DECLARE
  _account_id UUID;
  _app_id UUID;
  _installation_id UUID;
  _jwt vibetype.jwt;
  _secret TEXT;
BEGIN
  _account_id := vibetype_test.account_registration_verified('creator', 'creator@example.com');
  _app_id := vibetype_test.app_create(_account_id, 'App');
  _installation_id := vibetype_test.app_install(_app_id, vibetype_test.event_create(_account_id, 'Event', 'event', '2099-01-01 20:00', 'public'), _account_id);

  PERFORM vibetype_test.invoker_set(_account_id);
  _secret := vibetype.app_secret_create(_app_id);
  PERFORM vibetype_test.invoker_set_previous();

  _jwt := vibetype.jwt_create_app(_app_id, _secret, _installation_id);

  IF _jwt IS NULL THEN
    RAISE EXCEPTION 'Test failed: the right credentials should return a token';
  END IF;

  IF _jwt.role <> 'vibetype_app' OR _jwt.sub <> _installation_id THEN
    RAISE EXCEPTION 'Test failed: the token should carry the app role and the installation id as its subject';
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
  _installation_id UUID;
  _secret TEXT;
BEGIN
  _account_id := vibetype_test.account_registration_verified('creator', 'creator@example.com');
  _app_id := vibetype_test.app_create(_account_id, 'App');
  _installation_id := vibetype_test.app_install(_app_id, vibetype_test.event_create(_account_id, 'Event', 'event', '2099-01-01 20:00', 'public'), _account_id);

  IF vibetype.jwt_create_app(_app_id, 'secret', _installation_id) IS NOT NULL THEN
    RAISE EXCEPTION 'Test failed: an app without a secret should get no token';
  END IF;

  PERFORM vibetype_test.invoker_set(_account_id);
  _secret := vibetype.app_secret_create(_app_id);
  PERFORM vibetype_test.invoker_set_previous();

  IF vibetype.jwt_create_app(_app_id, 'secret', _installation_id) IS NOT NULL THEN
    RAISE EXCEPTION 'Test failed: a wrong secret should get no token';
  END IF;

  IF vibetype.jwt_create_app(_app_id, upper(_secret), _installation_id) IS NOT NULL THEN
    RAISE EXCEPTION 'Test failed: the secret should be case sensitive';
  END IF;

  IF vibetype.jwt_create_app(gen_random_uuid(), _secret, _installation_id) IS NOT NULL THEN
    RAISE EXCEPTION 'Test failed: the secret of another app should get no token';
  END IF;

  IF vibetype.jwt_create_app(_app_id, '', _installation_id) IS NOT NULL THEN
    RAISE EXCEPTION 'Test failed: an empty secret should get no token';
  END IF;

  IF vibetype.jwt_create_app(_app_id, _secret, gen_random_uuid()) IS NOT NULL THEN
    RAISE EXCEPTION 'Test failed: an unknown installation should get no token';
  END IF;

  IF vibetype.jwt_create_app(
    _app_id,
    _secret,
    vibetype_test.app_install(vibetype_test.app_create(_account_id, 'App other'), vibetype_test.event_create(_account_id, 'Event other', 'event-other', '2099-01-02 20:00', 'public'), _account_id)
  ) IS NOT NULL THEN
    RAISE EXCEPTION 'Test failed: the installation of another app should get no token';
  END IF;

  PERFORM vibetype_test.app_uninstall(_app_id, (SELECT event_id FROM vibetype.event_app WHERE id = _installation_id));

  IF vibetype.jwt_create_app(_app_id, _secret, _installation_id) IS NOT NULL THEN
    RAISE EXCEPTION 'Test failed: an uninstalled app should get no token';
  END IF;
END $$;
ROLLBACK TO SAVEPOINT jwt_create_app_failure;

SAVEPOINT jwt_create_app_no_lockout;
DO $$
DECLARE
  _account_id UUID;
  _app_id UUID;
  _installation_id UUID;
  _i INTEGER;
  _secret TEXT;
BEGIN
  _account_id := vibetype_test.account_registration_verified('creator', 'creator@example.com');
  _app_id := vibetype_test.app_create(_account_id, 'App');
  _installation_id := vibetype_test.app_install(_app_id, vibetype_test.event_create(_account_id, 'Event', 'event', '2099-01-01 20:00', 'public'), _account_id);

  PERFORM vibetype_test.invoker_set(_account_id);
  _secret := vibetype.app_secret_create(_app_id);
  PERFORM vibetype_test.invoker_set_previous();

  FOR _i IN 1..10 LOOP
    PERFORM vibetype.jwt_create_app(_app_id, 'wrong', _installation_id);
  END LOOP;

  IF vibetype.jwt_create_app(_app_id, _secret, _installation_id) IS NULL THEN
    RAISE EXCEPTION 'Test failed: wrong attempts by others should not lock the app out';
  END IF;
END $$;
ROLLBACK TO SAVEPOINT jwt_create_app_no_lockout;

SAVEPOINT jwt_create_app_privileges;
DO $$
BEGIN
  IF NOT (SELECT pg_catalog.has_function_privilege('vibetype_anonymous', 'vibetype.jwt_create_app(UUID, TEXT, UUID)', 'EXECUTE')) THEN
    RAISE EXCEPTION 'Test privileges failed: vibetype_anonymous does not have EXECUTE privilege';
  END IF;

  IF (SELECT pg_catalog.has_function_privilege('vibetype_app', 'vibetype.jwt_create_app(UUID, TEXT, UUID)', 'EXECUTE')) THEN
    RAISE EXCEPTION 'Test privileges failed: vibetype_app has EXECUTE privilege';
  END IF;
END $$;
ROLLBACK TO SAVEPOINT jwt_create_app_privileges;

ROLLBACK;
