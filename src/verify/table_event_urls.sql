BEGIN;

SELECT urls FROM vibetype.event WHERE FALSE;

SELECT 1/COUNT(*)
FROM pg_constraint
WHERE conrelid = 'vibetype.event'::regclass
  AND conname IN ('event_urls_cardinality_check', 'event_urls_valid_check', 'event_urls_distinct_check');

SELECT 1/COUNT(*)
FROM pg_proc p
JOIN pg_namespace n ON n.oid = p.pronamespace
WHERE n.nspname = 'vibetype_private' AND p.proname IN ('event_urls_valid', 'event_urls_distinct');

ROLLBACK;
