BEGIN;

-- The default keeps clients that don't send a time zone yet working and gives existing events one, as almost all of them take place in Germany.
ALTER TABLE vibetype.event ADD COLUMN time_zone TEXT NOT NULL DEFAULT 'Europe/Berlin';

COMMENT ON COLUMN vibetype.event.time_zone IS 'The time zone in which the event takes place, in IANA format, e.g. `Europe/Berlin` or `America/New_York`. Its start and end are shown in it, so that they read the same for every viewer.';

CREATE FUNCTION vibetype.trigger_event_check_time_zone() RETURNS TRIGGER
    LANGUAGE plpgsql
    AS $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_catalog.pg_timezone_names WHERE name = NEW.time_zone) THEN
    RAISE EXCEPTION 'Invalid time zone: %', NEW.time_zone USING ERRCODE = 'check_violation';
  END IF;

  RETURN NEW;
END;
$$;
COMMENT ON FUNCTION vibetype.trigger_event_check_time_zone() IS 'Validates that the time zone of an event is a valid IANA time zone.';

CREATE TRIGGER time_zone
  BEFORE INSERT OR UPDATE OF time_zone
  ON vibetype.event
  FOR EACH ROW
  EXECUTE FUNCTION vibetype.trigger_event_check_time_zone();

GRANT INSERT (time_zone), UPDATE (time_zone) ON TABLE vibetype.event TO vibetype_account;

COMMIT;
