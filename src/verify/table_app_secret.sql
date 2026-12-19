BEGIN;

-- in /test/logic/scenario/database/app_secret_create.sql

SELECT app_id, secret_hash, created_at FROM vibetype_private.app_secret WHERE FALSE;

ROLLBACK;
