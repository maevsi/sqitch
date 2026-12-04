\echo test_upload_quota...

BEGIN;

-- An upload that would exceed the quota of its account is rejected, one that fills it exactly is not.
SAVEPOINT quota;
DO $$
DECLARE
  _account_id UUID;
BEGIN
  _account_id := vibetype_test.account_registration_verified('username', 'email@example.com');

  UPDATE vibetype_private.account SET upload_quota_bytes = 10 WHERE id = _account_id;

  INSERT INTO vibetype.upload(created_by, size_byte) VALUES (_account_id, 6);
  INSERT INTO vibetype.upload(created_by, size_byte) VALUES (_account_id, 4);

  BEGIN
    INSERT INTO vibetype.upload(created_by, size_byte) VALUES (_account_id, 1);
    RAISE EXCEPTION 'Test failed: an upload beyond the quota was accepted';
  EXCEPTION
    WHEN disk_full THEN
      NULL;
  END;
END $$;
ROLLBACK TO SAVEPOINT quota;

-- An unfinished upload keeps counting against the quota however old it is, until its row is deleted.
SAVEPOINT quota_unfinished;
DO $$
DECLARE
  _account_id UUID;
BEGIN
  _account_id := vibetype_test.account_registration_verified('username', 'email@example.com');

  UPDATE vibetype_private.account SET upload_quota_bytes = 10 WHERE id = _account_id;

  INSERT INTO vibetype.upload(created_by, size_byte, created_at) VALUES (_account_id, 10, CURRENT_TIMESTAMP - INTERVAL '2 days');

  BEGIN
    INSERT INTO vibetype.upload(created_by, size_byte) VALUES (_account_id, 1);
    RAISE EXCEPTION 'Test failed: an old unfinished upload was not counted against the quota';
  EXCEPTION
    WHEN disk_full THEN
      NULL;
  END;

  DELETE FROM vibetype.upload WHERE created_by = _account_id;
  INSERT INTO vibetype.upload(created_by, size_byte) VALUES (_account_id, 10);
END $$;
ROLLBACK TO SAVEPOINT quota_unfinished;

ROLLBACK;
