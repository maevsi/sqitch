\echo test_friendship_request...

BEGIN;

SAVEPOINT friendship_policy;
DO $$
DECLARE
  accountA UUID;
  accountB UUID;
  accountC UUID;
  friendshipAB UUID;
  _count INTEGER;
BEGIN
  accountA := vibetype_test.account_registration_verified('username-a', 'email+a@example.com');
  accountB := vibetype_test.account_registration_verified('username-b', 'email+b@example.com');
  accountC := vibetype_test.account_registration_verified('username-c', 'email+c@example.com');

  friendshipAB := vibetype_test.friendship_request(accountA, accountB);

  -- select: participants only
  PERFORM vibetype_test.friendship_test('Non-participant C does not see the friendship', accountC, NULL, ARRAY[]::UUID[]);
  PERFORM vibetype_test.friendship_test('Participant B sees the friendship', accountB, NULL, ARRAY[friendshipAB]::UUID[]);

  -- insert: the invoker must be the creator and a participant
  PERFORM vibetype_test.invoker_set(accountA);
  BEGIN
    INSERT INTO vibetype.friendship (a_account_id, b_account_id, created_by) VALUES (LEAST(accountB, accountC), GREATEST(accountB, accountC), accountB);
    RAISE 'It was possible to insert a friendship in the name of another account.';
  EXCEPTION
    WHEN insufficient_privilege THEN -- do nothing as expected
  END;
  BEGIN
    INSERT INTO vibetype.friendship (a_account_id, b_account_id, created_by) VALUES (LEAST(accountB, accountC), GREATEST(accountB, accountC), accountA);
    RAISE 'It was possible to insert a friendship between two other accounts.';
  EXCEPTION
    WHEN check_violation THEN -- do nothing as expected
    WHEN insufficient_privilege THEN -- do nothing as expected
  END;
  PERFORM vibetype_test.invoker_set_previous();

  -- update: the requester cannot accept
  PERFORM vibetype_test.invoker_set(accountA);
  UPDATE vibetype.friendship SET status = 'accepted' WHERE id = friendshipAB;
  GET DIAGNOSTICS _count = ROW_COUNT;
  PERFORM vibetype_test.invoker_set_previous();
  IF _count <> 0 THEN
    RAISE 'The requester was able to accept their own friendship request.';
  END IF;
  PERFORM vibetype_test.friendship_test('The friendship is still requested after the self-accept attempt', accountB, 'requested', ARRAY[friendshipAB]::UUID[]);

  -- update: a non-participant cannot accept
  PERFORM vibetype_test.invoker_set(accountC);
  UPDATE vibetype.friendship SET status = 'accepted' WHERE id = friendshipAB;
  GET DIAGNOSTICS _count = ROW_COUNT;
  PERFORM vibetype_test.invoker_set_previous();
  IF _count <> 0 THEN
    RAISE 'A non-participant was able to accept a friendship.';
  END IF;

  -- update: the other participant accepts
  PERFORM vibetype_test.friendship_accept(accountB, friendshipAB);
  PERFORM vibetype_test.friendship_test('The friendship is accepted', accountA, 'accepted', ARRAY[friendshipAB]::UUID[]);
  PERFORM vibetype_test.invoker_set(accountA);
  IF (SELECT updated_by FROM vibetype.friendship WHERE id = friendshipAB) IS DISTINCT FROM accountB THEN
    RAISE 'The accepting account was not recorded.';
  END IF;
  PERFORM vibetype_test.invoker_set_previous();

  -- delete: participants only
  PERFORM vibetype_test.invoker_set(accountC);
  DELETE FROM vibetype.friendship WHERE id = friendshipAB;
  GET DIAGNOSTICS _count = ROW_COUNT;
  PERFORM vibetype_test.invoker_set_previous();
  IF _count <> 0 THEN
    RAISE 'A non-participant was able to delete a friendship.';
  END IF;

  PERFORM vibetype_test.friendship_reject(accountA, friendshipAB);
  PERFORM vibetype_test.friendship_test('The friendship was removed by a participant', accountB, NULL, ARRAY[]::UUID[]);
END $$;
ROLLBACK TO SAVEPOINT friendship_policy;

SAVEPOINT friendship_request;
DO $$
DECLARE
  accountA UUID;
  accountB UUID;
  accountC UUID;
  _status vibetype.friendship_status;
