BEGIN;

ALTER TABLE vibetype.event DROP COLUMN urls;

DROP FUNCTION vibetype_private.event_urls_distinct(TEXT[]);
DROP FUNCTION vibetype_private.event_urls_valid(TEXT[]);

COMMIT;
