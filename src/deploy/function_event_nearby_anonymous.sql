BEGIN;

-- event_nearby_match() only returns public events, whose addresses anonymous invokers can already read, so its distances locate nothing they could not see before.
GRANT EXECUTE ON FUNCTION vibetype.event_nearby_match(DOUBLE PRECISION, DOUBLE PRECISION, DOUBLE PRECISION) TO vibetype_anonymous;
GRANT EXECUTE ON FUNCTION vibetype.event_nearby(DOUBLE PRECISION, DOUBLE PRECISION, DOUBLE PRECISION, BOOLEAN) TO vibetype_anonymous;

COMMIT;
