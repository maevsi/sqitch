BEGIN;

SELECT 1/(NOT has_function_privilege('vibetype_account', 'vibetype.invite(UUID, TEXT)', 'EXECUTE'))::INTEGER;

ROLLBACK;
