BEGIN;

SELECT time_zone FROM vibetype.event WHERE FALSE;
SELECT 'vibetype.trigger_event_check_time_zone()'::regprocedure;

ROLLBACK;
