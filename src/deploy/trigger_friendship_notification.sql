BEGIN;

CREATE FUNCTION vibetype_private.trigger_friendship_notification() RETURNS TRIGGER
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path = pg_catalog, public, pg_temp
    AS $$
DECLARE
  _channel TEXT;
  _recipient_account_id UUID;
  _sender_account_id UUID;
BEGIN
  IF (TG_OP = 'INSERT') THEN
    _channel := 'friendship_requested';
    _sender_account_id := NEW.created_by;
    _recipient_account_id := CASE WHEN NEW.created_by = NEW.a_account_id THEN NEW.b_account_id ELSE NEW.a_account_id END;
  ELSE
    _channel := 'friendship_accepted';
    _recipient_account_id := NEW.created_by;
    _sender_account_id := CASE WHEN NEW.created_by = NEW.a_account_id THEN NEW.b_account_id ELSE NEW.a_account_id END;
  END IF;

  INSERT INTO vibetype_private.notification (channel, payload)
  SELECT
    _channel,
    jsonb_pretty(jsonb_build_object(
      'data', jsonb_build_object(
        'friendship_id', NEW.id,
        'recipient', jsonb_build_object(
          'account_id', recipient.id,
          'email_address', recipient_private.email_address,
          'username', recipient.username
        ),
        'sender', jsonb_build_object(
          'account_id', sender.id,
          'username', sender.username
        )
      ),
      'template', jsonb_build_object('language', COALESCE(
        (SELECT contact.language::TEXT FROM vibetype.contact WHERE contact.account_id = recipient.id AND contact.created_by = recipient.id),
        'en'
      ))
    ))
  FROM vibetype.account recipient
  JOIN vibetype_private.account recipient_private ON recipient_private.id = recipient.id
  JOIN vibetype.account sender ON sender.id = _sender_account_id
  WHERE recipient.id = _recipient_account_id;

  RETURN NULL;
END;
$$;

COMMENT ON FUNCTION vibetype_private.trigger_friendship_notification() IS 'Adds a notification for the channel `friendship_requested` to the recipient of a new friendship request, and for `friendship_accepted` to the requester of an accepted one. The language is the one of the recipient''s own contact, `en` without one.';

CREATE TRIGGER notification_requested
  AFTER INSERT
  ON vibetype.friendship
  FOR EACH ROW
  EXECUTE FUNCTION vibetype_private.trigger_friendship_notification();

CREATE TRIGGER notification_accepted
  AFTER UPDATE OF status
  ON vibetype.friendship
  FOR EACH ROW
  WHEN (OLD.status IS DISTINCT FROM NEW.status AND NEW.status = 'accepted')
  EXECUTE FUNCTION vibetype_private.trigger_friendship_notification();

COMMIT;