BEGIN
  accountA := vibetype_test.account_registration_verified('username-a', 'email+a@example.com');
  accountB := vibetype_test.account_registration_verified('username-b', 'email+b@example.com');
  accountC := vibetype_test.account_registration_verified('username-c', 'email+c@example.com');

  PERFORM vibetype_test.invoker_set(accountA);
  _status := vibetype.friendship_request(accountB);
  IF _status IS DISTINCT FROM 'requested' THEN RAISE 'Expected requested, got %.', _status; END IF;
  _status := vibetype.friendship_request(accountB);
  IF _status IS DISTINCT FROM 'requested' THEN RAISE 'Expected the existing status requested, got %.', _status; END IF;

  BEGIN
    PERFORM vibetype.friendship_request(accountA);
    RAISE 'It was possible to request a friendship with oneself.';
  EXCEPTION
    WHEN SQLSTATE 'VTFSR' THEN -- do nothing as expected
  END;
  PERFORM vibetype_test.invoker_set_previous();

  -- mutual request
  PERFORM vibetype_test.invoker_set(accountB);
  _status := vibetype.friendship_request(accountA);
  PERFORM vibetype_test.invoker_set_previous();
  IF _status IS DISTINCT FROM 'accepted' THEN RAISE 'Expected the mutual request to be accepted, got %.', _status; END IF;
  PERFORM vibetype_test.invoker_set(accountA);
  IF (SELECT count(*) FROM vibetype.friendship WHERE status = 'accepted') <> 1 THEN
    RAISE 'The mutual request was not stored as accepted.';
  END IF;
  PERFORM vibetype_test.invoker_set_previous();

  -- anonymous
  PERFORM vibetype_test.invoker_set_anonymous();
  BEGIN
    PERFORM vibetype.friendship_request(accountC);
    RAISE 'An anonymous caller was able to request a friendship.';
  EXCEPTION
    WHEN insufficient_privilege THEN -- do nothing as expected
  END;
  PERFORM vibetype_test.invoker_set_previous();
END $$;
ROLLBACK TO SAVEPOINT friendship_request;

SAVEPOINT friendship_block;
DO $$
DECLARE
  accountA UUID;
  accountB UUID;
  accountC UUID;
  friendshipAB UUID;
  _status vibetype.friendship_status;
BEGIN
  accountA := vibetype_test.account_registration_verified('username-a', 'email+a@example.com');
  accountB := vibetype_test.account_registration_verified('username-b', 'email+b@example.com');
  accountC := vibetype_test.account_registration_verified('username-c', 'email+c@example.com');

  friendshipAB := vibetype_test.friendship_request(accountA, accountB);
  PERFORM vibetype_test.account_block_create(accountB, accountA);
  PERFORM vibetype_test.friendship_test('The blocker does not see the friendship', accountB, NULL, ARRAY[]::UUID[]);
  PERFORM vibetype_test.friendship_test('The blocked account does not see the friendship', accountA, NULL, ARRAY[]::UUID[]);

  PERFORM vibetype_test.invoker_set(accountA);
  _status := vibetype.friendship_request(accountB);
  PERFORM vibetype_test.invoker_set_previous();
  IF _status IS NOT NULL THEN RAISE 'A blocked request must return NULL, got %.', _status; END IF;

  PERFORM vibetype_test.account_block_create(accountC, accountA);
  PERFORM vibetype_test.invoker_set(accountA);
  _status := vibetype.friendship_request(accountC);
  PERFORM vibetype_test.invoker_set_previous();
  IF _status IS NOT NULL THEN RAISE 'A request to an account that blocked the invoker must return NULL, got %.', _status; END IF;

  PERFORM vibetype_test.invoker_set(accountA);
  BEGIN
    INSERT INTO vibetype.friendship (a_account_id, b_account_id, created_by) VALUES (LEAST(accountA, accountC), GREATEST(accountA, accountC), accountA);
    RAISE 'It was possible to insert a friendship despite a block.';
  EXCEPTION
    WHEN insufficient_privilege THEN -- do nothing as expected
  END;
  PERFORM vibetype_test.invoker_set_previous();

  PERFORM vibetype_test.account_block_delete(accountC, accountA);
  PERFORM vibetype_test.account_block_delete(accountB, accountA);
  PERFORM vibetype_test.friendship_test('No friendship was created with the blocking account', accountA, NULL, ARRAY[friendshipAB]::UUID[]);
END $$;
ROLLBACK TO SAVEPOINT friendship_block;

SAVEPOINT friendship_by_attendance;
DO $$
DECLARE
  accountA UUID;
  accountB UUID;
  accountO UUID;
  accountX UUID;
  attendanceB UUID;
  attendanceN UUID;
  contactB UUID;
  contactN UUID;
  eventO UUID;
  guestB UUID;
  guestN UUID;
  _status vibetype.friendship_status;
