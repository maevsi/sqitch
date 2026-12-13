BEGIN;

CREATE FUNCTION vibetype_private.account_unverified_ids() RETURNS UUID[]
    LANGUAGE sql STABLE STRICT SECURITY DEFINER
    SET search_path = pg_catalog, public, pg_temp
    AS $$
  SELECT COALESCE(array_agg(id), ARRAY[]::UUID[])
  FROM vibetype_private.account
  WHERE email_address_verification IS NOT NULL;
$$;

COMMENT ON FUNCTION vibetype_private.account_unverified_ids() IS 'Returns the ids of all accounts whose email address is not verified.';

GRANT EXECUTE ON FUNCTION vibetype_private.account_unverified_ids() TO vibetype_account, vibetype_anonymous;

-- Nobody can sign in to an unverified account, so contacts, friend requests and invitations linking it would reach no one.
ALTER POLICY account_select ON vibetype.account
USING (
  NOT EXISTS (SELECT 1 FROM unnest((SELECT vibetype_private.account_block_ids())) AS b WHERE b = account.id)
  AND account.id NOT IN (SELECT unnest(vibetype_private.account_unverified_ids()))
);

COMMIT;
