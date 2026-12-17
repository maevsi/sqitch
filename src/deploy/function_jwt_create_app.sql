BEGIN;

CREATE FUNCTION vibetype.jwt_create_app(client_id uuid, client_secret text) RETURNS vibetype.jwt
    LANGUAGE plpgsql STRICT SECURITY DEFINER
    SET search_path = pg_catalog, public, pg_temp
    AS $$
DECLARE
  _key TEXT := jwt_create_app.client_id::TEXT;
  _secret_hash TEXT;
BEGIN
  -- Known and unknown clients are limited alike, so this reveals nothing about which apps exist.
  PERFORM vibetype_private.rate_limit_assert('jwt_create_app', _key, 5, INTERVAL '1 minute', INTERVAL '15 minutes');

  SELECT app_secret.secret_hash INTO _secret_hash
  FROM vibetype_private.app_secret
  WHERE app_secret.app_id = jwt_create_app.client_id;

  -- An app without a secret hashes as well, so the time taken does not tell it apart from a wrong secret.
  IF NOT COALESCE(
    _secret_hash = public.crypt(jwt_create_app.client_secret, _secret_hash),
    public.crypt(jwt_create_app.client_secret, public.gen_salt('bf', 10)) IS NULL
  ) THEN
    PERFORM vibetype_private.rate_limit_hit('jwt_create_app', _key);
    RETURN NULL;
  END IF;

  PERFORM vibetype_private.rate_limit_clear('jwt_create_app', _key);

  -- The token is not stored in `vibetype_private.jwt`, whose subject is an account, and expires after an hour.
  RETURN ROW(
    NULL,
    EXTRACT(EPOCH FROM (date_trunc('second', CURRENT_TIMESTAMP) + INTERVAL '1 hour')),
    NULL,
    gen_random_uuid(),
    'vibetype_app',
    jwt_create_app.client_id,
    NULL,
    NULL
  )::vibetype.jwt;
END;
$$;

COMMENT ON FUNCTION vibetype.jwt_create_app(UUID, TEXT) IS E'Creates a JWT that lets an app read the guests and attendances of the events it is installed on, in exchange for its client credentials (OAuth 2.0 client credentials grant). The token expires after an hour, carries the role `vibetype_app` and has the app''s id as its subject.\n\nReturns nothing when the credentials are wrong.\n\nError codes:\n- **VTRLE** when too many attempts with wrong credentials failed recently for the client and the next one has to wait.';

GRANT EXECUTE ON FUNCTION vibetype.jwt_create_app(UUID, TEXT) TO vibetype_account, vibetype_anonymous;

COMMIT;
