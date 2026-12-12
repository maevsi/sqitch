\echo test_email/constraints...

BEGIN;

-- Test inserting an address that differs from an existing one only in case (should fail)
SAVEPOINT email_insert_duplicate_case;
DO $$
BEGIN
  INSERT INTO vibetype_private.email (address, status)
  VALUES ('Test@Example.com', 'bounced');

  BEGIN
    INSERT INTO vibetype_private.email (address, status)
    VALUES ('test@example.com', 'complained');
    RAISE EXCEPTION 'Test failed (email_insert_duplicate_case): address differing only in case accepted';
  EXCEPTION
    WHEN unique_violation THEN
      NULL;
  END;
END $$;
ROLLBACK TO SAVEPOINT email_insert_duplicate_case;

-- Test upserting on the lowercased address
SAVEPOINT email_upsert_address_hash;
DO $$
BEGIN
  INSERT INTO vibetype_private.email (address, status)
  VALUES ('Test@Example.com', 'bounced');

  INSERT INTO vibetype_private.email (address, status)
  VALUES ('test@example.com', 'complained')
  ON CONFLICT (address_hash) DO UPDATE SET status = excluded.status;

  IF (SELECT count(*) FROM vibetype_private.email) <> 1 OR (SELECT status FROM vibetype_private.email) <> 'complained' THEN
    RAISE EXCEPTION 'Test failed (email_upsert_address_hash): upsert did not update the existing row';
  END IF;
END $$;
ROLLBACK TO SAVEPOINT email_upsert_address_hash;

ROLLBACK;
