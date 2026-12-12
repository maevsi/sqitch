\echo test_event_recurrence...

BEGIN;

-- Recurrence rules in the shape of RFC 5545 RRULE values are accepted.
SAVEPOINT event_recurrence_rule_valid;
DO $$
DECLARE
  _event_id UUID;
  _organizer_id UUID;
  _rule TEXT;
BEGIN
  _organizer_id := vibetype_test.account_registration_verified('organizer', 'organizer@example.com');
  _event_id := vibetype_test.event_create(_organizer_id, 'Event', 'event', '2099-01-01 20:00', 'public');

  PERFORM vibetype_test.invoker_set(_organizer_id);

  FOREACH _rule IN ARRAY ARRAY[
    'FREQ=DAILY',
    'FREQ=WEEKLY;BYDAY=MO,WE,FR;UNTIL=20991231T235959Z',
    'FREQ=WEEKLY;WKST=SU;BYDAY=TU,TH;UNTIL=20991231',
    'FREQ=MONTHLY;BYDAY=-1FR;COUNT=12',
    'FREQ=MONTHLY;BYDAY=MO,TU,WE,TH,FR;BYSETPOS=-1',
    'FREQ=MONTHLY;BYMONTHDAY=1,15,-1',
    'FREQ=YEARLY;BYMONTH=3;BYMONTHDAY=1;INTERVAL=2',
    'FREQ=YEARLY;BYWEEKNO=20,53;BYDAY=MO',
    'FREQ=YEARLY;BYYEARDAY=1,100,-366',
    'FREQ=HOURLY;BYHOUR=0,9,23;BYMINUTE=0,30,59;BYSECOND=0,60',
    'INTERVAL=2;FREQ=WEEKLY',
    'FREQ=SECONDLY;COUNT=1',
    'FREQ=MINUTELY;INTERVAL=15;COUNT=4'
  ] LOOP
    UPDATE vibetype.event SET recurrence_rule = _rule WHERE id = _event_id;

    IF NOT EXISTS (SELECT 1 FROM vibetype.event WHERE id = _event_id AND recurrence_rule = _rule) THEN
      RAISE EXCEPTION 'Test failed (event_recurrence_rule_valid): rule % was not stored', _rule;
    END IF;
  END LOOP;

  UPDATE vibetype.event SET recurrence_rule = NULL WHERE id = _event_id;

  PERFORM vibetype_test.invoker_set_previous();
END $$;
ROLLBACK TO SAVEPOINT event_recurrence_rule_valid;

-- Recurrence rules that are not in the shape of RFC 5545 RRULE values are rejected.
SAVEPOINT event_recurrence_rule_invalid;
DO $$
DECLARE
  _event_id UUID;
  _organizer_id UUID;
  _rule TEXT;
