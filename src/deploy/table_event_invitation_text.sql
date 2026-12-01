BEGIN;

ALTER TABLE vibetype.event ADD COLUMN invitation_text TEXT CONSTRAINT event_invitation_text_check CHECK (
  char_length(invitation_text) BETWEEN 1 AND 1000
  AND invitation_text !~ '\{(?!(event|link|name|organizer|start)\})'
);

COMMENT ON COLUMN vibetype.event.invitation_text IS E'The text an organizer shares along with a guest''s invitation link, in place of the default text when not `NULL`. Must be non-empty and not exceed 1,000 characters.\n\nCurly braces may only open one of the placeholders `{event}`, `{link}`, `{name}`, `{organizer}` and `{start}`, which the client replaces with the event''s name, the invitation link, the guest''s name, the organizer''s name and the event''s start.';

GRANT INSERT (invitation_text), UPDATE (invitation_text) ON TABLE vibetype.event TO vibetype_account;

COMMIT;
