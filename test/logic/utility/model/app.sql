CREATE FUNCTION vibetype_test.app_create (
  _created_by UUID,
  _name TEXT
) RETURNS UUID
    LANGUAGE plpgsql STRICT SECURITY DEFINER
    SET search_path = pg_catalog, public, pg_temp
    AS $$
DECLARE
  _id UUID;
BEGIN
  INSERT INTO vibetype.app (name, icon_svg, url, url_attendance, created_by)
  VALUES (_name, '<svg/>', 'https://app.example.com', 'https://app.example.com/attendance', _created_by)
  RETURNING id INTO _id;

  RETURN _id;
END $$;

GRANT EXECUTE ON FUNCTION vibetype_test.app_create(UUID, TEXT) TO vibetype_account;


CREATE FUNCTION vibetype_test.app_install (
  _app_id UUID,
  _event_id UUID,
  _created_by UUID
) RETURNS UUID
    LANGUAGE sql STRICT SECURITY DEFINER
    SET search_path = pg_catalog, public, pg_temp
    AS $$
  INSERT INTO vibetype.event_app (app_id, event_id, created_by)
  VALUES (_app_id, _event_id, _created_by)
  RETURNING id;
$$;

GRANT EXECUTE ON FUNCTION vibetype_test.app_install(UUID, UUID, UUID) TO vibetype_account;


CREATE FUNCTION vibetype_test.app_uninstall (
  _app_id UUID,
  _event_id UUID
) RETURNS VOID
    LANGUAGE sql STRICT SECURITY DEFINER
    SET search_path = pg_catalog, public, pg_temp
    AS $$
  DELETE FROM vibetype.event_app WHERE app_id = _app_id AND event_id = _event_id;
$$;

GRANT EXECUTE ON FUNCTION vibetype_test.app_uninstall(UUID, UUID) TO vibetype_account;
