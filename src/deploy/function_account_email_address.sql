BEGIN;

CREATE FUNCTION vibetype.account_email_address() RETURNS text
    LANGUAGE sql STABLE STRICT SECURITY DEFINER
    SET search_path = pg_catalog, public, pg_temp
    AS $$
  SELECT email_address FROM vibetype_private.account WHERE account.id = vibetype.invoker_account_id();
$$;

COMMENT ON FUNCTION vibetype.account_email_address() IS 'Gets the email address of the invoking account, which stays private to it.';

GRANT EXECUTE ON FUNCTION vibetype.account_email_address() TO vibetype_account;

COMMIT;
