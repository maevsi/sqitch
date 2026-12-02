\echo test_event/constraints...

BEGIN;

-- Test description field with exactly 10000 characters (boundary)
SAVEPOINT event_insert_description_exact_10000;
DO $$
DECLARE
  accountA UUID;
  description_10000 TEXT := repeat('a', 10000);
  event_id UUID;
BEGIN
  accountA := vibetype_test.account_registration_verified('a', 'a@example.com');
  PERFORM vibetype_test.invoker_set(accountA);

  INSERT INTO vibetype.event(created_by, name, slug, start, visibility, description, time_zone)
  VALUES (accountA, 'Test Event', 'test-event', NOW(), 'public', description_10000, 'Europe/Berlin')
  RETURNING id INTO event_id;

  IF event_id IS NULL THEN
    RAISE EXCEPTION 'Test failed (event_insert_description_exact_10000): event not created';
  END IF;
END $$;
ROLLBACK TO SAVEPOINT event_insert_description_exact_10000;

-- Test description field with 10001 characters (should fail)
SAVEPOINT event_insert_description_too_long;
DO $$
DECLARE
  accountA UUID;
  description_10001 TEXT := repeat('a', 10001);
BEGIN
  accountA := vibetype_test.account_registration_verified('a', 'a@example.com');
  PERFORM vibetype_test.invoker_set(accountA);

  BEGIN
    INSERT INTO vibetype.event(created_by, name, slug, start, visibility, description, time_zone)
    VALUES (accountA, 'Test Event', 'test-event', NOW(), 'public', description_10001, 'Europe/Berlin');
    RAISE EXCEPTION 'Test failed (event_insert_description_too_long): description with 10001 characters accepted';
  EXCEPTION
    WHEN check_violation THEN
      NULL;
    WHEN OTHERS THEN
      RAISE;
  END;
END $$;
ROLLBACK TO SAVEPOINT event_insert_description_too_long;

-- Test name field with exactly 100 characters (boundary)
SAVEPOINT event_insert_name_exact_100;
DO $$
DECLARE
  accountA UUID;
  name_100 TEXT := repeat('a', 100);
  event_id UUID;
BEGIN
  accountA := vibetype_test.account_registration_verified('a', 'a@example.com');
  PERFORM vibetype_test.invoker_set(accountA);

  INSERT INTO vibetype.event(created_by, name, slug, start, visibility, time_zone)
  VALUES (accountA, name_100, 'test-event', NOW(), 'public', 'Europe/Berlin')
  RETURNING id INTO event_id;

  IF event_id IS NULL THEN
    RAISE EXCEPTION 'Test failed (event_insert_name_exact_100): event not created';
  END IF;
END $$;
ROLLBACK TO SAVEPOINT event_insert_name_exact_100;

-- Test name field with 101 characters (should fail)
SAVEPOINT event_insert_name_too_long;
DO $$
DECLARE
  accountA UUID;
  name_101 TEXT := repeat('a', 101);
BEGIN
  accountA := vibetype_test.account_registration_verified('a', 'a@example.com');
  PERFORM vibetype_test.invoker_set(accountA);

  BEGIN
    INSERT INTO vibetype.event(created_by, name, slug, start, visibility, time_zone)
    VALUES (accountA, name_101, 'test-event', NOW(), 'public', 'Europe/Berlin');
    RAISE EXCEPTION 'Test failed (event_insert_name_too_long): name with 101 characters accepted';
  EXCEPTION
    WHEN check_violation THEN
      NULL;
    WHEN OTHERS THEN
      RAISE;
  END;
END $$;
ROLLBACK TO SAVEPOINT event_insert_name_too_long;

-- Test slug field with exactly 100 characters (boundary)
SAVEPOINT event_insert_slug_exact_100;
DO $$
DECLARE
  accountA UUID;
  slug_100 TEXT := repeat('a', 100);
  event_id UUID;
BEGIN
  accountA := vibetype_test.account_registration_verified('a', 'a@example.com');
  PERFORM vibetype_test.invoker_set(accountA);

  INSERT INTO vibetype.event(created_by, name, slug, start, visibility, time_zone)
  VALUES (accountA, 'Test Event', slug_100, NOW(), 'public', 'Europe/Berlin')
  RETURNING id INTO event_id;

  IF event_id IS NULL THEN
    RAISE EXCEPTION 'Test failed (event_insert_slug_exact_100): event not created';
  END IF;
