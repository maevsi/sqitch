BEGIN;

DROP TRIGGER friendship_pending_promote ON vibetype.contact;
DROP FUNCTION vibetype_private.trigger_contact_friendship_pending_promote();
DROP TABLE vibetype_private.friendship_pending;

COMMIT;
