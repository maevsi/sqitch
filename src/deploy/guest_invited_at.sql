BEGIN;

ALTER TABLE vibetype.guest ADD COLUMN invited_at TIMESTAMP WITH TIME ZONE;

COMMENT ON COLUMN vibetype.guest.invited_at IS E'@behavior -insert\nTimestamp of when the organizer marked the guest as invited, as the organizer passes invitations on from their own device and the platform cannot tell whether they did. `NULL` while the guest is not marked as invited. Only the event''s organizer can set it.';

-- Anonymous invokers can never organize an event, so they have no use for it.
GRANT UPDATE (invited_at) ON TABLE vibetype.guest TO vibetype_account;

CREATE OR REPLACE FUNCTION vibetype.trigger_guest_update() RETURNS TRIGGER
    LANGUAGE plpgsql STRICT
    AS $$
DECLARE
  _is_invited BOOLEAN;
  _is_organizer BOOLEAN;
BEGIN
  _is_invited := (
    OLD.id = ANY (vibetype.guest_claim_array())
    OR
    EXISTS (
      SELECT 1
      FROM vibetype.contact c
      WHERE c.id = OLD.contact_id
      AND c.account_id = vibetype.invoker_account_id()
    )
  );
  -- The invoker has no usage on `vibetype_private`, so `events_organized()` is out of reach here.
  -- An anonymous invoker cannot organize an event, so the event policies hiding events from it do no harm.
  _is_organizer := EXISTS (
    SELECT 1
    FROM vibetype.event e
    WHERE e.id = OLD.event_id
    AND e.created_by = vibetype.invoker_account_id()
  );

  IF (NEW.feedback IS DISTINCT FROM OLD.feedback OR NEW.feedback_reason IS DISTINCT FROM OLD.feedback_reason) AND NOT _is_invited THEN
    RAISE 'Only the guest is allowed to alter the feedback and its reason, the organizer can set feedback_override instead!' USING ERRCODE = 'insufficient_privilege';
  END IF;

  IF NEW.feedback_override IS DISTINCT FROM OLD.feedback_override AND NOT _is_organizer THEN
    RAISE 'Only the organizer is allowed to alter the feedback override!' USING ERRCODE = 'insufficient_privilege';
  END IF;

  IF NEW.invited_at IS DISTINCT FROM OLD.invited_at AND NOT _is_organizer THEN
    RAISE 'Only the organizer is allowed to mark the guest as invited!' USING ERRCODE = 'insufficient_privilege';
  END IF;

  -- The organizer rejects a request by clearing it, anything else about a request is up to the guest.
  IF
    NEW.companion_count_requested IS DISTINCT FROM OLD.companion_count_requested
    AND NOT _is_invited
    AND NOT (_is_organizer AND NEW.companion_count_requested IS NULL)
  THEN
    RAISE 'Only the guest is allowed to request companions, the organizer can only clear the request!' USING ERRCODE = 'insufficient_privilege';
  END IF;

  IF NEW.companion_count > OLD.companion_count THEN
    IF NOT _is_organizer THEN
      RAISE 'Only the organizer is allowed to approve companions!' USING ERRCODE = 'insufficient_privilege';
    END IF;

    IF NEW.companion_count > GREATEST(OLD.companion_count, COALESCE(OLD.companion_count_requested, 0)) THEN
      RAISE 'The organizer can approve at most the requested companions!' USING ERRCODE = 'insufficient_privilege';
    END IF;

    -- An approval settles the request, whether in full or in part.
    NEW.companion_count_requested = NULL;
  ELSIF NEW.companion_count < OLD.companion_count AND NOT (_is_invited OR _is_organizer) THEN
    RAISE 'Only the guest or the organizer is allowed to lower the companions!' USING ERRCODE = 'insufficient_privilege';
  END IF;

  IF COALESCE(NEW.feedback_override, NEW.feedback) = 'canceled' THEN
    NEW.companion_count = 0;
    NEW.companion_count_requested = NULL;
  END IF;

  -- A request that does not exceed the approved companions asks for nothing.
  IF NEW.companion_count_requested <= NEW.companion_count THEN
    NEW.companion_count_requested = NULL;
  END IF;

  IF
      _is_invited
    AND (
      NEW.id IS DISTINCT FROM OLD.id
      OR NEW.contact_id IS DISTINCT FROM OLD.contact_id
      OR NEW.event_id IS DISTINCT FROM OLD.event_id
      OR NEW.created_at IS DISTINCT FROM OLD.created_at
      OR NEW.updated_at IS DISTINCT FROM OLD.updated_at
      OR NEW.updated_by IS DISTINCT FROM OLD.updated_by
    )
  THEN
    RAISE 'You''re only allowed to alter these columns: companion_count, companion_count_requested, feedback, feedback_override, feedback_reason!' USING ERRCODE = 'insufficient_privilege';
  END IF;

  NEW.updated_at = CURRENT_TIMESTAMP;
  NEW.updated_by = vibetype.invoker_account_id();
  RETURN NEW;
END $$;
COMMENT ON FUNCTION vibetype.trigger_guest_update() IS 'Checks if the caller has permissions to alter the desired columns: the guest sets the feedback and its reason, requests companions and lowers them, the organizer sets the feedback override, marks the guest as invited and approves companions up to the request.';

COMMIT;
