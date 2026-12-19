BEGIN;

CREATE TYPE vibetype.attendance_guest AS (
  first_name TEXT,
  account_id UUID,
  username TEXT
);

COMMENT ON TYPE vibetype.attendance_guest IS 'The public part of the guest behind an attendance: the first name of the guest''s contact and the guest''s account, if any.';

CREATE FUNCTION vibetype.attendance_guest(attendance_id UUID) RETURNS vibetype.attendance_guest
    LANGUAGE sql STABLE STRICT SECURITY DEFINER
    SET search_path = pg_catalog, public, pg_temp
    AS $$
  SELECT contact.first_name, account.id, account.username
  FROM vibetype.attendance
  JOIN vibetype.guest ON guest.id = attendance.guest_id
  JOIN vibetype.event ON event.id = guest.event_id
  JOIN vibetype.contact ON contact.id = COALESCE(attendance.contact_id, guest.contact_id)
  LEFT JOIN vibetype.account ON account.id = contact.account_id AND account.email_address_verified
  WHERE attendance.id = attendance_guest.attendance_id
    AND (
      attendance.id = ANY(vibetype.attendance_claim_array())
      OR guest.id = ANY(vibetype.guest_claim_array())
      OR event.created_by = vibetype.invoker_account_id()
    )
    AND NOT (event.created_by = ANY(vibetype_private.account_block_ids()))
    AND NOT (contact.created_by = ANY(vibetype_private.account_block_ids()))
    AND (contact.account_id IS NULL OR NOT (contact.account_id = ANY(vibetype_private.account_block_ids())))
$$;

COMMENT ON FUNCTION vibetype.attendance_guest(UUID) IS 'Returns the first name and account of the guest behind an attendance, without revealing the rest of the guest''s contact. Returns nothing unless the attendance is in the attendance claims, its guest is in the guest claims, or the invoker organizes the event, and nothing when an account block exists between the invoker and the event organizer, the contact''s creator or the guest''s account.';

GRANT EXECUTE ON FUNCTION vibetype.attendance_guest(UUID) TO vibetype_account, vibetype_anonymous;

COMMIT;