BEGIN
  accountA := vibetype_test.account_registration_verified('username-a', 'email+a@example.com');
  accountB := vibetype_test.account_registration_verified('username-b', 'email+b@example.com');
  accountO := vibetype_test.account_registration_verified('username-o', 'email+o@example.com');
  accountX := vibetype_test.account_registration_verified('username-x', 'email+x@example.com');

  eventO := vibetype_test.event_create(accountO, 'Event by O', 'event-by-o', '2025-06-01 20:00', 'public');
  contactB := vibetype_test.contact_create(accountO, 'email+b@example.com');
  contactN := vibetype_test.contact_create(accountO, 'nobody@example.com');
  guestB := vibetype_test.guest_create(accountO, eventO, contactB);
  guestN := vibetype_test.guest_create(accountO, eventO, contactN);
  attendanceB := vibetype_test.attendance_create(accountO, guestB);
  attendanceN := vibetype_test.attendance_create(accountO, guestN);

  -- without a claim
  PERFORM vibetype_test.invoker_set(accountA);
  PERFORM set_config('jwt.claims.attendances', '[]', true);
  BEGIN
    PERFORM vibetype.friendship_request_by_attendance(attendanceB);
    RAISE 'It was possible to request a friendship without an attendance claim.';
  EXCEPTION
    WHEN no_data_found THEN -- do nothing as expected
  END;
  BEGIN
    PERFORM vibetype.friendship_status_by_attendance(attendanceB);
    RAISE 'It was possible to read a friendship status without an attendance claim.';
  EXCEPTION
    WHEN no_data_found THEN -- do nothing as expected
  END;

  -- with a claim, contact with account
  PERFORM set_config('jwt.claims.attendances', json_build_array(attendanceB, attendanceN)::TEXT, true);
  IF vibetype.friendship_status_by_attendance(attendanceB) IS NOT NULL THEN RAISE 'Expected no status before the request.'; END IF;
  _status := vibetype.friendship_request_by_attendance(attendanceB);
  IF _status IS DISTINCT FROM 'requested' THEN RAISE 'Expected requested, got %.', _status; END IF;
  IF vibetype.friendship_status_by_attendance(attendanceB) IS DISTINCT FROM 'requested' THEN RAISE 'Expected status requested.'; END IF;

  -- with a claim, contact without account: pending
  _status := vibetype.friendship_request_by_attendance(attendanceN);
  IF _status IS NOT NULL THEN RAISE 'A pending request must return NULL, got %.', _status; END IF;
  IF vibetype.friendship_status_by_attendance(attendanceN) IS DISTINCT FROM 'requested' THEN RAISE 'Expected the pending status requested.'; END IF;
  PERFORM vibetype_test.invoker_set_previous();
  IF vibetype_test.friendship_pending_count(contactN) <> 1 THEN
    RAISE 'The pending request was not stored.';
  END IF;

  -- the contact gets an account: promotion
  PERFORM vibetype_test.invoker_set(accountO);
  UPDATE vibetype.contact SET account_id = accountX WHERE id = contactN;
  PERFORM vibetype_test.invoker_set_previous();
  IF vibetype_test.friendship_pending_count(contactN) <> 0 THEN
    RAISE 'The pending request was not removed.';
  END IF;
  IF NOT vibetype_test.friendship_exists(accountA, accountX, 'requested') THEN
    RAISE 'The pending request was not promoted.';
  END IF;
  IF vibetype_test.friendship_notification_payload('friendship_requested', accountX) IS NULL THEN
    RAISE 'The promoted request did not notify the new account.';
  END IF;

  -- anonymous
  PERFORM vibetype_test.invoker_set_anonymous();
  BEGIN
    PERFORM vibetype.friendship_request_by_attendance(attendanceB);
    RAISE 'An anonymous caller was able to request a friendship by attendance.';
  EXCEPTION
    WHEN insufficient_privilege THEN -- do nothing as expected
  END;
  BEGIN
    PERFORM vibetype.friendship_status_by_attendance(attendanceB);
    RAISE 'An anonymous caller was able to read a friendship status by attendance.';
  EXCEPTION
    WHEN insufficient_privilege THEN -- do nothing as expected
  END;
  PERFORM vibetype_test.invoker_set_previous();
END $$;
ROLLBACK TO SAVEPOINT friendship_by_attendance;

SAVEPOINT friendship_by_attendance_block;
DO $$
DECLARE
  accountA UUID;
  accountB UUID;
  accountO UUID;
  accountX UUID;
  attendanceB UUID;
  attendanceN UUID;
  contactB UUID;
  contactN UUID;
  eventO UUID;
  guestB UUID;
  guestN UUID;
  _status vibetype.friendship_status;
