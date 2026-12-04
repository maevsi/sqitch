BEGIN;

-- Platform-sent invitation emails need each recipient's prior consent, which is not given for invitees, so the function stays in place unused until a decision on sending them returns.
REVOKE EXECUTE ON FUNCTION vibetype.invite(UUID, TEXT) FROM vibetype_account;

COMMENT ON FUNCTION vibetype.invite(UUID, TEXT) IS E'@behavior -*\nAdds a notification for the invitation channel. Not executable by accounts while platform-sent invitation emails are disabled.\n\nError codes:\n- **P0002** when the guest, event, contact, the contact email address, or the account email address is not accessible.\n- **VTEUP** when the event is a draft or not yet published.';

COMMIT;
