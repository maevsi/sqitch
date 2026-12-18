BEGIN;

-- An app token carries the app's id as `sub`, which is no account id.
CREATE OR REPLACE FUNCTION vibetype.invoker_account_id() RETURNS uuid
    LANGUAGE sql STABLE
    AS $$
  SELECT CASE
    WHEN current_setting('jwt.claims.role', true) = 'vibetype_app' THEN NULL
    ELSE NULLIF(current_setting('jwt.claims.sub', true), '')::UUID
  END;
$$;

COMMENT ON FUNCTION vibetype.invoker_account_id() IS 'Returns the session''s account id, or NULL for an app token.';

COMMIT;
