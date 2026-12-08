BEGIN;

SELECT invited_at FROM vibetype.guest WHERE FALSE;

SELECT 1/has_column_privilege('vibetype_account', 'vibetype.guest', 'invited_at', 'UPDATE')::INTEGER;
SELECT 1/(NOT has_column_privilege('vibetype_anonymous', 'vibetype.guest', 'invited_at', 'UPDATE'))::INTEGER;

ROLLBACK;
