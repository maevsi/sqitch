BEGIN;

CREATE FUNCTION vibetype.friendship_request_by_attendance(attendance_id UUID) RETURNS vibetype.friendship_status
    LANGUAGE plpgsql STRICT SECURITY DEFINER
    SET search_path = pg_catalog, public, pg_temp
    AS $$
DECLARE
  _contact_account_id UUID;
  _contact_created_by UUID;
  _contact_id UUID;
  _event_created_by UUID;
  _invoker_account_id UUID := vibetype.invoker_account_id();
BEGIN
  IF (_invoker_account_id IS NULL) THEN
    RAISE 'Unauthenticated!' USING ERRCODE = 'insufficient_privilege';
  END IF;

  IF (
    NOT EXISTS (
      SELECT 1
      FROM json_array_elements_text(COALESCE(NULLIF(current_setting('jwt.claims.attendances', true), ''), '[]')::json) AS claimed
      WHERE claimed = friendship_request_by_attendance.attendance_id::TEXT
    )
  ) THEN
    RAISE 'Attendance not accessible!' USING ERRCODE = 'no_data_found';
  END IF;

  SELECT contact.account_id, contact.created_by, contact.id, event.created_by
  INTO _contact_account_id, _contact_created_by, _contact_id, _event_created_by
  FROM vibetype.attendance
  JOIN vibetype.guest ON guest.id = attendance.guest_id
  JOIN vibetype.event ON event.id = guest.event_id
  JOIN vibetype.contact ON contact.id = guest.contact_id
  WHERE attendance.id = friendship_request_by_attendance.attendance_id;

  IF (NOT FOUND) THEN
    RAISE 'Attendance not accessible!' USING ERRCODE = 'no_data_found';
  END IF;

  IF (
    _event_created_by = ANY(vibetype_private.account_block_ids())
    OR _contact_created_by = ANY(vibetype_private.account_block_ids())
  ) THEN
    RETURN NULL;
  END IF;

  IF (_contact_account_id IS NOT NULL) THEN
    RETURN vibetype.friendship_request(_contact_account_id);
  END IF;

  INSERT INTO vibetype_private.friendship_pending (account_id, contact_id)
  VALUES (_invoker_account_id, _contact_id)
  ON CONFLICT DO NOTHING;

  RETURN NULL;
END;
$$;

COMMENT ON FUNCTION vibetype.friendship_request_by_attendance(UUID) IS 'Requests a friendship with the guest behind an attendance of the session''s attendance claims, without revealing the guest''s contact. Stores a pending request when the guest has no account yet, which becomes a friendship request once the contact is linked to an account. Returns `NULL` for a pending request or when either side blocked the other.\n\nError codes:\n- **P0002** when the attendance is not in the attendance claims.\n- **VTFSR** when the guest is the invoker.';

CREATE FUNCTION vibetype.friendship_status_by_attendance(attendance_id UUID) RETURNS vibetype.friendship_status
    LANGUAGE plpgsql STABLE STRICT SECURITY DEFINER
    SET search_path = pg_catalog, public, pg_temp
    AS $$
DECLARE
  _contact_account_id UUID;
  _contact_created_by UUID;
  _contact_id UUID;
  _event_created_by UUID;
  _invoker_account_id UUID := vibetype.invoker_account_id();
BEGIN
  IF (_invoker_account_id IS NULL) THEN
    RAISE 'Unauthenticated!' USING ERRCODE = 'insufficient_privilege';
  END IF;

  IF (
    NOT EXISTS (
      SELECT 1
      FROM json_array_elements_text(COALESCE(NULLIF(current_setting('jwt.claims.attendances', true), ''), '[]')::json) AS claimed
      WHERE claimed = friendship_status_by_attendance.attendance_id::TEXT
    )
  ) THEN
    RAISE 'Attendance not accessible!' USING ERRCODE = 'no_data_found';
  END IF;

  SELECT contact.account_id, contact.created_by, contact.id, event.created_by
  INTO _contact_account_id, _contact_created_by, _contact_id, _event_created_by
  FROM vibetype.attendance
  JOIN vibetype.guest ON guest.id = attendance.guest_id
  JOIN vibetype.event ON event.id = guest.event_id
  JOIN vibetype.contact ON contact.id = guest.contact_id
  WHERE attendance.id = friendship_status_by_attendance.attendance_id;

  IF (NOT FOUND) THEN
    RAISE 'Attendance not accessible!' USING ERRCODE = 'no_data_found';
  END IF;

  IF (
    _event_created_by = ANY(vibetype_private.account_block_ids())
    OR _contact_created_by = ANY(vibetype_private.account_block_ids())
    OR _contact_account_id = ANY(vibetype_private.account_block_ids())
  ) THEN
    RETURN NULL;
  END IF;

  IF (_contact_account_id IS NOT NULL) THEN
    RETURN (
      SELECT status
      FROM vibetype.friendship
      WHERE a_account_id = LEAST(_invoker_account_id, _contact_account_id)
        AND b_account_id = GREATEST(_invoker_account_id, _contact_account_id)
    );
  END IF;

  IF (EXISTS (SELECT 1 FROM vibetype_private.friendship_pending WHERE account_id = _invoker_account_id AND contact_id = _contact_id)) THEN
    RETURN 'requested'::vibetype.friendship_status;
  END IF;

  RETURN NULL;
END;
$$;

COMMENT ON FUNCTION vibetype.friendship_status_by_attendance(UUID) IS 'Returns the invoker''s friendship status with the guest behind an attendance of the session''s attendance claims, `requested` for a pending request and `NULL` otherwise.\n\nError codes:\n- **P0002** when the attendance is not in the attendance claims.';

GRANT EXECUTE ON FUNCTION vibetype.friendship_request_by_attendance(UUID) TO vibetype_account;
GRANT EXECUTE ON FUNCTION vibetype.friendship_status_by_attendance(UUID) TO vibetype_account;

COMMIT;
