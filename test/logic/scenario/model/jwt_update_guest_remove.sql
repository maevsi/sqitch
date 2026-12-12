\echo test_jwt_update_guest_remove...

BEGIN;

SAVEPOINT jwt_update_guest_remove_success;
DO $$
DECLARE
  _account_id UUID;
  _jwt vibetype.jwt;
  _guest_id_1 UUID;
  _guest_id_2 UUID;
  _jwt_updated vibetype.jwt;
BEGIN
  _account_id := vibetype_test.account_registration_verified('username', 'email@example.com');

  PERFORM vibetype_test.invoker_set(_account_id);

  _guest_id_1 := vibetype_test.guest_create(
    _account_id,
    vibetype_test.event_create(_account_id, 'Test Event 1', 'test-event-1', '2025-06-01 20:00', 'public'),
    vibetype_test.contact_create(_account_id, 'contact1@example.com')
  );

  _guest_id_2 := vibetype_test.guest_create(
    _account_id,
    vibetype_test.event_create(_account_id, 'Test Event 2', 'test-event-2', '2025-06-01 21:00', 'public'),
    vibetype_test.contact_create(_account_id, 'contact2@example.com')
  );

  PERFORM vibetype_test.invoker_set_previous();
  _jwt := vibetype.jwt_create('username', 'password');

  PERFORM vibetype_test.invoker_set(_account_id);
  PERFORM set_config('jwt.claims.attendances', '[]', true);
  PERFORM set_config('jwt.claims.exp', _jwt.exp::TEXT, true);
  PERFORM set_config('jwt.claims.guests', '["' || _guest_id_1::TEXT || '","' || _guest_id_2::TEXT || '"]', true);
  PERFORM set_config('jwt.claims.jti', _jwt.jti::TEXT, true);
  PERFORM set_config('jwt.claims.role', _jwt.role::TEXT, true);
  PERFORM set_config('jwt.claims.username', _jwt.username::TEXT, true);

  _jwt_updated := vibetype.jwt_update_guest_remove(_guest_id_1);

  IF _jwt_updated.guests IS DISTINCT FROM ARRAY[_guest_id_2] THEN
    RAISE EXCEPTION 'Test failed: jwt_update_guest_remove should keep only the other guest claim, got %', _jwt_updated.guests;
  END IF;

  IF _jwt_updated.jti <> _jwt.jti THEN
    RAISE EXCEPTION 'Test failed: jwt_update_guest_remove should preserve jti';
  END IF;

  IF _jwt_updated.exp <> _jwt.exp THEN
    RAISE EXCEPTION 'Test failed: jwt_update_guest_remove should preserve exp';
  END IF;

  IF _jwt_updated.sub <> _jwt.sub THEN
    RAISE EXCEPTION 'Test failed: jwt_update_guest_remove should preserve sub';
  END IF;

  PERFORM set_config('jwt.claims.guests', '["' || _guest_id_2::TEXT || '"]', true);
  _jwt_updated := vibetype.jwt_update_guest_remove(_guest_id_2);

  IF _jwt_updated.guests IS DISTINCT FROM ARRAY[]::UUID[] THEN
    RAISE EXCEPTION 'Test failed: jwt_update_guest_remove should leave no guest claims after removing the last one, got %', _jwt_updated.guests;
  END IF;
END $$;
ROLLBACK TO SAVEPOINT jwt_update_guest_remove_success;

SAVEPOINT jwt_update_guest_remove_unclaimed;
DO $$
DECLARE
  _account_id UUID;
  _jwt vibetype.jwt;
  _guest_id UUID;
  _jwt_updated vibetype.jwt;
BEGIN
  _account_id := vibetype_test.account_registration_verified('username', 'email@example.com');

  PERFORM vibetype_test.invoker_set(_account_id);

  _guest_id := vibetype_test.guest_create(
    _account_id,
    vibetype_test.event_create(_account_id, 'Test Event', 'test-event', '2025-06-01 20:00', 'public'),
    vibetype_test.contact_create(_account_id, 'contact@example.com')
  );

  PERFORM vibetype_test.invoker_set_previous();
  _jwt := vibetype.jwt_create('username', 'password');

  PERFORM vibetype_test.invoker_set(_account_id);
  PERFORM set_config('jwt.claims.attendances', '[]', true);
  PERFORM set_config('jwt.claims.exp', _jwt.exp::TEXT, true);
  PERFORM set_config('jwt.claims.guests', '["' || _guest_id::TEXT || '"]', true);
  PERFORM set_config('jwt.claims.jti', _jwt.jti::TEXT, true);
  PERFORM set_config('jwt.claims.role', _jwt.role::TEXT, true);
  PERFORM set_config('jwt.claims.username', _jwt.username::TEXT, true);

  _jwt_updated := vibetype.jwt_update_guest_remove(gen_random_uuid());

  IF _jwt_updated.guests IS DISTINCT FROM ARRAY[_guest_id] THEN
    RAISE EXCEPTION 'Test failed: jwt_update_guest_remove should keep claims when removing an unclaimed guest, got %', _jwt_updated.guests;
  END IF;
END $$;
ROLLBACK TO SAVEPOINT jwt_update_guest_remove_unclaimed;

ROLLBACK;
