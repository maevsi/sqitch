BEGIN;

SELECT urls FROM vibetype.event WHERE FALSE;

SELECT 1/COUNT(*)
FROM pg_constraint
WHERE conrelid = 'vibetype.event'::regclass
  AND conname IN ('event_urls_cardinality_check', 'event_urls_valid_check', 'event_urls_distinct_check');

SELECT 1/COUNT(*)
FROM pg_proc p
JOIN pg_namespace n ON n.oid = p.pronamespace
WHERE n.nspname = 'vibetype' AND p.proname IN ('event_urls_valid', 'event_urls_distinct');

DO $$
BEGIN
  ASSERT (SELECT description LIKE '@deprecated Use urls instead.%'
          FROM pg_catalog.pg_description
          WHERE objoid = 'vibetype.event'::regclass
            AND objsubid = (SELECT attnum
                            FROM pg_catalog.pg_attribute
                            WHERE attrelid = 'vibetype.event'::regclass AND attname = 'url'));
END $$;

ROLLBACK;
