BEGIN;

ALTER TABLE vibetype.event DROP COLUMN urls;

DROP FUNCTION vibetype.event_urls_distinct(TEXT[]);
DROP FUNCTION vibetype.event_urls_valid(TEXT[]);

COMMIT;
