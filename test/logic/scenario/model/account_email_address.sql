\echo test_account_email_address...

BEGIN;

SAVEPOINT account_email_address_own;
DO $$
DECLARE
  accountA UUID;
BEGIN
  accountA := vibetype_test.account_registration_verified('a', 'a@example.com');
  PERFORM vibetype_test.account_registration_verified('b', 'b@example.com');

  PERFORM vibetype_test.invoker_set(accountA);

  IF vibetype.account_email_address() IS DISTINCT FROM 'a@example.com' THEN
    RAISE EXCEPTION 'Test failed: account_email_address did not return the invoking account''s email address';
  END IF;
END $$;
ROLLBACK TO SAVEPOINT account_email_address_own;

SAVEPOINT account_email_address_anonymous;
DO $$
BEGIN
  PERFORM vibetype_test.invoker_set_anonymous();

  BEGIN
    PERFORM vibetype.account_email_address();
  EXCEPTION
    WHEN insufficient_privilege THEN
      RETURN;
  END;

  RAISE EXCEPTION 'Test failed: anonymous user should not be able to call account_email_address';
END $$;
ROLLBACK TO SAVEPOINT account_email_address_anonymous;

ROLLBACK;
