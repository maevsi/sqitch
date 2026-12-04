CREATE OR REPLACE FUNCTION vibetype_test.guest_create (
  _created_by UUID,
  _event_id UUID,
  _contact_id UUID
) RETURNS UUID AS $$
DECLARE
  _id UUID;
BEGIN
  PERFORM vibetype_test.invoker_set(_created_by);

  INSERT INTO vibetype.guest(contact_id, event_id)
  VALUES (_contact_id, _event_id)
  RETURNING id INTO _id;

  PERFORM vibetype_test.invoker_set_previous();

  RETURN _id;
END $$ LANGUAGE plpgsql;

GRANT EXECUTE ON FUNCTION vibetype_test.guest_create(UUID, UUID, UUID) TO vibetype_account;


CREATE OR REPLACE FUNCTION vibetype_test.guest_test (
  _test_case TEXT,
  _account_id UUID,
  _expected_result UUID[]
) RETURNS VOID AS $$
BEGIN
  IF _account_id IS NULL THEN
    PERFORM vibetype_test.invoker_set_anonymous();
  ELSE
    PERFORM vibetype_test.invoker_set(_account_id);
  END IF;

  IF EXISTS (SELECT id FROM vibetype.guest EXCEPT SELECT * FROM unnest(_expected_result)) THEN
    RAISE EXCEPTION '%: some guest should not appear in the query result', _test_case;
  END IF;

  IF EXISTS (SELECT * FROM unnest(_expected_result) EXCEPT SELECT id FROM vibetype.guest) THEN
    RAISE EXCEPTION '%: some guest is missing in the query result', _test_case;
  END IF;

  PERFORM vibetype_test.invoker_set_previous();
END $$ LANGUAGE plpgsql;

GRANT EXECUTE ON FUNCTION vibetype_test.guest_test(TEXT, UUID, UUID[]) TO vibetype_account;


CREATE OR REPLACE FUNCTION vibetype_test.guest_join_rejected_test (
  _test_case TEXT,
  _account_id UUID,
  _event_id UUID,
  _contact_id UUID,
  _sqlstate TEXT
) RETURNS VOID AS $$
BEGIN
  PERFORM vibetype_test.invoker_set(_account_id);

  BEGIN
    INSERT INTO vibetype.guest(contact_id, event_id) VALUES (_contact_id, _event_id);
    RAISE EXCEPTION '%: the guest should have been rejected', _test_case;
  EXCEPTION WHEN OTHERS THEN
    IF SQLSTATE <> _sqlstate THEN
      RAISE EXCEPTION '%: expected error %, got % (%)', _test_case, _sqlstate, SQLSTATE, SQLERRM;
    END IF;
  END;

  PERFORM vibetype_test.invoker_set_previous();
END $$ LANGUAGE plpgsql;

GRANT EXECUTE ON FUNCTION vibetype_test.guest_join_rejected_test(TEXT, UUID, UUID, UUID, TEXT) TO vibetype_account;


-- Runs a statement as the given invoker (NULL for anonymous) and expects it to fail with the given SQLSTATE.
CREATE OR REPLACE FUNCTION vibetype_test.guest_companion_rejected_test (
  _test_case TEXT,
  _account_id UUID,
  _statement TEXT,
  _sqlstate TEXT
) RETURNS VOID AS $$
BEGIN
  IF _account_id IS NULL THEN
    PERFORM vibetype_test.invoker_set_anonymous();
  ELSE
    PERFORM vibetype_test.invoker_set(_account_id);
  END IF;

  BEGIN
    EXECUTE _statement;
    RAISE EXCEPTION '%: the statement should have been rejected', _test_case;
  EXCEPTION WHEN OTHERS THEN
    IF SQLSTATE <> _sqlstate THEN
      RAISE EXCEPTION '%: expected error %, got % (%)', _test_case, _sqlstate, SQLSTATE, SQLERRM;
    END IF;
  END;

  PERFORM vibetype_test.invoker_set_previous();
END $$ LANGUAGE plpgsql;

GRANT EXECUTE ON FUNCTION vibetype_test.guest_companion_rejected_test(TEXT, UUID, TEXT, TEXT) TO vibetype_account, vibetype_anonymous;


-- Reads a companion column of a guest as the given account, as guests are only visible to their invoker.
CREATE OR REPLACE FUNCTION vibetype_test.guest_companion_get (
  _column TEXT,
  _account_id UUID,
  _guest_id UUID
) RETURNS INTEGER AS $$
DECLARE
  _result INTEGER;
BEGIN
  PERFORM vibetype_test.invoker_set(_account_id);
  EXECUTE format('SELECT %I FROM vibetype.guest WHERE id = $1', _column) INTO _result USING _guest_id;
  PERFORM vibetype_test.invoker_set_previous();

  RETURN _result;
END $$ LANGUAGE plpgsql;

GRANT EXECUTE ON FUNCTION vibetype_test.guest_companion_get(TEXT, UUID, UUID) TO vibetype_account, vibetype_anonymous;


-- Calls the invite function, which accounts may no longer execute, with the invoker's claims kept.
CREATE OR REPLACE FUNCTION vibetype_test.invite (
  _guest_id UUID,
  _language TEXT
) RETURNS VOID AS $$
BEGIN
  PERFORM vibetype.invite(_guest_id, _language);
END $$ LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog, public, pg_temp;

GRANT EXECUTE ON FUNCTION vibetype_test.invite(UUID, TEXT) TO vibetype_account;
