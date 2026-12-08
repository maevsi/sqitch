BEGIN;

ALTER TABLE vibetype.report
  DROP CONSTRAINT report_created_by_target_account_id_target_event_id_target__key,
  ADD CONSTRAINT report_created_by_target_account_id_target_event_id_target__key UNIQUE (created_by, target_account_id, target_event_id, target_upload_id);

COMMENT ON CONSTRAINT report_created_by_target_account_id_target_event_id_target__key ON vibetype.report IS 'Ensures that the same user cannot submit multiple reports on the same element (account, event, or upload).';

COMMIT;
