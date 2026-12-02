BEGIN;

ALTER TABLE vibetype.account ADD COLUMN is_discoverable BOOLEAN NOT NULL DEFAULT false;

COMMENT ON COLUMN vibetype.account.is_discoverable IS 'Whether signed-out visitors and search engines may find the account, through account search and the sitemap. Signed-in accounts find every account they are not blocked from regardless. Opening the account by its username works either way.';

GRANT UPDATE (is_discoverable) ON TABLE vibetype.account TO vibetype_account;

CREATE OR REPLACE FUNCTION vibetype.account_search_match(query text) RETURNS TABLE(account_id UUID, similarity REAL)
    LANGUAGE sql STABLE STRICT SECURITY DEFINER
    SET search_path = pg_catalog, public, pg_temp
    AS $$
  SELECT
    a.id,
    similarity(a.username, account_search_match.query)
  FROM vibetype.account a
  WHERE
    a.username ILIKE '%' || account_search_match.query || '%'
    -- NOT IN over an uncorrelated subquery becomes a hashed subplan evaluated once, rather than calling account_block_ids() per candidate row.
    AND a.id NOT IN (SELECT unnest(vibetype_private.account_block_ids()))
    AND (vibetype.invoker_account_id() IS NOT NULL OR a.is_discoverable);
$$;

COMMENT ON FUNCTION vibetype.account_search_match(TEXT) IS E'@behavior -*\nReturns ids of accounts with a username containing the given substring, excluding accounts blocked by or blocking the invoker and, for signed-out invokers, accounts that are not discoverable, with their trigram similarity to the query.';

COMMENT ON FUNCTION vibetype.account_search(TEXT) IS E'Returns accounts with a username containing a given substring, closest matches first. Signed out, only discoverable accounts are returned.\nOrdering is fully deterministic, so paginate through results via the GraphQL connection arguments rather than assuming a fixed result size.\nQueries under 3 characters match few trigrams and so scan a larger share of the index; keep that in mind if this backs search-as-you-type.';

GRANT EXECUTE ON FUNCTION vibetype.account_search_match(TEXT) TO vibetype_anonymous;
GRANT EXECUTE ON FUNCTION vibetype.account_search(TEXT) TO vibetype_anonymous;

COMMIT;
