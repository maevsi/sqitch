\echo test_event_occurrence...

BEGIN;

-- The creator adds, changes and removes occurrences; another account can do none of these.
SAVEPOINT event_occurrence_write;
DO $$
DECLARE
  _count INTEGER;
  _event_id UUID;
  _occurrence_id UUID;
  _organizer_id UUID;
  _other_id UUID;
BEGIN
  _organizer_id := vibetype_test.account_registration_verified('organizer', 'organizer@example.com');
  _other_id := vibetype_test.account_registration_verified('other', 'other@example.com');
  _event_id := vibetype_test.event_create(_organizer_id, 'Event', 'event', '2099-01-01 20:00', 'public');

  PERFORM vibetype_test.invoker_set(_organizer_id);
  INSERT INTO vibetype.event_occurrence (event_id, start, "end")
  VALUES (_event_id, '2099-01-08 20:00', '2099-01-08 22:00')
  RETURNING id INTO _occurrence_id;
  UPDATE vibetype.event_occurrence SET start = '2099-01-09 20:00', "end" = '2099-01-09 22:00' WHERE id = _occurrence_id;
  PERFORM vibetype_test.invoker_set_previous();

  PERFORM vibetype_test.invoker_set(_other_id);

  BEGIN
    INSERT INTO vibetype.event_occurrence (event_id, start) VALUES (_event_id, '2099-02-01 20:00');
    RAISE EXCEPTION 'Test failed (event_occurrence_write): another account added an occurrence';
  EXCEPTION
    WHEN insufficient_privilege THEN
      NULL;
  END;

  UPDATE vibetype.event_occurrence SET start = '2099-03-01 20:00', "end" = '2099-03-01 22:00' WHERE id = _occurrence_id;
  GET DIAGNOSTICS _count = ROW_COUNT;
  IF _count <> 0 THEN
    RAISE EXCEPTION 'Test failed (event_occurrence_write): another account changed an occurrence';
  END IF;

  DELETE FROM vibetype.event_occurrence WHERE id = _occurrence_id;
  GET DIAGNOSTICS _count = ROW_COUNT;
  IF _count <> 0 THEN
    RAISE EXCEPTION 'Test failed (event_occurrence_write): another account deleted an occurrence';
  END IF;
  PERFORM vibetype_test.invoker_set_previous();

  PERFORM vibetype_test.invoker_set(_organizer_id);
  IF NOT EXISTS (SELECT 1 FROM vibetype.event_occurrence WHERE id = _occurrence_id AND start = '2099-01-09 20:00') THEN
    RAISE EXCEPTION 'Test failed (event_occurrence_write): the creator change was lost';
  END IF;
  PERFORM vibetype_test.invoker_set_previous();
END $$;
ROLLBACK TO SAVEPOINT event_occurrence_write;

-- Occurrences of a public event are readable by anonymous visitors, those of a private event are not.
SAVEPOINT event_occurrence_read;
DO $$
DECLARE
  _count INTEGER;
  _event_private_id UUID;
  _event_public_id UUID;
  _organizer_id UUID;
BEGIN
  _organizer_id := vibetype_test.account_registration_verified('organizer', 'organizer@example.com');
  _event_public_id := vibetype_test.event_create(_organizer_id, 'Public', 'public', '2099-01-01 20:00', 'public');
  _event_private_id := vibetype_test.event_create(_organizer_id, 'Private', 'private', '2099-01-01 20:00', 'private');

  PERFORM vibetype_test.invoker_set(_organizer_id);
  INSERT INTO vibetype.event_occurrence (event_id, start) VALUES (_event_public_id, '2099-01-08 20:00');
  INSERT INTO vibetype.event_occurrence (event_id, start) VALUES (_event_private_id, '2099-01-08 20:00');
  PERFORM vibetype_test.invoker_set_previous();

  PERFORM vibetype_test.invoker_set_anonymous();
  SELECT count(*) INTO _count FROM vibetype.event_occurrence WHERE event_id = _event_public_id;
  IF _count <> 1 THEN
    RAISE EXCEPTION 'Test failed (event_occurrence_read): anonymous visitor cannot read the occurrence of a public event';
  END IF;

  SELECT count(*) INTO _count FROM vibetype.event_occurrence WHERE event_id = _event_private_id;
  IF _count <> 0 THEN
    RAISE EXCEPTION 'Test failed (event_occurrence_read): anonymous visitor reads the occurrence of a private event';
  END IF;

  BEGIN
    INSERT INTO vibetype.event_occurrence (event_id, start) VALUES (_event_public_id, '2099-02-01 20:00');
    RAISE EXCEPTION 'Test failed (event_occurrence_read): anonymous visitor added an occurrence';
  EXCEPTION
    WHEN insufficient_privilege THEN
      NULL;
  END;
  PERFORM vibetype_test.invoker_set_previous();
