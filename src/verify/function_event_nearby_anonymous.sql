BEGIN;

DO $$
BEGIN
  ASSERT (SELECT pg_catalog.has_function_privilege('vibetype_anonymous', 'vibetype.event_nearby(DOUBLE PRECISION, DOUBLE PRECISION, DOUBLE PRECISION, BOOLEAN)', 'EXECUTE'));
  ASSERT (SELECT pg_catalog.has_function_privilege('vibetype_anonymous', 'vibetype.event_nearby_match(DOUBLE PRECISION, DOUBLE PRECISION, DOUBLE PRECISION)', 'EXECUTE'));
END $$;

ROLLBACK;
