BEGIN;

-- in /test/logic/scenario/model/report/constraints.sql

SELECT 1/count(*)
FROM pg_catalog.pg_index
JOIN pg_catalog.pg_constraint ON pg_constraint.conindid = pg_index.indexrelid
WHERE pg_constraint.conname = 'report_created_by_target_account_id_target_event_id_target__key'
  AND pg_index.indnullsnotdistinct;

ROLLBACK;
