BEGIN;

DROP TRIGGER notification ON vibetype.report;
DROP FUNCTION vibetype_private.trigger_report_notification();

COMMIT;
