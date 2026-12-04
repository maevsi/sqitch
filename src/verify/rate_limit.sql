BEGIN;

-- in /test/logic/scenario/model/jwt_create.sql

SELECT action, key, count, last_at FROM vibetype_private.rate_limit WHERE FALSE;

SELECT 'vibetype_private.rate_limit_key(TEXT)'::regprocedure,
  'vibetype_private.rate_limit_assert(TEXT, TEXT, INTEGER, INTERVAL, INTERVAL)'::regprocedure,
  'vibetype_private.rate_limit_hit(TEXT, TEXT)'::regprocedure,
  'vibetype_private.rate_limit_clear(TEXT, TEXT)'::regprocedure;

ROLLBACK;
