\echo test_event_search...

BEGIN;

SAVEPOINT event_search_basic;
DO $$
DECLARE
  accountA UUID;
  eventA UUID;
  eventB UUID;
  eventC UUID;
  searchResults UUID[];
BEGIN
  accountA := vibetype_test.account_registration_verified('a', 'a@example.com');

  eventA := vibetype_test.event_create(accountA, 'Summer Party', 'summer-party', '2099-06-01 20:00', 'public');
  eventB := vibetype_test.event_create(accountA, 'Winter Gala', 'winter-gala', '2099-12-01 19:00', 'public');
  eventC := vibetype_test.event_create(accountA, 'Spring Festival', 'spring-festival', '2099-03-01 15:00', 'public');

  PERFORM vibetype_test.invoker_set(accountA);

  -- Search for "summer"
  searchResults := ARRAY(SELECT id FROM vibetype.event_search('summer'));

  IF NOT (eventA = ANY(searchResults)) THEN
    RAISE EXCEPTION 'Test failed: search for "summer" should include Summer Party event';
  END IF;

  IF eventB = ANY(searchResults) THEN
    RAISE EXCEPTION 'Test failed: search for "summer" should not include Winter Gala event';
  END IF;
END $$;
ROLLBACK TO SAVEPOINT event_search_basic;

SAVEPOINT event_search_multiple_words;
DO $$
DECLARE
  accountA UUID;
  eventA UUID;
  eventB UUID;
  searchResults UUID[];
BEGIN
  accountA := vibetype_test.account_registration_verified('a', 'a@example.com');

  eventA := vibetype_test.event_create(accountA, 'Birthday Party', 'birthday-party', '2099-06-01 20:00', 'public');
  eventB := vibetype_test.event_create(accountA, 'Anniversary Celebration', 'anniversary', '2099-07-01 18:00', 'public');

  PERFORM vibetype_test.invoker_set(accountA);

  -- Search for "party"
  searchResults := ARRAY(SELECT id FROM vibetype.event_search('party'));

  IF NOT (eventA = ANY(searchResults)) THEN
    RAISE EXCEPTION 'Test failed: search for "party" should include Birthday Party event';
  END IF;

  -- Search for both events with general term
  searchResults := ARRAY(SELECT id FROM vibetype.event_search('celebration'));

  IF NOT (eventB = ANY(searchResults)) THEN
    RAISE EXCEPTION 'Test failed: search for "celebration" should return at least Anniversary event';
  END IF;
END $$;
ROLLBACK TO SAVEPOINT event_search_multiple_words;

SAVEPOINT event_search_empty;
DO $$
DECLARE
  accountA UUID;
  eventA UUID;
  searchResults UUID[];
BEGIN
  accountA := vibetype_test.account_registration_verified('a', 'a@example.com');
  eventA := vibetype_test.event_create(accountA, 'Test Event', 'test-event', '2099-06-01 20:00', 'public');

  PERFORM vibetype_test.invoker_set(accountA);

  -- Search for non-existent term
  searchResults := ARRAY(SELECT id FROM vibetype.event_search('nonexistentterm'));

  IF array_length(searchResults, 1) > 0 THEN
    RAISE EXCEPTION 'Test failed: search for non-existent term should return empty results';
  END IF;
END $$;
ROLLBACK TO SAVEPOINT event_search_empty;

SAVEPOINT event_search_language;
DO $$
DECLARE
  accountA UUID;
  eventA UUID;
  searchResults UUID[];
BEGIN
  accountA := vibetype_test.account_registration_verified('a', 'a@example.com');
  eventA := vibetype_test.event_create(accountA, 'German Event Veranstaltung', 'german-event', '2099-06-01 20:00', 'public');

  PERFORM vibetype_test.invoker_set(accountA);

  -- The event's `language` column is never set by `vibetype_test.event_create()` (stays NULL), so this
  -- also covers searching an event whose language differs from (or is unknown relative to) the query.
  -- Search using an English word.
  searchResults := ARRAY(SELECT id FROM vibetype.event_search('event'));

  IF NOT (eventA = ANY(searchResults)) THEN
    RAISE EXCEPTION 'Test failed: search should find event via its English word';
  END IF;

  -- Search using a German word, stemmed differently than English (Veranstaltungen -> Veranstaltung).
  searchResults := ARRAY(SELECT id FROM vibetype.event_search('Veranstaltungen'));

  IF NOT (eventA = ANY(searchResults)) THEN
    RAISE EXCEPTION 'Test failed: search should find event via a German-stemmed plural';
  END IF;
END $$;
ROLLBACK TO SAVEPOINT event_search_language;

SAVEPOINT event_search_prefix;
DO $$
DECLARE
  accountA UUID;
  eventA UUID;
  searchResults UUID[];
