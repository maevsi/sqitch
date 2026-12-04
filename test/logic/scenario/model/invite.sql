\echo test_invitation...

BEGIN;

DO $$
DECLARE
  accountA UUID;
  accountB UUID;

  contactAB UUID;
  eventA UUID;
  guestAB UUID;

  invitationId UUID;

  rec RECORD;

BEGIN

  accountA := vibetype_test.account_registration_verified('a', 'a@example.com');
  accountB := vibetype_test.account_registration_verified('b', 'b@example.com');
  contactAB := vibetype_test.contact_create(accountA, 'b@example.com');
  eventA := vibetype_test.event_create(accountA, 'Event by A', 'event-by-a', '2025-06-01 20:00', 'public');
  guestAB := vibetype_test.guest_create(accountA, eventA, contactAB);

  PERFORM vibetype_test.invoker_set(accountA);

  BEGIN
    PERFORM vibetype.invite(guestAB, 'de');
    RAISE EXCEPTION 'Test failed: accounts should not be able to send invitation emails';
  EXCEPTION WHEN insufficient_privilege THEN
    NULL;
  END;

  invitationId := vibetype_test.invite(guestAB, 'de');

  SELECT guest_id, created_by, channel INTO rec
  FROM vibetype.notification_invitation
  WHERE id = invitationId;

  IF rec.guest_id != guestAB or rec.created_by != accountA or rec.channel != 'event_invitation' THEN
    RAISE EXCEPTION 'The invitation was not correctly created';
  END IF;

END $$ LANGUAGE plpgsql;

ROLLBACK;