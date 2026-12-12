BEGIN;

-- PostgreSQL has no RFC 5545 rule expander, so the instances of an event are materialized here by whoever writes the event (the client or an importer), from its start, end, recurrence rule, recurrence dates and recurrence exception dates.
CREATE TABLE vibetype.event_occurrence (
  id             UUID PRIMARY KEY DEFAULT gen_random_uuid(),

  "end"          TIMESTAMP WITH TIME ZONE,
  event_id       UUID NOT NULL REFERENCES vibetype.event(id) ON DELETE CASCADE,
  is_cancelled   BOOLEAN NOT NULL DEFAULT FALSE,
  recurrence_id  TIMESTAMP WITH TIME ZONE NOT NULL,
  start          TIMESTAMP WITH TIME ZONE NOT NULL,

  created_at     TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT CURRENT_TIMESTAMP,

  CONSTRAINT event_occurrence_end_check CHECK ("end" > start),
  UNIQUE (event_id, recurrence_id)
);

CREATE INDEX idx_event_occurrence_event_id_start ON vibetype.event_occurrence USING btree (event_id, start);
CREATE INDEX idx_event_occurrence_start ON vibetype.event_occurrence USING btree (start);

COMMENT ON TABLE vibetype.event_occurrence IS E'An instance of an event, following the RFC 5545 recurrence of the event: its start, end, recurrence rule, recurrence dates and recurrence exception dates. An event that does not repeat has one instance, its own start and end.\n\nThe database does not expand recurrence rules, so whoever writes the event also writes its instances here.';
COMMENT ON COLUMN vibetype.event_occurrence.id IS E'@behavior -insert -update\nPrimary key, uniquely identifies each occurrence.';
COMMENT ON COLUMN vibetype.event_occurrence."end" IS 'The end date and time of the instance, with time zone, which differs from the one its recurrence implies when the instance was moved. Optional, and must be after the start.';
COMMENT ON COLUMN vibetype.event_occurrence.event_id IS E'@behavior -update\nReference to the event the occurrence is an instance of.';
COMMENT ON COLUMN vibetype.event_occurrence.is_cancelled IS 'Indicates whether this instance is cancelled while the rest of the event takes place (STATUS:CANCELLED on an instance in RFC 5545). Defaults to `false`.';
COMMENT ON COLUMN vibetype.event_occurrence.recurrence_id IS E'@behavior -update\nThe start date and time of the instance as the event''s recurrence produces it (RECURRENCE-ID in RFC 5545), which identifies the instance within the event even when it was moved. The event''s own instance has the event''s start.';
COMMENT ON COLUMN vibetype.event_occurrence.start IS 'The start date and time of the instance, with time zone, which differs from the recurrence id when the instance was moved.';
COMMENT ON COLUMN vibetype.event_occurrence.created_at IS E'@behavior -insert -update\nTimestamp of when the occurrence was created, defaults to the current timestamp.';
COMMENT ON CONSTRAINT event_occurrence_end_check ON vibetype.event_occurrence IS 'Ensures that an occurrence ends after it starts.';
COMMENT ON CONSTRAINT event_occurrence_event_id_recurrence_id_key ON vibetype.event_occurrence IS 'Ensures that an event has each instance once, identified by its recurrence id, which also indexes the reference to the event.';
COMMENT ON INDEX vibetype.idx_event_occurrence_event_id_start IS 'B-Tree index serving the occurrences of an event ordered by start or within a date range.';
COMMENT ON INDEX vibetype.idx_event_occurrence_start IS 'B-Tree index serving the occurrences of all events within a date range.';

GRANT SELECT ON TABLE vibetype.event_occurrence TO vibetype_anonymous;
GRANT SELECT, DELETE ON TABLE vibetype.event_occurrence TO vibetype_account;
GRANT INSERT ("end", event_id, is_cancelled, recurrence_id, start) ON TABLE vibetype.event_occurrence TO vibetype_account;
GRANT UPDATE ("end", is_cancelled, start) ON TABLE vibetype.event_occurrence TO vibetype_account;

ALTER TABLE vibetype.event_occurrence ENABLE ROW LEVEL SECURITY;

-- The subqueries on `vibetype.event` run under its own policies.
CREATE POLICY event_occurrence_select ON vibetype.event_occurrence FOR SELECT USING (
  EXISTS (
    SELECT 1
    FROM vibetype.event e
    WHERE e.id = event_occurrence.event_id
  )
);

CREATE POLICY event_occurrence_insert ON vibetype.event_occurrence FOR INSERT WITH CHECK (
  EXISTS (
    SELECT 1
    FROM vibetype.event e
    WHERE e.id = event_occurrence.event_id
      AND e.created_by = (SELECT vibetype.invoker_account_id())
  )
);

CREATE POLICY event_occurrence_update ON vibetype.event_occurrence FOR UPDATE USING (
  EXISTS (
    SELECT 1
    FROM vibetype.event e
    WHERE e.id = event_occurrence.event_id
      AND e.created_by = (SELECT vibetype.invoker_account_id())
  )
);

CREATE POLICY event_occurrence_delete ON vibetype.event_occurrence FOR DELETE USING (
  EXISTS (
    SELECT 1
    FROM vibetype.event e
    WHERE e.id = event_occurrence.event_id
      AND e.created_by = (SELECT vibetype.invoker_account_id())
  )
);

COMMENT ON POLICY event_occurrence_select ON vibetype.event_occurrence IS 'Displays the occurrences of every event that the event policies display.';
COMMENT ON POLICY event_occurrence_insert ON vibetype.event_occurrence IS 'Only allows the event''s creator to add occurrences.';
COMMENT ON POLICY event_occurrence_update ON vibetype.event_occurrence IS 'Only allows the event''s creator to change occurrences.';
COMMENT ON POLICY event_occurrence_delete ON vibetype.event_occurrence IS 'Only allows the event''s creator to remove occurrences.';

-- Existing events do not repeat, so each gets its own instance. An end that is not after the start cannot be kept, so it is dropped.
INSERT INTO vibetype.event_occurrence ("end", event_id, recurrence_id, start)
SELECT
  CASE WHEN "end" > start THEN "end" END,
  id,
  start,
  start
FROM vibetype.event;

COMMIT;
