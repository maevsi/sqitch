BEGIN;

-- in /test/logic/scenario/model/jwt_create.sql

SELECT key, count, last_failure_at FROM vibetype_private.sign_in_failure WHERE FALSE;

ROLLBACK;
