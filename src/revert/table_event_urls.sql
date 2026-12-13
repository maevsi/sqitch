BEGIN;

COMMENT ON COLUMN vibetype.event.url IS 'The event''s unified resource locator. Must start with "https://" and not exceed 2,000 characters.';

ALTER TABLE vibetype.event DROP COLUMN urls;

DROP FUNCTION vibetype.event_urls_distinct(TEXT[]);
DROP FUNCTION vibetype.event_urls_valid(TEXT[]);

COMMIT;
