BEGIN;

-- The secret is 256 random bits, so neither a slow hash nor a rate limit would add anything against guessing it, while a limit per client id would let anyone who knows that public id lock the app out.
CREATE FUNCTION vibetype.jwt_create_app(client_id uuid, client_secret text) RETURNS vibetype.jwt
    LANGUAGE sql STRICT SECURITY DEFINER
    SET search_path = pg_catalog, public, pg_temp
    AS $$
  -- The token is not stored in `vibetype_private.jwt`, whose subject is an account, and expires after an hour.
  SELECT ROW(
    NULL,
    EXTRACT(EPOCH FROM (date_trunc('second', CURRENT_TIMESTAMP) + INTERVAL '1 hour')),
    NULL,
    gen_random_uuid(),
    'vibetype_app',
    app_secret.app_id,
    NULL,
    NULL
  )::vibetype.jwt
  FROM vibetype_private.app_secret
  WHERE app_secret.app_id = jwt_create_app.client_id
    AND app_secret.secret_hash = encode(sha256(convert_to(jwt_create_app.client_secret, 'UTF8')), 'hex');
$$;

COMMENT ON FUNCTION vibetype.jwt_create_app(UUID, TEXT) IS E'Creates a JWT that lets an app read the guests and attendances of the events it is installed on, in exchange for its client credentials (OAuth 2.0 client credentials grant). The token expires after an hour, carries the role `vibetype_app` and has the app''s id as its subject.\n\nReturns nothing when the credentials are wrong.';

GRANT EXECUTE ON FUNCTION vibetype.jwt_create_app(UUID, TEXT) TO vibetype_account, vibetype_anonymous;

COMMIT;
