CREATE OR REPLACE FUNCTION vibetype_test.event_create (
  _created_by UUID,
  _name TEXT,
  _slug TEXT,
  _start TEXT,
  _visibility TEXT
) RETURNS UUID AS $$
DECLARE
  _id UUID;
BEGIN
  PERFORM vibetype_test.invoker_set(_created_by);

  INSERT INTO vibetype.event(created_by, name, slug, start, visibility, time_zone)
  VALUES (_created_by, _name, _slug, _start::TIMESTAMP WITH TIME ZONE, _visibility::vibetype.event_visibility, 'Europe/Berlin')
  RETURNING id INTO _id;

  PERFORM vibetype_test.invoker_set_previous();

  RETURN _id;
END $$ LANGUAGE plpgsql;

GRANT EXECUTE ON FUNCTION vibetype_test.event_create(UUID, TEXT, TEXT, TEXT, TEXT) TO vibetype_account;


CREATE OR REPLACE FUNCTION vibetype_test.event_select_address_coordinates(
  _event_id UUID
)
RETURNS DOUBLE PRECISION[] AS $$
DECLARE
  _latitude DOUBLE PRECISION;
  _longitude DOUBLE PRECISION;
BEGIN
  SELECT
    ST_Y(a.location::geometry),
    ST_X(a.location::geometry)
  INTO
    _latitude,
    _longitude
  FROM
    vibetype.event e
  JOIN
    vibetype.address a ON e.address_id = a.id
  WHERE
    e.id = _event_id;

  RETURN ARRAY[_latitude, _longitude];
END;
$$ LANGUAGE plpgsql STABLE STRICT SECURITY DEFINER;

COMMENT ON FUNCTION vibetype_test.event_select_address_coordinates(UUID) IS 'Returns an array with latitude and longitude of the event''s current location data.';

GRANT EXECUTE ON FUNCTION vibetype_test.event_select_address_coordinates(UUID) TO vibetype_account;


CREATE OR REPLACE FUNCTION vibetype_test.event_select_by_preference_event_location(
  _account_id UUID
)
RETURNS TABLE (
  event_id UUID,
  distance DOUBLE PRECISION
) AS $$
  SELECT
    e.id AS event_id,
    ST_Distance(p.location, addr.location) AS distance
  FROM
    vibetype.preference_event_location p,
    vibetype.event e
  JOIN
    vibetype.address addr ON e.address_id = addr.id
  WHERE
    p.created_by = _account_id
    AND ST_DWithin(p.location, addr.location, p.radius);
$$ LANGUAGE sql STABLE STRICT SECURITY DEFINER;

COMMENT ON FUNCTION vibetype_test.event_select_by_preference_event_location(UUID) IS 'Returns events within the radius of any of the account''s preferred event locations, with their distance in meters.';

GRANT EXECUTE ON FUNCTION vibetype_test.event_select_by_preference_event_location(UUID) TO vibetype_account;


CREATE OR REPLACE FUNCTION vibetype_test.event_test (
  _test_case TEXT,
  _account_id UUID,
  _expected_result UUID[]
) RETURNS VOID AS $$
BEGIN
  IF _account_id IS NULL THEN
    PERFORM vibetype_test.invoker_set_anonymous();
  ELSE
    PERFORM vibetype_test.invoker_set(_account_id);
  END IF;

  IF EXISTS (SELECT id FROM vibetype.event EXCEPT SELECT * FROM unnest(_expected_result)) THEN
    RAISE EXCEPTION '%: some event should not appear in the query result', _test_case;
  END IF;

  IF EXISTS (SELECT * FROM unnest(_expected_result) EXCEPT SELECT id FROM vibetype.event) THEN
    RAISE EXCEPTION '%: some event is missing in the query result', _test_case;
  END IF;

  PERFORM vibetype_test.invoker_set_previous();
END $$ LANGUAGE plpgsql;

GRANT EXECUTE ON FUNCTION vibetype_test.event_test(TEXT, UUID, UUID[]) TO vibetype_account;


CREATE OR REPLACE FUNCTION vibetype_test.event_update_address_coordinates(
  _event_id UUID,
  _latitude DOUBLE PRECISION,
  _longitude DOUBLE PRECISION
)
RETURNS VOID
    LANGUAGE plpgsql STRICT SECURITY DEFINER
    AS $$
DECLARE
  _address_id UUID;
BEGIN
  SELECT address_id INTO _address_id
  FROM vibetype.event
  WHERE id = _event_id;

  IF _address_id IS NULL THEN
    INSERT INTO vibetype.address (name, location, created_by)
      SELECT 'address', ST_Point(_longitude, _latitude, 4326), created_by
      FROM vibetype.event
      WHERE id = _event_id
      RETURNING id INTO _address_id;

    UPDATE vibetype.event
    SET address_id = _address_id
    WHERE id = _event_id;
  ELSE
    UPDATE vibetype.address
    SET location = ST_Point(_longitude, _latitude, 4326)
    WHERE id = _address_id;
  END IF;
END;
$$;

COMMENT ON FUNCTION vibetype_test.event_update_address_coordinates(UUID, DOUBLE PRECISION, DOUBLE PRECISION) IS 'Sets an event''s location based on latitude and longitude (GPS coordinates), creating its address if it has none.';

GRANT EXECUTE ON FUNCTION vibetype_test.event_update_address_coordinates(UUID, DOUBLE PRECISION, DOUBLE PRECISION) TO vibetype_account;
