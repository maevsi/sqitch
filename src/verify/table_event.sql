BEGIN;

SELECT id,
       address_id,
       description,
       "end",
       feedback_deadline,
       guest_count_maximum,
       invitation_text,
       is_archived,
       is_in_person,
       is_remote,
       name,
       slug,
       start,
       time_zone,
       url,
       visibility,
       created_at,
       created_by,
       effective_end
FROM vibetype.event WHERE FALSE;

SELECT 1/COUNT(*)
FROM pg_indexes
WHERE schemaname = 'vibetype' AND indexname = 'idx_event_name_trgm';

ROLLBACK;
