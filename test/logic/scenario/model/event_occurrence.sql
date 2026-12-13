\echo test_event_occurrence...

BEGIN;

-- The creator adds, moves, cancels and removes instances; another account can do none of these.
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
  UPDATE vibetype.event SET "end" = '2099-01-01 22:00', recurrence_rule = 'FREQ=WEEKLY;COUNT=3' WHERE id = _event_id;
  INSERT INTO vibetype.event_occurrence (event_id, recurrence_id, start, "end")
  VALUES
    (_event_id, '2099-01-01 20:00', '2099-01-01 20:00', '2099-01-01 22:00'),
    (_event_id, '2099-01-15 20:00', '2099-01-15 20:00', '2099-01-15 22:00');
  INSERT INTO vibetype.event_occurrence (event_id, recurrence_id, start, "end")
  VALUES (_event_id, '2099-01-08 20:00', '2099-01-08 20:00', '2099-01-08 22:00')
  RETURNING id INTO _occurrence_id;

  -- Moving an instance keeps its recurrence id.
  UPDATE vibetype.event_occurrence SET start = '2099-01-09 19:00', "end" = '2099-01-09 21:00' WHERE id = _occurrence_id;
  IF NOT EXISTS (
    SELECT 1 FROM vibetype.event_occurrence
    WHERE id = _occurrence_id AND recurrence_id = '2099-01-08 20:00' AND start = '2099-01-09 19:00' AND NOT is_cancelled
  ) THEN
    RAISE EXCEPTION 'Test failed (event_occurrence_write): the moved instance is wrong';
  END IF;

  -- Cancelling an instance keeps the rest of the event.
  UPDATE vibetype.event_occurrence SET is_cancelled = TRUE WHERE id = _occurrence_id;
  SELECT count(*) INTO _count FROM vibetype.event_occurrence WHERE event_id = _event_id AND NOT is_cancelled;
  IF _count <> 2 THEN
    RAISE EXCEPTION 'Test failed (event_occurrence_write): cancelling an instance affected the others';
  END IF;

  BEGIN
    UPDATE vibetype.event_occurrence SET recurrence_id = '2099-01-09 19:00' WHERE id = _occurrence_id;
    RAISE EXCEPTION 'Test failed (event_occurrence_write): the recurrence id was changed';
  EXCEPTION
    WHEN insufficient_privilege THEN
      NULL;
  END;
  PERFORM vibetype_test.invoker_set_previous();

  PERFORM vibetype_test.invoker_set(_other_id);

  IF NOT EXISTS (SELECT 1 FROM vibetype.event_occurrence WHERE id = _occurrence_id AND is_cancelled) THEN
    RAISE EXCEPTION 'Test failed (event_occurrence_write): another account cannot read the cancelled instance of a public event';
  END IF;

  BEGIN
    INSERT INTO vibetype.event_occurrence (event_id, recurrence_id, start) VALUES (_event_id, '2099-02-01 20:00', '2099-02-01 20:00');
    RAISE EXCEPTION 'Test failed (event_occurrence_write): another account added an occurrence';
  EXCEPTION
    WHEN insufficient_privilege THEN
      NULL;
  END;

  UPDATE vibetype.event_occurrence SET is_cancelled = FALSE, start = '2099-03-01 20:00', "end" = NULL WHERE id = _occurrence_id;
  GET DIAGNOSTICS _count = ROW_COUNT;
  IF _count <> 0 THEN
    RAISE EXCEPTION 'Test failed (event_occurrence_write): another account changed an occurrence';
  END IF;

  DELETE FROM vibetype.event_occurrence WHERE event_id = _event_id;
  GET DIAGNOSTICS _count = ROW_COUNT;
  IF _count <> 0 THEN
    RAISE EXCEPTION 'Test failed (event_occurrence_write): another account deleted an occurrence';
  END IF;
  PERFORM vibetype_test.invoker_set_previous();

  PERFORM vibetype_test.invoker_set(_organizer_id);
  IF NOT EXISTS (SELECT 1 FROM vibetype.event_occurrence WHERE id = _occurrence_id AND start = '2099-01-09 19:00' AND is_cancelled) THEN
    RAISE EXCEPTION 'Test failed (event_occurrence_write): the creator change was lost';
  END IF;

  DELETE FROM vibetype.event_occurrence WHERE id = _occurrence_id;
  GET DIAGNOSTICS _count = ROW_COUNT;
  IF _count <> 1 THEN
    RAISE EXCEPTION 'Test failed (event_occurrence_write): the creator could not delete an occurrence';
  END IF;

  -- Deleting the event deletes its occurrences.
  DELETE FROM vibetype.event WHERE id = _event_id;
  PERFORM vibetype_test.invoker_set_previous();

  IF EXISTS (SELECT 1 FROM vibetype.event_occurrence WHERE event_id = _event_id) THEN
    RAISE EXCEPTION 'Test failed (event_occurrence_write): the occurrences outlived their event';
  END IF;
