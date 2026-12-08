BEGIN;

-- The constraint never matched before, as two of its target columns are always null, so duplicates may exist; the earliest report per element is kept.
DELETE FROM vibetype.report
WHERE id IN (
  SELECT id FROM (
    SELECT id, row_number() OVER (PARTITION BY created_by, target_account_id, target_event_id, target_upload_id ORDER BY created_at, id) AS position
    FROM vibetype.report
  ) report_ranked
  WHERE position > 1
);

ALTER TABLE vibetype.report
  DROP CONSTRAINT report_created_by_target_account_id_target_event_id_target__key,
  ADD CONSTRAINT report_created_by_target_account_id_target_event_id_target__key UNIQUE NULLS NOT DISTINCT (created_by, target_account_id, target_event_id, target_upload_id);

COMMENT ON CONSTRAINT report_created_by_target_account_id_target_event_id_target__key ON vibetype.report IS 'Ensures that the same user cannot submit multiple reports on the same element (account, event, or upload).';

COMMIT;
