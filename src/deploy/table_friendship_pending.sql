BEGIN;

CREATE TABLE vibetype_private.friendship_pending (
  account_id  UUID NOT NULL REFERENCES vibetype.account(id) ON DELETE CASCADE,
  contact_id  UUID NOT NULL REFERENCES vibetype.contact(id) ON DELETE CASCADE,

  created_at  TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT CURRENT_TIMESTAMP,

  PRIMARY KEY (account_id, contact_id)
);

CREATE INDEX idx_friendship_pending_contact_id ON vibetype_private.friendship_pending USING btree (contact_id);

COMMENT ON TABLE vibetype_private.friendship_pending IS 'Friendship requests from an account to a contact that has no account yet.';
COMMENT ON COLUMN vibetype_private.friendship_pending.account_id IS 'The requesting account.';
COMMENT ON COLUMN vibetype_private.friendship_pending.contact_id IS 'The contact that is requested.';
COMMENT ON COLUMN vibetype_private.friendship_pending.created_at IS 'The timestamp of the request.';
COMMENT ON INDEX vibetype_private.idx_friendship_pending_contact_id IS 'B-Tree index to optimize lookups by contact.';

CREATE FUNCTION vibetype_private.trigger_contact_friendship_pending_promote() RETURNS TRIGGER
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path = pg_catalog, public, pg_temp
    AS $$
BEGIN
  INSERT INTO vibetype.friendship (a_account_id, b_account_id, created_by)
  SELECT
    LEAST(pending.account_id, NEW.account_id),
    GREATEST(pending.account_id, NEW.account_id),
    pending.account_id
  FROM vibetype_private.friendship_pending pending
  WHERE pending.contact_id = NEW.id
    AND pending.account_id <> NEW.account_id
    AND NOT EXISTS (
      SELECT 1
      FROM vibetype.account_block
      WHERE (created_by = pending.account_id AND blocked_account_id = NEW.account_id)
        OR (created_by = NEW.account_id AND blocked_account_id = pending.account_id)
    )
  ON CONFLICT (a_account_id, b_account_id) DO NOTHING;

  DELETE FROM vibetype_private.friendship_pending WHERE contact_id = NEW.id;

  RETURN NULL;
END;
$$;

COMMENT ON FUNCTION vibetype_private.trigger_contact_friendship_pending_promote() IS 'Turns the pending friendship requests to a contact into friendship requests once the contact is linked to an account, unless either side blocked the other.';

CREATE TRIGGER friendship_pending_promote
  AFTER UPDATE OF account_id
  ON vibetype.contact
  FOR EACH ROW
  WHEN (OLD.account_id IS NULL AND NEW.account_id IS NOT NULL)
  EXECUTE FUNCTION vibetype_private.trigger_contact_friendship_pending_promote();

COMMIT;