END $$;
ROLLBACK TO SAVEPOINT event_occurrence_write;

-- Anonymous visitors read the occurrences of public events only, not those of private or unpublished events, and cannot write any.
SAVEPOINT event_occurrence_read_anonymous;
DO $$
DECLARE
  _count INTEGER;
  _event_draft_id UUID;
  _event_private_id UUID;
  _event_public_id UUID;
  _organizer_id UUID;
BEGIN
  _organizer_id := vibetype_test.account_registration_verified('organizer', 'organizer@example.com');
  _event_public_id := vibetype_test.event_create(_organizer_id, 'Public', 'public', '2099-01-01 20:00', 'public');
  _event_private_id := vibetype_test.event_create(_organizer_id, 'Private', 'private', '2099-01-01 20:00', 'private');
  _event_draft_id := vibetype_test.event_create(_organizer_id, 'Draft', 'draft', '2099-01-01 20:00', 'public');

  PERFORM vibetype_test.invoker_set(_organizer_id);
  UPDATE vibetype.event SET published_at = NULL WHERE id = _event_draft_id;
  INSERT INTO vibetype.event_occurrence (event_id, recurrence_id, start)
  VALUES
    (_event_public_id, '2099-01-01 20:00', '2099-01-01 20:00'),
    (_event_private_id, '2099-01-01 20:00', '2099-01-01 20:00'),
    (_event_draft_id, '2099-01-01 20:00', '2099-01-01 20:00');
  PERFORM vibetype_test.invoker_set_previous();

  PERFORM vibetype_test.invoker_set_anonymous();
  SELECT count(*) INTO _count FROM vibetype.event_occurrence WHERE event_id = _event_public_id;
  IF _count <> 1 THEN
    RAISE EXCEPTION 'Test failed (event_occurrence_read_anonymous): anonymous visitor cannot read the occurrence of a public event';
  END IF;

  SELECT count(*) INTO _count FROM vibetype.event_occurrence WHERE event_id IN (_event_private_id, _event_draft_id);
  IF _count <> 0 THEN
    RAISE EXCEPTION 'Test failed (event_occurrence_read_anonymous): anonymous visitor reads the occurrence of a private or unpublished event';
  END IF;

  BEGIN
    INSERT INTO vibetype.event_occurrence (event_id, recurrence_id, start) VALUES (_event_public_id, '2099-02-01 20:00', '2099-02-01 20:00');
    RAISE EXCEPTION 'Test failed (event_occurrence_read_anonymous): anonymous visitor added an occurrence';
  EXCEPTION
    WHEN insufficient_privilege THEN
      NULL;
  END;

  BEGIN
    UPDATE vibetype.event_occurrence SET is_cancelled = TRUE WHERE event_id = _event_public_id;
    RAISE EXCEPTION 'Test failed (event_occurrence_read_anonymous): anonymous visitor changed an occurrence';
  EXCEPTION
    WHEN insufficient_privilege THEN
      NULL;
  END;

  BEGIN
    DELETE FROM vibetype.event_occurrence WHERE event_id = _event_public_id;
    RAISE EXCEPTION 'Test failed (event_occurrence_read_anonymous): anonymous visitor deleted an occurrence';
  EXCEPTION
    WHEN insufficient_privilege THEN
      NULL;
  END;
  PERFORM vibetype_test.invoker_set_previous();
END $$;
ROLLBACK TO SAVEPOINT event_occurrence_read_anonymous;

-- An account reads the occurrences of the private events it is invited to, but not those of other private events.
SAVEPOINT event_occurrence_read_account;
DO $$
DECLARE
  _count INTEGER;
  _event_id UUID;
  _event_invited_id UUID;
  _organizer_id UUID;
  _other_id UUID;
