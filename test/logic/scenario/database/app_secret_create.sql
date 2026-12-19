\echo test_app_secret_create...

BEGIN;

SAVEPOINT app_secret_create_creator;
DO $$
DECLARE
  _account_id UUID;
  _app_id UUID;
  _installation_id UUID;
  _hash TEXT;
  _secret TEXT;
BEGIN
  _account_id := vibetype_test.account_registration_verified('creator', 'creator@example.com');
  _app_id := vibetype_test.app_create(_account_id, 'App');
  _installation_id := vibetype_test.app_install(_app_id, vibetype_test.event_create(_account_id, 'Event', 'event', '2099-01-01 20:00', 'public'), _account_id);

  PERFORM vibetype_test.invoker_set(_account_id);
  _secret := vibetype.app_secret_create(_app_id);
  PERFORM vibetype_test.invoker_set_previous();

  IF _secret !~ '^[0-9a-f]{64}$' THEN
    RAISE EXCEPTION 'Test failed: the secret should be 32 random bytes in hexadecimal';
  END IF;

  SELECT secret_hash INTO _hash FROM vibetype_private.app_secret WHERE app_id = _app_id;

  IF _hash IS DISTINCT FROM encode(sha256(convert_to(_secret, 'UTF8')), 'hex') THEN
    RAISE EXCEPTION 'Test failed: only a SHA-256 hash of the secret should be stored';
  END IF;

  IF vibetype.jwt_create_app(_app_id, _secret, _installation_id) IS NULL THEN
    RAISE EXCEPTION 'Test failed: the secret should work for requesting a token';
  END IF;
END $$;
ROLLBACK TO SAVEPOINT app_secret_create_creator;

SAVEPOINT app_secret_create_rotate;
DO $$
DECLARE
  _account_id UUID;
  _app_id UUID;
  _installation_id UUID;
  _secret_new TEXT;
  _secret_old TEXT;
BEGIN
  _account_id := vibetype_test.account_registration_verified('creator', 'creator@example.com');
  _app_id := vibetype_test.app_create(_account_id, 'App');
  _installation_id := vibetype_test.app_install(_app_id, vibetype_test.event_create(_account_id, 'Event', 'event', '2099-01-01 20:00', 'public'), _account_id);

  PERFORM vibetype_test.invoker_set(_account_id);
  _secret_old := vibetype.app_secret_create(_app_id);
  _secret_new := vibetype.app_secret_create(_app_id);
  PERFORM vibetype_test.invoker_set_previous();

  IF _secret_new = _secret_old THEN
    RAISE EXCEPTION 'Test failed: calling again should generate a new secret';
  END IF;

  IF (SELECT count(*) FROM vibetype_private.app_secret WHERE app_id = _app_id) <> 1 THEN
    RAISE EXCEPTION 'Test failed: an app should have exactly one secret';
  END IF;

  IF vibetype.jwt_create_app(_app_id, _secret_old, _installation_id) IS NOT NULL THEN
    RAISE EXCEPTION 'Test failed: the replaced secret should stop working';
  END IF;

  IF vibetype.jwt_create_app(_app_id, _secret_new, _installation_id) IS NULL THEN
    RAISE EXCEPTION 'Test failed: the new secret should work';
  END IF;
END $$;
ROLLBACK TO SAVEPOINT app_secret_create_rotate;

SAVEPOINT app_secret_create_other_account;
DO $$
DECLARE
  _account_id UUID;
  _app_id UUID;
  _installation_id UUID;
  _other_id UUID;
  _secret TEXT;
BEGIN
  _account_id := vibetype_test.account_registration_verified('creator', 'creator@example.com');
  _other_id := vibetype_test.account_registration_verified('other', 'other@example.com');
  _app_id := vibetype_test.app_create(_account_id, 'App');
  _installation_id := vibetype_test.app_install(_app_id, vibetype_test.event_create(_account_id, 'Event', 'event', '2099-01-01 20:00', 'public'), _account_id);

  PERFORM vibetype_test.invoker_set(_account_id);
  _secret := vibetype.app_secret_create(_app_id);
  PERFORM vibetype_test.invoker_set_previous();

  PERFORM vibetype_test.invoker_set(_other_id);
  BEGIN
    PERFORM vibetype.app_secret_create(_app_id);
    RAISE EXCEPTION 'Test failed: another account should not create the secret';
  EXCEPTION WHEN insufficient_privilege THEN
    NULL;
  END;
  PERFORM vibetype_test.invoker_set_previous();

  IF vibetype.jwt_create_app(_app_id, _secret, _installation_id) IS NULL THEN
    RAISE EXCEPTION 'Test failed: the refused attempt should leave the secret as it was';
  END IF;
END $$;
ROLLBACK TO SAVEPOINT app_secret_create_other_account;

SAVEPOINT app_secret_create_anonymous;
DO $$
DECLARE
  _account_id UUID;
  _app_id UUID;
BEGIN
  _account_id := vibetype_test.account_registration_verified('creator', 'creator@example.com');
  _app_id := vibetype_test.app_create(_account_id, 'App');

  PERFORM vibetype_test.invoker_set_anonymous();
  BEGIN
    PERFORM vibetype.app_secret_create(_app_id);
    RAISE EXCEPTION 'Test failed: an anonymous invoker should not create the secret';
  EXCEPTION WHEN insufficient_privilege THEN
    NULL;
  END;
  PERFORM vibetype_test.invoker_set_previous();
END $$;
ROLLBACK TO SAVEPOINT app_secret_create_anonymous;

SAVEPOINT app_secret_create_unknown_app;
DO $$
DECLARE
  _account_id UUID;
BEGIN
  _account_id := vibetype_test.account_registration_verified('creator', 'creator@example.com');

  PERFORM vibetype_test.invoker_set(_account_id);
  BEGIN
    PERFORM vibetype.app_secret_create(gen_random_uuid());
    RAISE EXCEPTION 'Test failed: an unknown app should not get a secret';
  EXCEPTION WHEN insufficient_privilege THEN
    NULL;
  END;
  PERFORM vibetype_test.invoker_set_previous();
END $$;
ROLLBACK TO SAVEPOINT app_secret_create_unknown_app;

-- The hashes stay out of reach of every role that is used through the API.
SAVEPOINT app_secret_create_table_privileges;
DO $$
DECLARE
  _role TEXT;
BEGIN
  FOREACH _role IN ARRAY ARRAY['vibetype_account', 'vibetype_anonymous', 'vibetype_app']
  LOOP
    IF pg_catalog.has_any_column_privilege(_role, 'vibetype_private.app_secret', 'SELECT') THEN
      RAISE EXCEPTION 'Test failed: % should not read app secrets', _role;
    END IF;
  END LOOP;

  IF pg_catalog.has_function_privilege('vibetype_anonymous', 'vibetype.app_secret_create(UUID)', 'EXECUTE') THEN
    RAISE EXCEPTION 'Test failed: vibetype_anonymous should not execute app_secret_create';
  END IF;

  IF pg_catalog.has_function_privilege('vibetype_app', 'vibetype.app_secret_create(UUID)', 'EXECUTE') THEN
    RAISE EXCEPTION 'Test failed: vibetype_app should not execute app_secret_create';
  END IF;
END $$;
ROLLBACK TO SAVEPOINT app_secret_create_table_privileges;

ROLLBACK;
