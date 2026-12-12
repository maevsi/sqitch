BEGIN;

ALTER TABLE vibetype.event
  DROP COLUMN recurrence_dates,
  DROP COLUMN recurrence_exception_dates,
  DROP COLUMN recurrence_rule;

COMMIT;
