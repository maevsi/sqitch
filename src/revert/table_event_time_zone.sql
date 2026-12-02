BEGIN;

DROP TRIGGER time_zone ON vibetype.event;
DROP FUNCTION vibetype.trigger_event_check_time_zone();
ALTER TABLE vibetype.event DROP COLUMN time_zone;

COMMIT;