BEGIN
  accountA := vibetype_test.account_registration_verified('a', 'a@example.com');
  eventA := vibetype_test.event_create(accountA, 'Jazz Concert', 'jazz-concert', '2099-06-01 20:00', 'public');

  PERFORM vibetype_test.invoker_set(accountA);

  -- Search for an incomplete word, as typed live in a search box.
  searchResults := ARRAY(SELECT id FROM vibetype.event_search('conc'));

  IF NOT (eventA = ANY(searchResults)) THEN
    RAISE EXCEPTION 'Test failed: search for "conc" should match "Concert" by prefix';
  END IF;
END $$;
ROLLBACK TO SAVEPOINT event_search_prefix;

SAVEPOINT event_search_typo;
DO $$
DECLARE
  accountA UUID;
  eventA UUID;
  searchResults UUID[];
BEGIN
  accountA := vibetype_test.account_registration_verified('a', 'a@example.com');
  eventA := vibetype_test.event_create(accountA, 'Jazz Concert', 'jazz-concert', '2099-06-01 20:00', 'public');

  PERFORM vibetype_test.invoker_set(accountA);

  -- Search with a typo in the name, falling back to trigram similarity.
  searchResults := ARRAY(SELECT id FROM vibetype.event_search('Comcert'));

  IF NOT (eventA = ANY(searchResults)) THEN
    RAISE EXCEPTION 'Test failed: search for "Comcert" should match "Concert" via typo tolerance';
  END IF;
END $$;
ROLLBACK TO SAVEPOINT event_search_typo;

SAVEPOINT event_search_rank_configs_covered;
DO $$
DECLARE
  _derived_configs regconfig[];
  _handled_configs regconfig[] := ARRAY['german', 'english', 'simple']::regconfig[];
BEGIN
  SELECT ARRAY(
    SELECT DISTINCT vibetype.language_iso_full_text_search(language)
    FROM unnest(enum_range(NULL::vibetype.language)) AS language
    UNION
    SELECT 'simple'::regconfig
  ) INTO _derived_configs;

  IF NOT (_derived_configs <@ _handled_configs) THEN
    RAISE EXCEPTION 'Test failed: vibetype.language_iso_full_text_search() now produces % which vibetype.event_search_rank() does not have a matching OR branch for (it only handles %). Add a matching literal branch to event_search_rank()''s WHERE clause in function_event_search.sql.', _derived_configs, _handled_configs;
  END IF;
END $$;
ROLLBACK TO SAVEPOINT event_search_rank_configs_covered;

SAVEPOINT event_search_anonymous;
DO $$
DECLARE
  accountA UUID;
  eventPrivate UUID;
  eventPublic UUID;
  searchResults UUID[];
BEGIN
  accountA := vibetype_test.account_registration_verified('a', 'a@example.com');

  PERFORM vibetype_test.invoker_set(accountA);

  INSERT INTO vibetype.event (created_by, name, slug, start, visibility, time_zone) VALUES
    (accountA, 'Anonymous Public', 'anonymous-public', now() + interval '1 hour', 'public', 'Europe/Berlin'),
    (accountA, 'Anonymous Private', 'anonymous-private', now() + interval '1 hour', 'private', 'Europe/Berlin');

  SELECT id INTO eventPublic FROM vibetype.event WHERE slug = 'anonymous-public';
  SELECT id INTO eventPrivate FROM vibetype.event WHERE slug = 'anonymous-private';

  PERFORM vibetype_test.invoker_set_anonymous();

  SELECT array_agg(id) INTO searchResults FROM vibetype.event_search('Anonymous');

  IF NOT (eventPublic = ANY(searchResults)) THEN
    RAISE EXCEPTION 'Test failed (event_search_anonymous): anonymous invoker did not find the public event.';
  END IF;

  IF eventPrivate = ANY(searchResults) THEN
    RAISE EXCEPTION 'Test failed (event_search_anonymous): anonymous invoker found a private event.';
  END IF;
END $$;
ROLLBACK TO SAVEPOINT event_search_anonymous;

SAVEPOINT event_search_include_ended;
DO $$
DECLARE
  accountA UUID;
  eventEndedExplicit UUID;
  eventEndedImplicit UUID;
  eventUpcomingExplicit UUID;
  eventUpcomingImplicit UUID;
  searchResults UUID[];