END $$;
ROLLBACK TO SAVEPOINT event_insert_slug_exact_100;

-- Test slug field with 101 characters (should fail)
SAVEPOINT event_insert_slug_too_long;
DO $$
DECLARE
  accountA UUID;
  slug_101 TEXT := repeat('a', 101);
BEGIN
  accountA := vibetype_test.account_registration_verified('a', 'a@example.com');
  PERFORM vibetype_test.invoker_set(accountA);

  BEGIN
    INSERT INTO vibetype.event(created_by, name, slug, start, visibility, time_zone)
    VALUES (accountA, 'Test Event', slug_101, NOW(), 'public', 'Europe/Berlin');
    RAISE EXCEPTION 'Test failed (event_insert_slug_too_long): slug with 101 characters accepted';
  EXCEPTION
    WHEN check_violation THEN
      NULL;
    WHEN OTHERS THEN
      RAISE;
  END;
END $$;
ROLLBACK TO SAVEPOINT event_insert_slug_too_long;

-- Test url field with exactly 2000 characters (boundary)
SAVEPOINT event_insert_url_exact_2000;
DO $$
DECLARE
  accountA UUID;
  url_2000 TEXT := 'https://example.com/' || repeat('a', 1980);
  event_id UUID;
BEGIN
  accountA := vibetype_test.account_registration_verified('a', 'a@example.com');
  PERFORM vibetype_test.invoker_set(accountA);

  INSERT INTO vibetype.event(created_by, name, slug, start, visibility, url, time_zone)
  VALUES (accountA, 'Test Event', 'test-event', NOW(), 'public', url_2000, 'Europe/Berlin')
  RETURNING id INTO event_id;

  IF event_id IS NULL THEN
    RAISE EXCEPTION 'Test failed (event_insert_url_exact_2000): event not created';
  END IF;
END $$;
ROLLBACK TO SAVEPOINT event_insert_url_exact_2000;

-- Test url field with 2001 characters (should fail)
SAVEPOINT event_insert_url_too_long;
DO $$
DECLARE
  accountA UUID;
  url_2001 TEXT := 'https://example.com/' || repeat('a', 1981);
BEGIN
  accountA := vibetype_test.account_registration_verified('a', 'a@example.com');
  PERFORM vibetype_test.invoker_set(accountA);

  BEGIN
    INSERT INTO vibetype.event(created_by, name, slug, start, visibility, url, time_zone)
    VALUES (accountA, 'Test Event', 'test-event', NOW(), 'public', url_2001, 'Europe/Berlin');
    RAISE EXCEPTION 'Test failed (event_insert_url_too_long): url with 2001 characters accepted';
  EXCEPTION
    WHEN check_violation THEN
      NULL;
    WHEN OTHERS THEN
      RAISE;
  END;
END $$;
ROLLBACK TO SAVEPOINT event_insert_url_too_long;

SAVEPOINT event_effective_end;
DO $$
DECLARE
  accountA UUID;
  event_id UUID;
BEGIN
  accountA := vibetype_test.account_registration_verified('a', 'a@example.com');
  PERFORM vibetype_test.invoker_set(accountA);

  INSERT INTO vibetype.event(created_by, name, slug, start, "end", visibility, time_zone)
  VALUES (accountA, 'Test Event', 'test-event', '2025-06-01 20:00', '2025-06-01 22:00', 'public', 'Europe/Berlin')
  RETURNING id INTO event_id;

  IF (SELECT effective_end FROM vibetype.event WHERE id = event_id) IS DISTINCT FROM '2025-06-01 22:00'::TIMESTAMPTZ THEN
    RAISE EXCEPTION 'Test failed (event_effective_end): an explicit end must be the effective end';
  END IF;

  UPDATE vibetype.event SET "end" = NULL WHERE id = event_id;

  IF (SELECT effective_end FROM vibetype.event WHERE id = event_id) IS DISTINCT FROM '2025-06-01 20:00'::TIMESTAMPTZ THEN
    RAISE EXCEPTION 'Test failed (event_effective_end): without an end the start must be the effective end';
  END IF;

  UPDATE vibetype.event SET start = '2025-06-02 20:00' WHERE id = event_id;

  IF (SELECT effective_end FROM vibetype.event WHERE id = event_id) IS DISTINCT FROM '2025-06-02 20:00'::TIMESTAMPTZ THEN
    RAISE EXCEPTION 'Test failed (event_effective_end): the effective end must follow an update of the start';
  END IF;