BEGIN
  _organizer_id := vibetype_test.account_registration_verified('organizer', 'organizer@example.com');
  _event_id := vibetype_test.event_create(_organizer_id, 'Event', 'event', '2099-01-01 20:00', 'public');

  PERFORM vibetype_test.invoker_set(_organizer_id);

  FOREACH _rule IN ARRAY ARRAY[
    '',
    ';',
    'RRULE:FREQ=DAILY',
    'FREQ=DAILY;',
    ';FREQ=DAILY',
    'FREQ=DAILY;;COUNT=2',
    'FREQ=FORTNIGHTLY',
    'BYDAY=MO',
    'freq=daily',
    'FREQ=DAILY;FREQ=WEEKLY',
    'FREQ=WEEKLY;BYDAY=MO;BYDAY=TU',
    'FREQ=DAILY;X-NAME=VALUE',
    'FREQ=DAILY;COUNT=0',
    'FREQ=DAILY;COUNT=',
    'FREQ=DAILY;INTERVAL=-1',
    'FREQ=DAILY;UNTIL=2099-12-31',
    'FREQ=DAILY;UNTIL=20991231T2359',
    'FREQ=DAILY;BYSECOND=61',
    'FREQ=DAILY;BYMINUTE=60',
    'FREQ=DAILY;BYHOUR=24',
    'FREQ=WEEKLY;BYDAY=XX',
    'FREQ=WEEKLY;BYDAY=MO,',
    'FREQ=MONTHLY;BYDAY=54MO',
    'FREQ=MONTHLY;BYMONTHDAY=0',
    'FREQ=MONTHLY;BYMONTHDAY=32',
    'FREQ=YEARLY;BYYEARDAY=367',
    'FREQ=YEARLY;BYWEEKNO=54',
    'FREQ=YEARLY;BYMONTH=13',
    'FREQ=MONTHLY;BYSETPOS=0',
    'FREQ=WEEKLY;WKST=XX',
    'FREQ=DAILY COUNT=2',
    'FREQ=DAILY;COUNT=2' || E'\n',
    'FREQ=DAILY;BYHOUR=' || array_to_string(array_fill('1'::TEXT, ARRAY[500]), ',')
  ] LOOP
    BEGIN
      UPDATE vibetype.event SET recurrence_rule = _rule WHERE id = _event_id;
      RAISE EXCEPTION 'Test failed (event_recurrence_rule_invalid): rule % was accepted', _rule;
    EXCEPTION
      WHEN check_violation THEN
        NULL;
    END;
  END LOOP;

  PERFORM vibetype_test.invoker_set_previous();
END $$;
ROLLBACK TO SAVEPOINT event_recurrence_rule_invalid;

-- A recurrence rule ends either by UNTIL or by COUNT, not by both.
SAVEPOINT event_recurrence_rule_until_count;
DO $$
DECLARE
  _event_id UUID;
  _organizer_id UUID;
BEGIN
  _organizer_id := vibetype_test.account_registration_verified('organizer', 'organizer@example.com');
  _event_id := vibetype_test.event_create(_organizer_id, 'Event', 'event', '2099-01-01 20:00', 'public');

  PERFORM vibetype_test.invoker_set(_organizer_id);

  BEGIN
    UPDATE vibetype.event SET recurrence_rule = 'FREQ=DAILY;UNTIL=20991231T000000Z;COUNT=5' WHERE id = _event_id;
    RAISE EXCEPTION 'Test failed (event_recurrence_rule_until_count): a rule with UNTIL and COUNT was accepted';
  EXCEPTION
    WHEN check_violation THEN
      IF SQLERRM NOT LIKE '%event_recurrence_rule_until_count_check%' THEN
        RAISE EXCEPTION 'Test failed (event_recurrence_rule_until_count): unexpected error %', SQLERRM;
      END IF;
  END;

  PERFORM vibetype_test.invoker_set_previous();
END $$;
ROLLBACK TO SAVEPOINT event_recurrence_rule_until_count;

-- Recurrence dates and recurrence exception dates hold 1 to 1,000 entries without NULL elements.
SAVEPOINT event_recurrence_dates;
DO $$
DECLARE
  _column TEXT;
  _dates TIMESTAMP WITH TIME ZONE[];
  _event_id UUID;
  _organizer_id UUID;