BEGIN
  accountA := vibetype_test.account_registration_verified('username-a', 'email+a@example.com');
  accountB := vibetype_test.account_registration_verified('username-b', 'email+b@example.com');
  accountO := vibetype_test.account_registration_verified('username-o', 'email+o@example.com');
  accountX := vibetype_test.account_registration_verified('username-x', 'email+x@example.com');

  eventO := vibetype_test.event_create(accountO, 'Event by O', 'event-by-o', '2025-06-01 20:00', 'public');
  contactB := vibetype_test.contact_create(accountO, 'email+b@example.com');
  contactN := vibetype_test.contact_create(accountO, 'nobody@example.com');
  guestB := vibetype_test.guest_create(accountO, eventO, contactB);
  guestN := vibetype_test.guest_create(accountO, eventO, contactN);
  attendanceB := vibetype_test.attendance_create(accountO, guestB);
  attendanceN := vibetype_test.attendance_create(accountO, guestN);

  PERFORM vibetype_test.account_block_create(accountB, accountA);
  PERFORM vibetype_test.invoker_set(accountA);
  PERFORM set_config('jwt.claims.attendances', json_build_array(attendanceB, attendanceN)::TEXT, true);
  _status := vibetype.friendship_request_by_attendance(attendanceB);
  IF _status IS NOT NULL THEN RAISE 'A blocked request by attendance must return NULL, got %.', _status; END IF;
  IF vibetype.friendship_status_by_attendance(attendanceB) IS NOT NULL THEN RAISE 'A blocked status by attendance must be NULL.'; END IF;
  PERFORM vibetype.friendship_request_by_attendance(attendanceN);
  PERFORM vibetype_test.invoker_set_previous();
  IF vibetype_test.friendship_count() <> 0 THEN
    RAISE 'A friendship was created despite a block.';
  END IF;

  -- a block between the requester and the contact's new account skips the promotion
  PERFORM vibetype_test.account_block_create(accountX, accountA);
  PERFORM vibetype_test.invoker_set(accountO);
  UPDATE vibetype.contact SET account_id = accountX WHERE id = contactN;
  PERFORM vibetype_test.invoker_set_previous();
  IF vibetype_test.friendship_count() <> 0 THEN
    RAISE 'A pending request was promoted despite a block.';
  END IF;
  IF vibetype_test.friendship_pending_count(NULL) <> 0 THEN
    RAISE 'The pending request was not removed.';
  END IF;
END $$;
ROLLBACK TO SAVEPOINT friendship_by_attendance_block;

SAVEPOINT friendship_notification;
DO $$
DECLARE
  accountA UUID;
  accountB UUID;
  _payload JSONB;
BEGIN
  accountA := vibetype_test.account_registration_verified('username-a', 'email+a@example.com');
  accountB := vibetype_test.account_registration_verified('username-b', 'email+b@example.com');

  PERFORM vibetype_test.invoker_set(accountA);
  PERFORM vibetype.friendship_request(accountB);
  PERFORM vibetype_test.invoker_set_previous();

  _payload := vibetype_test.friendship_notification_payload('friendship_requested', accountB);
  IF _payload IS NULL THEN RAISE 'No friendship_requested notification for the recipient.'; END IF;
  IF _payload #>> '{data,recipient,email_address}' <> 'email+b@example.com'
    OR _payload #>> '{data,recipient,username}' <> 'username-b'
    OR _payload #>> '{data,sender,account_id}' <> accountA::TEXT
    OR _payload #>> '{data,sender,username}' <> 'username-a'
    OR _payload #>> '{data,friendship_id}' IS NULL
    OR _payload #>> '{template,language}' NOT IN ('de', 'en')
  THEN
    RAISE 'Unexpected friendship_requested payload: %', _payload;
  END IF;

  PERFORM vibetype_test.invoker_set(accountB);
  PERFORM vibetype.friendship_request(accountA);
  PERFORM vibetype_test.invoker_set_previous();

  _payload := vibetype_test.friendship_notification_payload('friendship_accepted', accountA);
  IF _payload IS NULL OR _payload #>> '{data,sender,account_id}' <> accountB::TEXT THEN
    RAISE 'No friendship_accepted notification for the requester: %', _payload;
  END IF;
  IF vibetype_test.friendship_notification_count() <> 2 THEN
    RAISE 'Unexpected number of friendship notifications.';
  END IF;
END $$;
ROLLBACK TO SAVEPOINT friendship_notification;

ROLLBACK;
