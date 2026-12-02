BEGIN;

REVOKE EXECUTE ON FUNCTION vibetype.event_search(TEXT, BOOLEAN) FROM vibetype_anonymous;
REVOKE EXECUTE ON FUNCTION vibetype.event_search_match(TEXT) FROM vibetype_anonymous;

COMMIT;
