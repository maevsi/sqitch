BEGIN;

CREATE FUNCTION vibetype_private.upload_usage_bytes(account_id UUID) RETURNS bigint
    LANGUAGE sql STABLE STRICT
    AS $$
  SELECT COALESCE(SUM(size_byte), 0)
    FROM vibetype.upload
    WHERE created_by = upload_usage_bytes.account_id
      AND (storage_key IS NOT NULL OR created_at > CURRENT_TIMESTAMP - INTERVAL '1 day');
$$;

COMMENT ON FUNCTION vibetype_private.upload_usage_bytes(UUID) IS 'Sums the sizes of an account''s uploads, leaving out uploads that never finished within a day, as their files never reached the storage.';

CREATE FUNCTION vibetype.account_upload_usage_bytes() RETURNS bigint
    LANGUAGE sql STABLE STRICT SECURITY DEFINER
    SET search_path = pg_catalog, public, pg_temp
    AS $$
  SELECT vibetype_private.upload_usage_bytes(vibetype.invoker_account_id());
$$;

COMMENT ON FUNCTION vibetype.account_upload_usage_bytes() IS 'Gets the upload usage in bytes that counts against the invoking account''s quota.';

GRANT EXECUTE ON FUNCTION vibetype.account_upload_usage_bytes() TO vibetype_account;

CREATE OR REPLACE FUNCTION vibetype.trigger_upload_insert() RETURNS trigger
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path = pg_catalog, public, pg_temp
    AS $$
DECLARE
  _quota BIGINT;
BEGIN
  -- The lock makes concurrent inserts of an account wait for each other, so each one counts the uploads of the ones before it.
  SELECT upload_quota_bytes
    INTO _quota
    FROM vibetype_private.account
    WHERE id = NEW.created_by
    FOR NO KEY UPDATE;

  IF (vibetype_private.upload_usage_bytes(NEW.created_by) + NEW.size_byte) > _quota THEN
    RAISE 'Upload quota limit reached!' USING ERRCODE = 'disk_full';
  END IF;

  RETURN NEW;
END;
$$;

COMMIT;
