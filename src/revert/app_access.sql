BEGIN;

DROP POLICY contact_select_app ON vibetype.contact;
DROP POLICY attendance_select_app ON vibetype.attendance;
DROP POLICY guest_select_app ON vibetype.guest;
DROP POLICY event_select_app ON vibetype.event;

REVOKE SELECT (id, name, slug, start) ON TABLE vibetype.event FROM vibetype_app;
REVOKE SELECT (id, first_name, nickname) ON TABLE vibetype.contact FROM vibetype_app;
REVOKE SELECT (id, guest_id, checked_out, created_at) ON TABLE vibetype.attendance FROM vibetype_app;
REVOKE SELECT (id, event_id, contact_id) ON TABLE vibetype.guest FROM vibetype_app;

ALTER POLICY contact_select ON vibetype.contact TO PUBLIC;
ALTER POLICY attendance_select ON vibetype.attendance TO PUBLIC;
ALTER POLICY guest_select ON vibetype.guest TO PUBLIC;
ALTER POLICY event_select ON vibetype.event TO PUBLIC;
ALTER POLICY event_all ON vibetype.event TO PUBLIC;

REVOKE EXECUTE ON FUNCTION vibetype_private.app_contact_ids() FROM vibetype_app;
REVOKE EXECUTE ON FUNCTION vibetype_private.app_guest_ids() FROM vibetype_app;
REVOKE EXECUTE ON FUNCTION vibetype_private.app_event_ids() FROM vibetype_app;

DROP FUNCTION vibetype_private.app_contact_ids();
DROP FUNCTION vibetype_private.app_guest_ids();
DROP FUNCTION vibetype_private.app_event_ids();

COMMIT;