BEGIN
  _organizer_id := vibetype_test.account_registration_verified('organizer', 'organizer@example.com');
  _other_id := vibetype_test.account_registration_verified('other', 'other@example.com');
  _event_id := vibetype_test.event_create(_organizer_id, 'Private', 'private', '2099-01-01 20:00', 'private');
  _event_invited_id := vibetype_test.event_create(_organizer_id, 'Invited', 'invited', '2099-01-01 20:00', 'private');
  PERFORM vibetype_test.guest_create(_organizer_id, _event_invited_id, vibetype_test.contact_create(_organizer_id, 'other@example.com'));

  PERFORM vibetype_test.invoker_set(_organizer_id);
  INSERT INTO vibetype.event_occurrence (event_id, recurrence_id, start)
  VALUES
    (_event_id, '2099-01-01 20:00', '2099-01-01 20:00'),
    (_event_invited_id, '2099-01-01 20:00', '2099-01-01 20:00');
  PERFORM vibetype_test.invoker_set_previous();

  PERFORM vibetype_test.invoker_set(_other_id);
  SELECT count(*) INTO _count FROM vibetype.event_occurrence WHERE event_id = _event_id;
  IF _count <> 0 THEN
    RAISE EXCEPTION 'Test failed (event_occurrence_read_account): another account reads the occurrence of a private event';
  END IF;

  SELECT count(*) INTO _count FROM vibetype.event_occurrence WHERE event_id = _event_invited_id;
  IF _count <> 1 THEN
    RAISE EXCEPTION 'Test failed (event_occurrence_read_account): a guest cannot read the occurrence of the private event it is invited to';
  END IF;

  UPDATE vibetype.event_occurrence SET is_cancelled = TRUE WHERE event_id = _event_invited_id;
  GET DIAGNOSTICS _count = ROW_COUNT;
  IF _count <> 0 THEN
    RAISE EXCEPTION 'Test failed (event_occurrence_read_account): a guest changed an occurrence';
  END IF;
  PERFORM vibetype_test.invoker_set_previous();
END $$;
ROLLBACK TO SAVEPOINT event_occurrence_read_account;

-- An event has each recurrence id once, an occurrence ends after it starts, an end is optional and an occurrence is not cancelled by default.
SAVEPOINT event_occurrence_constraints;
DO $$
DECLARE
  _event_id UUID;
  _event_other_id UUID;
  _organizer_id UUID;
BEGIN
  _organizer_id := vibetype_test.account_registration_verified('organizer', 'organizer@example.com');
  _event_id := vibetype_test.event_create(_organizer_id, 'Event', 'event', '2099-01-01 20:00', 'public');
  _event_other_id := vibetype_test.event_create(_organizer_id, 'Other', 'other', '2099-01-01 20:00', 'public');

  PERFORM vibetype_test.invoker_set(_organizer_id);
  INSERT INTO vibetype.event_occurrence (event_id, recurrence_id, start) VALUES (_event_id, '2099-01-08 20:00', '2099-01-08 20:00');

  IF NOT EXISTS (SELECT 1 FROM vibetype.event_occurrence WHERE event_id = _event_id AND "end" IS NULL AND is_cancelled = FALSE) THEN
    RAISE EXCEPTION 'Test failed (event_occurrence_constraints): an occurrence without an end is missing or cancelled by default';
  END IF;

  BEGIN
    INSERT INTO vibetype.event_occurrence (event_id, recurrence_id, start) VALUES (_event_id, '2099-01-08 20:00', '2099-01-09 20:00');
    RAISE EXCEPTION 'Test failed (event_occurrence_constraints): the same recurrence id was added twice';
  EXCEPTION
    WHEN unique_violation THEN
      NULL;
  END;

  -- The same recurrence id in another event, and another instance moved onto the same start, are fine.
  INSERT INTO vibetype.event_occurrence (event_id, recurrence_id, start) VALUES (_event_other_id, '2099-01-08 20:00', '2099-01-08 20:00');
  INSERT INTO vibetype.event_occurrence (event_id, recurrence_id, start) VALUES (_event_id, '2099-01-15 20:00', '2099-01-08 20:00');

  BEGIN
    INSERT INTO vibetype.event_occurrence (event_id, recurrence_id, start, "end") VALUES (_event_id, '2099-01-22 20:00', '2099-01-22 20:00', '2099-01-22 19:00');
    RAISE EXCEPTION 'Test failed (event_occurrence_constraints): an end before the start was accepted';
  EXCEPTION
    WHEN check_violation THEN
      NULL;
  END;

  BEGIN
    INSERT INTO vibetype.event_occurrence (event_id, recurrence_id, start, "end") VALUES (_event_id, '2099-01-22 20:00', '2099-01-22 20:00', '2099-01-22 20:00');
    RAISE EXCEPTION 'Test failed (event_occurrence_constraints): an end equal to the start was accepted';
  EXCEPTION
    WHEN check_violation THEN
      NULL;
  END;

  BEGIN
    INSERT INTO vibetype.event_occurrence (event_id, start) VALUES (_event_id, '2099-01-22 20:00');
    RAISE EXCEPTION 'Test failed (event_occurrence_constraints): an occurrence without a recurrence id was accepted';
  EXCEPTION
    WHEN not_null_violation THEN
      NULL;
  END;
  PERFORM vibetype_test.invoker_set_previous();
END $$;
ROLLBACK TO SAVEPOINT event_occurrence_constraints;

ROLLBACK;