BEGIN
  _organizer_id := vibetype_test.account_registration_verified('organizer', 'organizer@example.com');
  _event_id := vibetype_test.event_create(_organizer_id, 'Event', 'event', '2099-01-01 20:00', 'public');

  PERFORM vibetype_test.invoker_set(_organizer_id);

  UPDATE vibetype.event
  SET
    recurrence_dates = ARRAY['2099-01-03 20:00', '2099-01-05 20:00']::TIMESTAMP WITH TIME ZONE[],
    recurrence_exception_dates = ARRAY['2099-01-08 20:00']::TIMESTAMP WITH TIME ZONE[],
    recurrence_rule = 'FREQ=WEEKLY;COUNT=4'
  WHERE id = _event_id;

  IF NOT EXISTS (
    SELECT 1 FROM vibetype.event
    WHERE id = _event_id
      AND cardinality(recurrence_dates) = 2
      AND recurrence_exception_dates = ARRAY['2099-01-08 20:00']::TIMESTAMP WITH TIME ZONE[]
  ) THEN
    RAISE EXCEPTION 'Test failed (event_recurrence_dates): the dates were not stored';
  END IF;

  -- Recurrence dates alone, without a rule, also make up a series.
  UPDATE vibetype.event SET recurrence_rule = NULL WHERE id = _event_id;

  SELECT array_agg('2099-01-01 20:00'::TIMESTAMP WITH TIME ZONE + i * INTERVAL '1 day') INTO _dates FROM generate_series(1, 1000) AS i;
  UPDATE vibetype.event SET recurrence_dates = _dates, recurrence_exception_dates = _dates WHERE id = _event_id;

  FOREACH _column IN ARRAY ARRAY['recurrence_dates', 'recurrence_exception_dates'] LOOP
    BEGIN
      EXECUTE format('UPDATE vibetype.event SET %I = %L WHERE id = %L', _column, '{}', _event_id);
      RAISE EXCEPTION 'Test failed (event_recurrence_dates): an empty % was accepted', _column;
    EXCEPTION
      WHEN check_violation THEN
        NULL;
    END;

    BEGIN
      EXECUTE format('UPDATE vibetype.event SET %I = %L WHERE id = %L', _column, '{"2099-01-03 20:00+00",NULL}', _event_id);
      RAISE EXCEPTION 'Test failed (event_recurrence_dates): a NULL element in % was accepted', _column;
    EXCEPTION
      WHEN check_violation THEN
        NULL;
    END;

    BEGIN
      EXECUTE format('UPDATE vibetype.event SET %I = $1 WHERE id = $2', _column) USING _dates || '2099-12-31 20:00'::TIMESTAMP WITH TIME ZONE, _event_id;
      RAISE EXCEPTION 'Test failed (event_recurrence_dates): 1,001 entries in % were accepted', _column;
    EXCEPTION
      WHEN check_violation THEN
        NULL;
    END;
  END LOOP;

  PERFORM vibetype_test.invoker_set_previous();
END $$;
ROLLBACK TO SAVEPOINT event_recurrence_dates;

-- Only the organizer can change the recurrence of an event.
SAVEPOINT event_recurrence_organizer;
DO $$
DECLARE
  _count INTEGER;
  _event_id UUID;
  _organizer_id UUID;
  _other_id UUID;
BEGIN
  _organizer_id := vibetype_test.account_registration_verified('organizer', 'organizer@example.com');
  _other_id := vibetype_test.account_registration_verified('other', 'other@example.com');
  _event_id := vibetype_test.event_create(_organizer_id, 'Event', 'event', '2099-01-01 20:00', 'public');

  PERFORM vibetype_test.invoker_set(_other_id);
  UPDATE vibetype.event SET recurrence_rule = 'FREQ=DAILY' WHERE id = _event_id;
  GET DIAGNOSTICS _count = ROW_COUNT;
  IF _count <> 0 THEN
    RAISE EXCEPTION 'Test failed (event_recurrence_organizer): another account changed the recurrence rule';
  END IF;
  PERFORM vibetype_test.invoker_set_previous();

  PERFORM vibetype_test.invoker_set_anonymous();
  BEGIN
    UPDATE vibetype.event SET recurrence_rule = 'FREQ=DAILY' WHERE id = _event_id;
    RAISE EXCEPTION 'Test failed (event_recurrence_organizer): an anonymous visitor changed the recurrence rule';
  EXCEPTION
    WHEN insufficient_privilege THEN
      NULL;
  END;
  PERFORM vibetype_test.invoker_set_previous();
END $$;
ROLLBACK TO SAVEPOINT event_recurrence_organizer;

ROLLBACK;
