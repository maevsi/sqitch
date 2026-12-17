BEGIN;

-- Returns the events the invoking app is installed on.
-- Needs SECURITY DEFINER to read `event_app`, whose policy evaluates the event policies, which are out of the app's reach.
CREATE FUNCTION vibetype_private.app_event_ids() RETURNS SETOF UUID
    LANGUAGE sql STABLE STRICT SECURITY DEFINER
    SET search_path = pg_catalog, public, pg_temp
    AS $$
  SELECT event_app.event_id
  FROM vibetype.event_app
  WHERE event_app.app_id = NULLIF(current_setting('jwt.claims.sub', true), '')::UUID;
$$;

COMMENT ON FUNCTION vibetype_private.app_event_ids() IS 'Returns the ids of the events the app that the token''s subject refers to is installed on.';

-- Returns the guests of those events.
-- Needs SECURITY DEFINER, as policies that read the guests while the guest policies read the contacts would recurse.
CREATE FUNCTION vibetype_private.app_guest_ids() RETURNS SETOF UUID
    LANGUAGE sql STABLE STRICT SECURITY DEFINER
    SET search_path = pg_catalog, public, pg_temp
    AS $$
  SELECT guest.id
  FROM vibetype.guest
  WHERE guest.event_id IN (SELECT vibetype_private.app_event_ids());
$$;

COMMENT ON FUNCTION vibetype_private.app_guest_ids() IS 'Returns the ids of the guests of the events the app that the token''s subject refers to is installed on.';

-- Returns the contacts of those guests, under the same condition.
CREATE FUNCTION vibetype_private.app_contact_ids() RETURNS SETOF UUID
    LANGUAGE sql STABLE STRICT SECURITY DEFINER
    SET search_path = pg_catalog, public, pg_temp
    AS $$
  SELECT guest.contact_id
  FROM vibetype.guest
  WHERE guest.event_id IN (SELECT vibetype_private.app_event_ids());
$$;

COMMENT ON FUNCTION vibetype_private.app_contact_ids() IS 'Returns the ids of the contacts of the guests of the events the app that the token''s subject refers to is installed on.';

GRANT EXECUTE ON FUNCTION vibetype_private.app_event_ids() TO vibetype_app;
GRANT EXECUTE ON FUNCTION vibetype_private.app_guest_ids() TO vibetype_app;
GRANT EXECUTE ON FUNCTION vibetype_private.app_contact_ids() TO vibetype_app;

-- These policies were open to every role, so an app would run into their functions, which it has no privilege for.
-- Limiting them to the roles that had access before changes nothing for these roles.
ALTER POLICY event_all ON vibetype.event TO vibetype_account, vibetype_anonymous;
ALTER POLICY event_select ON vibetype.event TO vibetype_account, vibetype_anonymous;
ALTER POLICY guest_select ON vibetype.guest TO vibetype_account, vibetype_anonymous;
ALTER POLICY attendance_select ON vibetype.attendance TO vibetype_account, vibetype_anonymous;
ALTER POLICY contact_select ON vibetype.contact TO vibetype_account, vibetype_anonymous;

-- An app reads only the columns it needs.
GRANT SELECT (id, event_id, contact_id) ON TABLE vibetype.guest TO vibetype_app;
GRANT SELECT (id, guest_id, checked_out, created_at) ON TABLE vibetype.attendance TO vibetype_app;
GRANT SELECT (id, first_name, nickname) ON TABLE vibetype.contact TO vibetype_app;
GRANT SELECT (id, name, slug, start) ON TABLE vibetype.event TO vibetype_app;

CREATE POLICY event_select_app ON vibetype.event FOR SELECT TO vibetype_app
USING (event.id IN (SELECT vibetype_private.app_event_ids()));

CREATE POLICY guest_select_app ON vibetype.guest FOR SELECT TO vibetype_app
USING (guest.event_id IN (SELECT vibetype_private.app_event_ids()));

CREATE POLICY attendance_select_app ON vibetype.attendance FOR SELECT TO vibetype_app
USING (attendance.guest_id IN (SELECT vibetype_private.app_guest_ids()));

CREATE POLICY contact_select_app ON vibetype.contact FOR SELECT TO vibetype_app
USING (contact.id IN (SELECT vibetype_private.app_contact_ids()));

COMMIT;