END $$;
ROLLBACK TO SAVEPOINT event_effective_end;

-- Test invitation_text with exactly 1000 characters and every placeholder
SAVEPOINT event_invitation_text_valid;
DO $$
DECLARE
  accountA UUID;
  event_id UUID;
  text_valid TEXT := 'Hi {name}, {organizer} invites you to {event} on {start}: {link} }';
BEGIN
  accountA := vibetype_test.account_registration_verified('a', 'a@example.com');
  PERFORM vibetype_test.invoker_set(accountA);

  INSERT INTO vibetype.event(created_by, name, slug, start, visibility, invitation_text, time_zone)
  VALUES (accountA, 'Test Event', 'test-event', NOW(), 'public', text_valid || repeat('a', 1000 - char_length(text_valid)), 'Europe/Berlin')
  RETURNING id INTO event_id;

  IF event_id IS NULL THEN
    RAISE EXCEPTION 'Test failed (event_invitation_text_valid): event not created';
  END IF;

  UPDATE vibetype.event SET invitation_text = '{link}' WHERE id = event_id;
END $$;
ROLLBACK TO SAVEPOINT event_invitation_text_valid;

-- Test invitation_text values the check rejects
SAVEPOINT event_invitation_text_invalid;
DO $$
DECLARE
  accountA UUID;
  text_invalid TEXT;
BEGIN
  accountA := vibetype_test.account_registration_verified('a', 'a@example.com');
  PERFORM vibetype_test.invoker_set(accountA);

  FOREACH text_invalid IN ARRAY ARRAY['', repeat('a', 1001), 'Hi {email}', 'Hi {name', 'Hi {{name}}', '{ name}'] LOOP
    BEGIN
      INSERT INTO vibetype.event(created_by, name, slug, start, visibility, invitation_text, time_zone)
      VALUES (accountA, 'Test Event', 'test-event', NOW(), 'public', text_invalid, 'Europe/Berlin');
      RAISE EXCEPTION 'Test failed (event_invitation_text_invalid): invitation text "%" accepted', left(text_invalid, 20);
    EXCEPTION
      WHEN check_violation THEN
        NULL;
    END;
  END LOOP;
END $$;
ROLLBACK TO SAVEPOINT event_invitation_text_invalid;

-- Test time_zone accepts IANA names and rejects anything else, including its absence
SAVEPOINT event_time_zone;
DO $$
DECLARE
  accountA UUID;
  event_id UUID;
  time_zone_invalid TEXT;
BEGIN
  accountA := vibetype_test.account_registration_verified('a', 'a@example.com');
  PERFORM vibetype_test.invoker_set(accountA);

  BEGIN
    INSERT INTO vibetype.event(created_by, name, slug, start, visibility)
    VALUES (accountA, 'Test Event', 'test-event', NOW(), 'public');
    RAISE EXCEPTION 'Test failed (event_time_zone): an event without time zone accepted';
  EXCEPTION
    WHEN check_violation OR not_null_violation THEN
      NULL;
  END;

  INSERT INTO vibetype.event(created_by, name, slug, start, visibility, time_zone)
  VALUES (accountA, 'Test Event', 'test-event', NOW(), 'public', 'Europe/Berlin')
  RETURNING id INTO event_id;

  UPDATE vibetype.event SET time_zone = 'America/New_York' WHERE id = event_id;

  IF (SELECT time_zone FROM vibetype.event WHERE id = event_id) IS DISTINCT FROM 'America/New_York' THEN
    RAISE EXCEPTION 'Test failed (event_time_zone): the time zone must be updatable';
  END IF;

  FOREACH time_zone_invalid IN ARRAY ARRAY['', 'Invalid/Zone', 'europe/berlin', NULL] LOOP
    BEGIN
      UPDATE vibetype.event SET time_zone = time_zone_invalid WHERE id = event_id;
      RAISE EXCEPTION 'Test failed (event_time_zone): time zone "%" accepted', time_zone_invalid;
    EXCEPTION
      WHEN check_violation OR not_null_violation THEN
        NULL;
    END;
  END LOOP;
END $$;
ROLLBACK TO SAVEPOINT event_time_zone;

ROLLBACK;
