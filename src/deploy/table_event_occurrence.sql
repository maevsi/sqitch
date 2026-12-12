BEGIN;

CREATE TABLE vibetype.event_occurrence (
  id          UUID PRIMARY KEY DEFAULT gen_random_uuid(),

  "end"       TIMESTAMP WITH TIME ZONE,
  event_id    UUID NOT NULL REFERENCES vibetype.event(id) ON DELETE CASCADE,
  start       TIMESTAMP WITH TIME ZONE NOT NULL,

  created_at  TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT CURRENT_TIMESTAMP,

  CONSTRAINT event_occurrence_end_check CHECK ("end" > start),
  UNIQUE (event_id, start)
);

-- The unique constraint above also indexes `event_id`.
CREATE INDEX idx_event_occurrence_start ON vibetype.event_occurrence USING btree (start);

-- The event row's start and end are its primary date. This table lists all dates of the event, the primary date included.
COMMENT ON TABLE vibetype.event_occurrence IS 'A date of an event, which can take place on several dates. The start and end of the event itself are its primary date, and this table lists all dates, the primary date included.';
COMMENT ON COLUMN vibetype.event_occurrence.id IS E'@behavior -insert -update\nPrimary key, uniquely identifies each occurrence.';
COMMENT ON COLUMN vibetype.event_occurrence."end" IS 'The occurrence''s end date and time, with time zone. Optional, and must be after the start.';
COMMENT ON COLUMN vibetype.event_occurrence.event_id IS E'@behavior -update\nReference to the event the occurrence belongs to.';
COMMENT ON COLUMN vibetype.event_occurrence.start IS 'The occurrence''s start date and time, with time zone.';
COMMENT ON COLUMN vibetype.event_occurrence.created_at IS E'@behavior -insert -update\nTimestamp of when the occurrence was created, defaults to the current timestamp.';
COMMENT ON CONSTRAINT event_occurrence_end_check ON vibetype.event_occurrence IS 'Ensures that an occurrence ends after it starts.';
COMMENT ON CONSTRAINT event_occurrence_event_id_start_key ON vibetype.event_occurrence IS 'Ensures that an event lists each start once, which also indexes the reference to the event.';
COMMENT ON INDEX vibetype.idx_event_occurrence_start IS 'B-Tree index on the start, for listing an event''s occurrences in order.';

GRANT SELECT ON TABLE vibetype.event_occurrence TO vibetype_anonymous;
GRANT SELECT, DELETE ON TABLE vibetype.event_occurrence TO vibetype_account;
GRANT INSERT ("end", event_id, start) ON TABLE vibetype.event_occurrence TO vibetype_account;
GRANT UPDATE ("end", start) ON TABLE vibetype.event_occurrence TO vibetype_account;

ALTER TABLE vibetype.event_occurrence ENABLE ROW LEVEL SECURITY;

-- Display the occurrences of every event that the event policies display.
CREATE POLICY event_occurrence_select ON vibetype.event_occurrence FOR SELECT USING (
  EXISTS (
    SELECT 1
    FROM vibetype.event e
    WHERE e.id = event_occurrence.event_id
  )
);

-- Only the event's creator may add occurrences.
CREATE POLICY event_occurrence_insert ON vibetype.event_occurrence FOR INSERT WITH CHECK (
  EXISTS (
    SELECT 1
    FROM vibetype.event e
    WHERE e.id = event_occurrence.event_id
      AND e.created_by = (SELECT vibetype.invoker_account_id())
  )
);

-- Only the event's creator may change occurrences.
CREATE POLICY event_occurrence_update ON vibetype.event_occurrence FOR UPDATE USING (
  EXISTS (
    SELECT 1
    FROM vibetype.event e
    WHERE e.id = event_occurrence.event_id
      AND e.created_by = (SELECT vibetype.invoker_account_id())
  )
);

-- Only the event's creator may remove occurrences.
CREATE POLICY event_occurrence_delete ON vibetype.event_occurrence FOR DELETE USING (
  EXISTS (
    SELECT 1
    FROM vibetype.event e
    WHERE e.id = event_occurrence.event_id
      AND e.created_by = (SELECT vibetype.invoker_account_id())
  )
);

-- Existing events get one occurrence from their own dates. An end that is not after the start cannot be kept, so it is dropped.
INSERT INTO vibetype.event_occurrence ("end", event_id, start)
SELECT
  CASE WHEN "end" > start THEN "end" END,
  id,
  start
FROM vibetype.event;

COMMIT;
