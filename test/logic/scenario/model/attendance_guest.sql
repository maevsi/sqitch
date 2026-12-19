\echo test_attendance_guest...

BEGIN;

SAVEPOINT attendance_guest;
DO $$
DECLARE
  accountA UUID;
  accountB UUID;
  accountC UUID;
  accountO UUID;
  attendanceB UUID;
  attendanceN UUID;
  contactB UUID;
  contactN UUID;
  eventO UUID;
  guestB UUID;
  guestN UUID;
  _count INTEGER;
  _result vibetype.attendance_guest;
BEGIN
  accountA := vibetype_test.account_registration_verified('username-a', 'email+a@example.com');
  accountB := vibetype_test.account_registration_verified('username-b', 'email+b@example.com');
  accountC := vibetype_test.account_registration_verified('username-c', 'email+c@example.com');
  accountO := vibetype_test.account_registration_verified('username-o', 'email+o@example.com');

  eventO := vibetype_test.event_create(accountO, 'Event by O', 'event-by-o', '2025-06-01 20:00', 'public');
  contactB := vibetype_test.contact_create(accountO, 'email+b@example.com');
  contactN := vibetype_test.contact_create(accountO, 'nobody@example.com');

  PERFORM vibetype_test.invoker_set(accountO);
  UPDATE vibetype.contact SET first_name = 'Bea', last_name = 'Secret', phone_number = '+49123456789' WHERE id = contactB;
  UPDATE vibetype.contact SET first_name = 'Nobody' WHERE id = contactN;
  PERFORM vibetype_test.invoker_set_previous();

  guestB := vibetype_test.guest_create(accountO, eventO, contactB);
  guestN := vibetype_test.guest_create(accountO, eventO, contactN);
  attendanceB := vibetype_test.attendance_create(accountO, guestB);
  attendanceN := vibetype_test.attendance_create(accountO, guestN);

  -- another guest with the attendance claim sees first name and account, but not the contact
  PERFORM vibetype_test.invoker_set(accountA);
  PERFORM set_config('jwt.claims.attendances', json_build_array(attendanceB, attendanceN)::TEXT, true);

  _result := vibetype.attendance_guest(attendanceB);
  IF _result.first_name IS DISTINCT FROM 'Bea' OR _result.account_id IS DISTINCT FROM accountB OR _result.username IS DISTINCT FROM 'username-b' THEN
    RAISE 'Unexpected attendance guest: %', _result;
  END IF;

  _result := vibetype.attendance_guest(attendanceN);
  IF _result.first_name IS DISTINCT FROM 'Nobody' OR _result.account_id IS NOT NULL OR _result.username IS NOT NULL THEN
    RAISE 'Unexpected attendance guest without account: %', _result;
  END IF;

  SELECT count(*) INTO _count FROM vibetype.contact WHERE id IN (contactB, contactN);
  IF _count <> 0 THEN
    RAISE 'The attendance claim made a contact row visible.';
  END IF;
  PERFORM vibetype_test.invoker_set_previous();

  -- without the claim: nothing
  PERFORM vibetype_test.invoker_set(accountC);
  PERFORM set_config('jwt.claims.attendances', '[]', true);
  IF (vibetype.attendance_guest(attendanceB)).first_name IS NOT NULL THEN
    RAISE 'An account without an attendance claim received a guest.';
  END IF;
  PERFORM vibetype_test.invoker_set_previous();

  -- anonymous without the claim: nothing
  PERFORM vibetype_test.invoker_set_anonymous();
  PERFORM set_config('jwt.claims.attendances', '', true);
  IF (vibetype.attendance_guest(attendanceB)).first_name IS NOT NULL THEN
    RAISE 'An anonymous caller without an attendance claim received a guest.';
  END IF;

  -- anonymous with the claim
  PERFORM set_config('jwt.claims.attendances', json_build_array(attendanceB)::TEXT, true);
  IF (vibetype.attendance_guest(attendanceB)).first_name IS DISTINCT FROM 'Bea' THEN
    RAISE 'An anonymous caller with an attendance claim did not receive the guest.';
  END IF;
  PERFORM vibetype_test.invoker_set_previous();

  -- the organizer
  PERFORM vibetype_test.invoker_set(accountO);
  IF (vibetype.attendance_guest(attendanceB)).first_name IS DISTINCT FROM 'Bea' THEN
    RAISE 'The organizer did not receive the guest.';
  END IF;
  PERFORM vibetype_test.invoker_set_previous();

  -- blocks in both directions
  PERFORM vibetype_test.account_block_create(accountB, accountA);
  PERFORM vibetype_test.invoker_set(accountA);
  PERFORM set_config('jwt.claims.attendances', json_build_array(attendanceB, attendanceN)::TEXT, true);
  IF (vibetype.attendance_guest(attendanceB)).first_name IS NOT NULL THEN
    RAISE 'A guest that blocked the invoker was returned.';
  END IF;
  IF (vibetype.attendance_guest(attendanceN)).first_name IS NULL THEN
    RAISE 'An unrelated guest was withheld.';
  END IF;
  PERFORM vibetype_test.invoker_set_previous();
  PERFORM vibetype_test.account_block_delete(accountB, accountA);

  PERFORM vibetype_test.account_block_create(accountA, accountB);
  PERFORM vibetype_test.invoker_set(accountA);
  IF (vibetype.attendance_guest(attendanceB)).first_name IS NOT NULL THEN
    RAISE 'A guest blocked by the invoker was returned.';
  END IF;
  PERFORM vibetype_test.invoker_set_previous();
  PERFORM vibetype_test.account_block_delete(accountA, accountB);

  -- the organizer's block hides the guest from the organizer
  PERFORM vibetype_test.account_block_create(accountO, accountB);
  PERFORM vibetype_test.invoker_set(accountO);
  IF (vibetype.attendance_guest(attendanceB)).first_name IS NOT NULL THEN
    RAISE 'A guest blocked by the organizer was returned to the organizer.';
  END IF;
  PERFORM vibetype_test.invoker_set_previous();
END $$;
ROLLBACK TO SAVEPOINT attendance_guest;

ROLLBACK;
