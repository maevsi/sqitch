BEGIN;

-- CHECK constraints cannot inspect array elements, so the rules for `urls` live in IMMUTABLE helpers.
-- They live in the vibetype schema so vibetype_account can call them with a plain EXECUTE grant; @behavior -* keeps them out of the GraphQL schema.
CREATE FUNCTION vibetype.event_urls_valid(_urls TEXT[]) RETURNS BOOLEAN
    LANGUAGE sql IMMUTABLE STRICT PARALLEL SAFE
    AS $$
  SELECT NOT EXISTS (
    SELECT 1
    FROM unnest(_urls) AS u
    WHERE u IS NULL
      OR char_length(u) > 2000
      OR u !~ '^https://[^[:space:]]+$'
  );
$$;

COMMENT ON FUNCTION vibetype.event_urls_valid(TEXT[]) IS E'@behavior -*\nReturns whether every element of an event''s urls is an https URL of at most 2,000 characters, the same rule as the url column.';

CREATE FUNCTION vibetype.event_urls_distinct(_urls TEXT[]) RETURNS BOOLEAN
    LANGUAGE sql IMMUTABLE STRICT PARALLEL SAFE
    AS $$
  SELECT (SELECT count(DISTINCT u) FROM unnest(_urls) AS u) = cardinality(_urls);
$$;

COMMENT ON FUNCTION vibetype.event_urls_distinct(TEXT[]) IS E'@behavior -*\nReturns whether the elements of an event''s urls are all different.';

GRANT EXECUTE ON FUNCTION vibetype.event_urls_valid(TEXT[]), vibetype.event_urls_distinct(TEXT[]) TO vibetype_account;

-- `url` stays the primary link. `urls` lists every public page of the event, `url` included.
ALTER TABLE vibetype.event
  ADD COLUMN urls TEXT[] NOT NULL DEFAULT '{}',
  ADD CONSTRAINT event_urls_cardinality_check CHECK (cardinality(urls) <= 50),
  ADD CONSTRAINT event_urls_valid_check CHECK (vibetype.event_urls_valid(urls)),
  ADD CONSTRAINT event_urls_distinct_check CHECK (vibetype.event_urls_distinct(urls));

COMMENT ON COLUMN vibetype.event.urls IS 'The event''s public pages, including the url. Holds at most 50 distinct entries, each starting with "https://" and not exceeding 2,000 characters.';
COMMENT ON CONSTRAINT event_urls_cardinality_check ON vibetype.event IS 'Limits the number of URLs of an event to 50.';
COMMENT ON CONSTRAINT event_urls_valid_check ON vibetype.event IS 'Ensures that every URL of an event starts with "https://" and does not exceed 2,000 characters.';
COMMENT ON CONSTRAINT event_urls_distinct_check ON vibetype.event IS 'Ensures that an event does not list the same URL twice.';

-- `urls` supersedes the single `url`, which stays writable for existing clients but is deprecated in the API.
COMMENT ON COLUMN vibetype.event.url IS E'@deprecated Use urls instead.\nThe event''s unified resource locator. Must start with "https://" and not exceed 2,000 characters.';

-- Existing events keep their single link as the first entry.
UPDATE vibetype.event SET urls = ARRAY[url] WHERE url IS NOT NULL;

-- `event` has column level grants, so the new column needs its own.
GRANT INSERT (urls) ON TABLE vibetype.event TO vibetype_account;
GRANT UPDATE (urls) ON TABLE vibetype.event TO vibetype_account;

COMMIT;
