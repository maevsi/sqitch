BEGIN;

DROP TRIGGER notification_accepted ON vibetype.friendship;
DROP TRIGGER notification_requested ON vibetype.friendship;
DROP FUNCTION vibetype_private.trigger_friendship_notification();

COMMIT;
