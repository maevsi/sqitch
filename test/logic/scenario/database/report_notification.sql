\echo test_report_notification...

BEGIN;

SAVEPOINT report_notification_event;
DO $$
DECLARE
  accountA UUID;
  accountB UUID;
  eventB UUID;
  _payload JSONB;
  _report_id UUID;
BEGIN
  accountA := vibetype_test.account_registration_verified('a', 'a@example.com');
  accountB := vibetype_test.account_registration_verified('b', 'b@example.com');
  eventB := vibetype_test.event_create(accountB, 'Event by B', 'event-by-b', '2025-06-01 20:00', 'public');

  PERFORM vibetype_test.invoker_set(accountA);

  INSERT INTO vibetype.report(created_by, target_event_id, reason)
  VALUES (accountA, eventB, 'spam')
  RETURNING id INTO _report_id;

  PERFORM vibetype_test.invoker_set_empty();

  SELECT payload::jsonb INTO _payload FROM vibetype_private.notification WHERE channel = 'report';

  IF _payload IS NULL
    OR _payload->>'id' != _report_id::text
    OR _payload->>'reason' != 'spam'
    OR _payload->'createdBy'->>'username' != 'a'
    OR _payload->'targetEvent'->>'createdByUsername' != 'b'
    OR _payload->'targetEvent'->>'slug' != 'event-by-b'
    OR _payload->'targetAccount' != 'null'::jsonb
  THEN
    RAISE EXCEPTION 'Test failed (report_notification_event): unexpected payload %', _payload;
  END IF;
END $$;
ROLLBACK TO SAVEPOINT report_notification_event;

SAVEPOINT report_notification_reason_long;
DO $$
DECLARE
  accountA UUID;
  accountB UUID;
  _payload JSONB;
BEGIN
  accountA := vibetype_test.account_registration_verified('a', 'a@example.com');
  accountB := vibetype_test.account_registration_verified('b', 'b@example.com');

  PERFORM vibetype_test.invoker_set(accountA);

  -- each control character escapes to six bytes, inflating the payload past its limit
  INSERT INTO vibetype.report(created_by, target_account_id, reason)
  VALUES (accountA, accountB, repeat(chr(1), 2000));

  PERFORM vibetype_test.invoker_set_empty();

  SELECT payload::jsonb INTO _payload FROM vibetype_private.notification WHERE channel = 'report';

  IF _payload IS NULL OR char_length(_payload->>'reason') != 501 OR _payload->'targetAccount'->>'username' != 'b' THEN
    RAISE EXCEPTION 'Test failed (report_notification_reason_long): unexpected payload %', _payload;
  END IF;
END $$;
ROLLBACK TO SAVEPOINT report_notification_reason_long;

ROLLBACK;
