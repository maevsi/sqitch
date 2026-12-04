BEGIN;

CREATE FUNCTION vibetype.account_upload_usage_bytes() RETURNS bigint
    LANGUAGE sql STABLE STRICT SECURITY DEFINER
    SET search_path = pg_catalog, public, pg_temp
    AS $$
  SELECT COALESCE(SUM(size_byte), 0) FROM vibetype.upload WHERE created_by = vibetype.invoker_account_id();
$$;

COMMENT ON FUNCTION vibetype.account_upload_usage_bytes() IS 'Gets the upload usage in bytes that counts against the invoking account''s quota, unfinished uploads included.';

GRANT EXECUTE ON FUNCTION vibetype.account_upload_usage_bytes() TO vibetype_account;

COMMIT;