BEGIN
  accountA := vibetype_test.account_registration_verified('a', 'a@example.com');

  PERFORM vibetype_test.invoker_set(accountA);

  INSERT INTO vibetype.event (created_by, name, slug, start, "end", visibility, time_zone) VALUES
    (accountA, 'Ended Explicit', 'ended-explicit', now() - interval '3 hours', now() - interval '1 hour', 'public', 'Europe/Berlin'),
    (accountA, 'Ended Implicit', 'ended-implicit', now() - interval '1 hour', NULL, 'public', 'Europe/Berlin'),
    (accountA, 'Upcoming Explicit', 'upcoming-explicit', now() - interval '1 hour', now() + interval '1 hour', 'public', 'Europe/Berlin'),
    (accountA, 'Upcoming Implicit', 'upcoming-implicit', now() + interval '1 hour', NULL, 'public', 'Europe/Berlin');

  SELECT id INTO eventEndedExplicit FROM vibetype.event WHERE slug = 'ended-explicit';
  SELECT id INTO eventEndedImplicit FROM vibetype.event WHERE slug = 'ended-implicit';
  SELECT id INTO eventUpcomingExplicit FROM vibetype.event WHERE slug = 'upcoming-explicit';
  SELECT id INTO eventUpcomingImplicit FROM vibetype.event WHERE slug = 'upcoming-implicit';

  searchResults := ARRAY(SELECT id FROM vibetype.event_search('Ended') UNION ALL SELECT id FROM vibetype.event_search('Upcoming'));

  IF eventEndedExplicit = ANY(searchResults) THEN
    RAISE EXCEPTION 'Test failed: default search should exclude an event whose end is in the past';
  END IF;

  IF eventEndedImplicit = ANY(searchResults) THEN
    RAISE EXCEPTION 'Test failed: default search should exclude an event without end whose start is in the past';
  END IF;

  IF NOT (eventUpcomingExplicit = ANY(searchResults)) THEN
    RAISE EXCEPTION 'Test failed: default search should include an event whose end is in the future';
  END IF;

  IF NOT (eventUpcomingImplicit = ANY(searchResults)) THEN
    RAISE EXCEPTION 'Test failed: default search should include an event without end whose start is in the future';
  END IF;

  searchResults := ARRAY(SELECT id FROM vibetype.event_search('Ended', include_ended => NULL) UNION ALL SELECT id FROM vibetype.event_search('Upcoming', include_ended => NULL));

  IF eventEndedExplicit = ANY(searchResults) OR eventEndedImplicit = ANY(searchResults) THEN
    RAISE EXCEPTION 'Test failed: a NULL include_ended should behave like false';
  END IF;

  IF NOT (eventUpcomingExplicit = ANY(searchResults) AND eventUpcomingImplicit = ANY(searchResults)) THEN
    RAISE EXCEPTION 'Test failed: a NULL include_ended should still include upcoming events';
  END IF;

  searchResults := ARRAY(SELECT id FROM vibetype.event_search('Ended', include_ended => true) UNION ALL SELECT id FROM vibetype.event_search('Upcoming', include_ended => true));

  IF NOT (
    eventEndedExplicit = ANY(searchResults)
    AND eventEndedImplicit = ANY(searchResults)
    AND eventUpcomingExplicit = ANY(searchResults)
    AND eventUpcomingImplicit = ANY(searchResults)
  ) THEN
    RAISE EXCEPTION 'Test failed: search with include_ended should return all four events';
  END IF;
END $$;
ROLLBACK TO SAVEPOINT event_search_include_ended;

SAVEPOINT event_search_invisible;
DO $$
DECLARE
  accountA UUID;
  accountB UUID;
  eventHidden UUID;
  eventVisible UUID;
  searchResults UUID[];
  _query TEXT;
BEGIN
  accountA := vibetype_test.account_registration_verified('a', 'a@example.com');
  accountB := vibetype_test.account_registration_verified('b', 'b@example.com');

  eventHidden := vibetype_test.event_create(accountA, 'Zebras', 'secret-zebra', '2099-06-01 20:00', 'private');
  eventVisible := vibetype_test.event_create(accountA, 'Zebra', 'public-zebra', '2099-06-01 20:00', 'public');

  PERFORM vibetype_test.invoker_set(accountB);

  -- Both the full-text match and the trigram typo match must drop the invisible event.
  FOREACH _query IN ARRAY ARRAY['zebra', 'Zebrra'] LOOP
    searchResults := ARRAY(SELECT id FROM vibetype.event_search(_query));

    IF eventHidden = ANY(searchResults) THEN
      RAISE EXCEPTION 'Test failed: search for "%" returned an event the invoker cannot see', _query;
    END IF;

    IF NOT (eventVisible = ANY(searchResults)) THEN
      RAISE EXCEPTION 'Test failed: search for "%" should return the visible event', _query;
    END IF;
  END LOOP;
END $$;
ROLLBACK TO SAVEPOINT event_search_invisible;

SAVEPOINT event_search_match_privileges;
DO $$
BEGIN
  -- event_search_match() reveals ids of events regardless of visibility when called directly, so only the API roles that search through event_search() may execute it.
  IF pg_catalog.has_function_privilege('public', 'vibetype.event_search_match(TEXT)', 'EXECUTE') THEN
    RAISE EXCEPTION 'Test failed (event_search_match_privileges): PUBLIC can execute event_search_match.';
  END IF;
END $$;
ROLLBACK TO SAVEPOINT event_search_match_privileges;

ROLLBACK;
