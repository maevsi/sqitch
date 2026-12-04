\echo test_upload_usage...

BEGIN;

-- Finished and fresh unfinished uploads count, stale unfinished ones and those of other accounts don't.
SAVEPOINT account_upload_usage_bytes;
DO $$
DECLARE
  accountA UUID;
  accountB UUID;
  usageBytes BIGINT;
BEGIN
  accountA := vibetype_test.account_registration_verified('a', 'a@example.com');
  accountB := vibetype_test.account_registration_verified('b', 'b@example.com');

  INSERT INTO vibetype.upload(created_by, size_byte, storage_key, created_at) VALUES (accountA, 1, 'finished', CURRENT_TIMESTAMP - INTERVAL '2 days');
  INSERT INTO vibetype.upload(created_by, size_byte) VALUES (accountA, 10);
  INSERT INTO vibetype.upload(created_by, size_byte, created_at) VALUES (accountA, 100, CURRENT_TIMESTAMP - INTERVAL '2 days');
  INSERT INTO vibetype.upload(created_by, size_byte) VALUES (accountB, 1000);

  PERFORM vibetype_test.invoker_set(accountA);

  usageBytes := vibetype.account_upload_usage_bytes();

  IF usageBytes IS DISTINCT FROM 11 THEN
    RAISE EXCEPTION 'Test failed: account_upload_usage_bytes returned % instead of 11', usageBytes;
  END IF;
END $$;
ROLLBACK TO SAVEPOINT account_upload_usage_bytes;

SAVEPOINT account_upload_usage_bytes_anonymous;
DO $$
BEGIN
  PERFORM vibetype_test.invoker_set_anonymous();

  BEGIN
    PERFORM vibetype.account_upload_usage_bytes();
    RAISE EXCEPTION 'Test failed: anonymous user should not be able to call account_upload_usage_bytes';
  EXCEPTION
    WHEN insufficient_privilege THEN
      NULL;
  END;
END $$;
ROLLBACK TO SAVEPOINT account_upload_usage_bytes_anonymous;

ROLLBACK;
