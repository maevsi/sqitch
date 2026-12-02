BEGIN;

-- Anonymous invokers can already list every public event, so searching them reveals nothing more; event_search() joins vibetype.event, whose policies still drop every event the invoker may not see.
GRANT EXECUTE ON FUNCTION vibetype.event_search_match(TEXT) TO vibetype_anonymous;
GRANT EXECUTE ON FUNCTION vibetype.event_search(TEXT, BOOLEAN) TO vibetype_anonymous;

COMMIT;
