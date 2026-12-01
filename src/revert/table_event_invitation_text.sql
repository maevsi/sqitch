BEGIN;

ALTER TABLE vibetype.event DROP COLUMN invitation_text;

COMMIT;
