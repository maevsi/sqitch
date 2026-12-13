BEGIN;

DROP POLICY event_occurrence_delete ON vibetype.event_occurrence;
DROP POLICY event_occurrence_update ON vibetype.event_occurrence;
DROP POLICY event_occurrence_insert ON vibetype.event_occurrence;
DROP POLICY event_occurrence_select ON vibetype.event_occurrence;

DROP TABLE vibetype.event_occurrence;

COMMIT;
