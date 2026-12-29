BEGIN;

SELECT 1/count(*) FROM pg_publication WHERE pubname = 'dbz_publication';

ROLLBACK;
