BEGIN;

CREATE OR REPLACE FUNCTION vibetype.invoker_account_id() RETURNS uuid
    LANGUAGE sql STABLE
    AS $$
  SELECT NULLIF(current_setting('jwt.claims.sub', true), '')::UUID;
$$;

COMMENT ON FUNCTION vibetype.invoker_account_id() IS 'Returns the session''s account id.';

COMMIT;
