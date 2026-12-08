BEGIN;

CREATE FUNCTION vibetype_private.trigger_report_notification() RETURNS trigger
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path = pg_catalog, public, pg_temp
    AS $$
DECLARE
  _payload JSONB;
BEGIN
  _payload := jsonb_build_object(
    'createdAt', NEW.created_at,
    'createdBy', (SELECT jsonb_build_object('id', a.id, 'username', a.username) FROM vibetype.account a WHERE a.id = NEW.created_by),
    'id', NEW.id,
    'reason', NEW.reason,
    'targetAccount', (SELECT jsonb_build_object('id', a.id, 'username', a.username) FROM vibetype.account a WHERE a.id = NEW.target_account_id),
    'targetEvent', (
      SELECT jsonb_build_object('createdByUsername', a.username, 'id', e.id, 'name', e.name, 'slug', e.slug)
      FROM vibetype.event e JOIN vibetype.account a ON a.id = e.created_by
      WHERE e.id = NEW.target_event_id
    ),
    'targetUploadId', NEW.target_upload_id
  );

  -- JSON escaping can inflate the reason past the notification payload limit, which would reject the report itself.
  IF octet_length(_payload::text) > 8000 THEN
    _payload := jsonb_set(_payload, '{reason}', to_jsonb(left(NEW.reason, 500) || '…'));
  END IF;

  INSERT INTO vibetype_private.notification (channel, payload) VALUES ('report', _payload::text);

  RETURN NEW;
END;
$$;

COMMENT ON FUNCTION vibetype_private.trigger_report_notification() IS 'Adds a notification for the report channel, so the team learns about the report.';

CREATE TRIGGER notification
  AFTER INSERT ON vibetype.report
  FOR EACH ROW
  EXECUTE FUNCTION vibetype_private.trigger_report_notification();

COMMIT;
