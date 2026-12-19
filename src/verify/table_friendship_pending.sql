BEGIN;

SELECT account_id, contact_id, created_at FROM vibetype_private.friendship_pending WHERE FALSE;

ROLLBACK;
