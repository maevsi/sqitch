\echo test_event_urls...

BEGIN;

-- Valid URL lists are stored: several distinct https URLs, and the longest allowed URL.
SAVEPOINT event_urls_valid;
DO $$
DECLARE
  _account_id UUID;
  _event_id UUID;
  _long_url TEXT := 'https://' || repeat('a', 1992);
BEGIN
  _account_id := vibetype_test.account_registration_verified('a', 'a@example.com');
  _event_id := vibetype_test.event_create(_account_id, 'Event', 'event', '2099-01-01 20:00', 'public');

  PERFORM vibetype_test.invoker_set(_account_id);
  UPDATE vibetype.event SET urls = ARRAY['https://example.com/a', 'https://example.org/b'] WHERE id = _event_id;
  UPDATE vibetype.event SET urls = ARRAY[_long_url] WHERE id = _event_id;

  IF (SELECT char_length(urls[1]) FROM vibetype.event WHERE id = _event_id) <> 2000 THEN
    RAISE EXCEPTION 'Test failed (event_urls_valid): the URL of 2000 characters was not stored';
  END IF;
  PERFORM vibetype_test.invoker_set_previous();
END $$;
ROLLBACK TO SAVEPOINT event_urls_valid;

-- Invalid URL lists are rejected: not https, whitespace, NULL, duplicates, too long.
SAVEPOINT event_urls_invalid;
DO $$
DECLARE
  _account_id UUID;
  _candidate TEXT;
  _candidates TEXT[] := ARRAY[
    '{"http://example.com"}',
    '{"https://example.com/a b"}',
    '{"https://example.com/a","https://example.com/a"}',
    '{NULL}',
    '{"https://' || repeat('a', 1993) || '"}'
  ];
  _event_id UUID;
BEGIN
  _account_id := vibetype_test.account_registration_verified('a', 'a@example.com');
  _event_id := vibetype_test.event_create(_account_id, 'Event', 'event', '2099-01-01 20:00', 'public');

  PERFORM vibetype_test.invoker_set(_account_id);

  FOREACH _candidate IN ARRAY _candidates LOOP
    BEGIN
      UPDATE vibetype.event SET urls = _candidate::TEXT[] WHERE id = _event_id;
      RAISE EXCEPTION 'Test failed (event_urls_invalid): accepted %', _candidate;
    EXCEPTION
      WHEN check_violation THEN
        NULL;
    END;
  END LOOP;

  BEGIN
    INSERT INTO vibetype.event (created_by, name, slug, start, visibility, urls)
    VALUES (_account_id, 'Duplicate', 'duplicate', '2099-01-01 20:00', 'public', ARRAY['https://example.com/a', 'https://example.com/a']);
    RAISE EXCEPTION 'Test failed (event_urls_invalid): an event with duplicate URLs was inserted';
  EXCEPTION
    WHEN check_violation THEN
      NULL;
  END;

  PERFORM vibetype_test.invoker_set_previous();
END $$;
ROLLBACK TO SAVEPOINT event_urls_invalid;

-- At most 50 URLs per event.
SAVEPOINT event_urls_cardinality;
DO $$
DECLARE
  _account_id UUID;
  _event_id UUID;
  _urls TEXT[];
BEGIN
  _account_id := vibetype_test.account_registration_verified('a', 'a@example.com');
  _event_id := vibetype_test.event_create(_account_id, 'Event', 'event', '2099-01-01 20:00', 'public');
  _urls := ARRAY(SELECT 'https://example.com/' || g FROM generate_series(1, 50) AS g);

  PERFORM vibetype_test.invoker_set(_account_id);
  UPDATE vibetype.event SET urls = _urls WHERE id = _event_id;

  BEGIN
    UPDATE vibetype.event SET urls = _urls || ARRAY['https://example.com/51'] WHERE id = _event_id;
    RAISE EXCEPTION 'Test failed (event_urls_cardinality): 51 URLs accepted';
  EXCEPTION
    WHEN check_violation THEN
      NULL;
  END;
  PERFORM vibetype_test.invoker_set_previous();
END $$;
ROLLBACK TO SAVEPOINT event_urls_cardinality;

-- The backfill sets urls from url. This mirrors the statement in the migration, run for one event.
SAVEPOINT event_urls_backfill;
DO $$
DECLARE
  _account_id UUID;
  _event_id UUID;
BEGIN
  _account_id := vibetype_test.account_registration_verified('a', 'a@example.com');
  _event_id := vibetype_test.event_create(_account_id, 'Event', 'event', '2099-01-01 20:00', 'public');

  PERFORM vibetype_test.invoker_set(_account_id);
  UPDATE vibetype.event SET url = 'https://example.com/event' WHERE id = _event_id;
  UPDATE vibetype.event SET urls = ARRAY[url] WHERE id = _event_id AND url IS NOT NULL;

  IF (SELECT urls FROM vibetype.event WHERE id = _event_id) IS DISTINCT FROM ARRAY['https://example.com/event'] THEN
    RAISE EXCEPTION 'Test failed (event_urls_backfill): urls was not set from url';
  END IF;
  PERFORM vibetype_test.invoker_set_previous();
END $$;
ROLLBACK TO SAVEPOINT event_urls_backfill;

ROLLBACK;