END $$;
ROLLBACK TO SAVEPOINT event_occurrence_read;

-- An account that cannot see a private event cannot see its occurrences either.
SAVEPOINT event_occurrence_read_account;
DO $$
DECLARE
  _count INTEGER;
  _event_id UUID;
  _organizer_id UUID;
  _other_id UUID;
BEGIN
  _organizer_id := vibetype_test.account_registration_verified('organizer', 'organizer@example.com');
  _other_id := vibetype_test.account_registration_verified('other', 'other@example.com');
  _event_id := vibetype_test.event_create(_organizer_id, 'Private', 'private', '2099-01-01 20:00', 'private');

  PERFORM vibetype_test.invoker_set(_organizer_id);
  INSERT INTO vibetype.event_occurrence (event_id, start) VALUES (_event_id, '2099-01-08 20:00');
  PERFORM vibetype_test.invoker_set_previous();

  PERFORM vibetype_test.invoker_set(_other_id);
  SELECT count(*) INTO _count FROM vibetype.event_occurrence WHERE event_id = _event_id;
  IF _count <> 0 THEN
    RAISE EXCEPTION 'Test failed (event_occurrence_read_account): another account reads the occurrence of a private event';
  END IF;
  PERFORM vibetype_test.invoker_set_previous();
END $$;
ROLLBACK TO SAVEPOINT event_occurrence_read_account;

-- An event lists each start once and each occurrence ends after it starts; an end is optional.
SAVEPOINT event_occurrence_constraints;
DO $$
DECLARE
  _event_id UUID;
  _organizer_id UUID;
BEGIN
  _organizer_id := vibetype_test.account_registration_verified('organizer', 'organizer@example.com');
  _event_id := vibetype_test.event_create(_organizer_id, 'Event', 'event', '2099-01-01 20:00', 'public');

  PERFORM vibetype_test.invoker_set(_organizer_id);
  INSERT INTO vibetype.event_occurrence (event_id, start) VALUES (_event_id, '2099-01-08 20:00');

  BEGIN
    INSERT INTO vibetype.event_occurrence (event_id, start) VALUES (_event_id, '2099-01-08 20:00');
    RAISE EXCEPTION 'Test failed (event_occurrence_constraints): the same start was added twice';
  EXCEPTION
    WHEN unique_violation THEN
      NULL;
  END;

  BEGIN
    INSERT INTO vibetype.event_occurrence (event_id, start, "end") VALUES (_event_id, '2099-01-15 20:00', '2099-01-15 19:00');
    RAISE EXCEPTION 'Test failed (event_occurrence_constraints): an end before the start was accepted';
  EXCEPTION
    WHEN check_violation THEN
      NULL;
  END;

  BEGIN
    INSERT INTO vibetype.event_occurrence (event_id, start, "end") VALUES (_event_id, '2099-01-15 20:00', '2099-01-15 20:00');
    RAISE EXCEPTION 'Test failed (event_occurrence_constraints): an end equal to the start was accepted';
  EXCEPTION
    WHEN check_violation THEN
      NULL;
  END;
  PERFORM vibetype_test.invoker_set_previous();
END $$;
ROLLBACK TO SAVEPOINT event_occurrence_constraints;

ROLLBACK;
