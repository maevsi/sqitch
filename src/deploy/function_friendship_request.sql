BEGIN;

CREATE FUNCTION vibetype.friendship_request(account_id UUID) RETURNS vibetype.friendship_status
    LANGUAGE plpgsql STRICT SECURITY DEFINER
    SET search_path = pg_catalog, public, pg_temp
    AS $$
DECLARE
  _a_account_id UUID;
  _b_account_id UUID;
  _existing vibetype.friendship;
  _invoker_account_id UUID := vibetype.invoker_account_id();
BEGIN
  IF (_invoker_account_id IS NULL) THEN
    RAISE 'Unauthenticated!' USING ERRCODE = 'insufficient_privilege';
  END IF;

  IF (friendship_request.account_id = _invoker_account_id) THEN
    RAISE 'You cannot request a friendship with yourself!' USING ERRCODE = 'VTFSR';
  END IF;

  IF (friendship_request.account_id = ANY(vibetype_private.account_block_ids())) THEN
    RETURN NULL;
  END IF;

  IF (_invoker_account_id < friendship_request.account_id) THEN
    _a_account_id := _invoker_account_id;
    _b_account_id := friendship_request.account_id;
  ELSE
    _a_account_id := friendship_request.account_id;
    _b_account_id := _invoker_account_id;
  END IF;

  SELECT * INTO _existing FROM vibetype.friendship WHERE a_account_id = _a_account_id AND b_account_id = _b_account_id;

  IF (FOUND) THEN
    IF (_existing.status = 'requested' AND _existing.created_by <> _invoker_account_id) THEN
      UPDATE vibetype.friendship SET status = 'accepted' WHERE id = _existing.id;
      RETURN 'accepted'::vibetype.friendship_status;
    END IF;

    RETURN _existing.status;
  END IF;

  INSERT INTO vibetype.friendship (a_account_id, b_account_id, created_by)
  VALUES (_a_account_id, _b_account_id, _invoker_account_id);

  RETURN 'requested'::vibetype.friendship_status;
END;
$$;

COMMENT ON FUNCTION vibetype.friendship_request(UUID) IS 'Requests a friendship with the given account, or accepts the account''s own request to the invoker, and returns the resulting status. Returns `NULL` without creating anything when either side blocked the other.\n\nError codes:\n- **VTFSR** when the account is the invoker.';

GRANT EXECUTE ON FUNCTION vibetype.friendship_request(UUID) TO vibetype_account;

COMMIT;
