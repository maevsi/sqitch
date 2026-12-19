BEGIN;

CREATE TABLE vibetype_private.app_secret (
  app_id        uuid PRIMARY KEY REFERENCES vibetype.app(id) ON DELETE CASCADE,

  secret_hash   text NOT NULL,

  created_at    timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL
);

COMMENT ON TABLE vibetype_private.app_secret IS 'The client secret of an app as a SHA-256 hash, with which the app requests access tokens.';
COMMENT ON COLUMN vibetype_private.app_secret.app_id IS 'The app the secret belongs to.';
COMMENT ON COLUMN vibetype_private.app_secret.secret_hash IS 'The SHA-256 hash of the secret in hexadecimal, which is never stored in plaintext.';
COMMENT ON COLUMN vibetype_private.app_secret.created_at IS 'When the current secret was generated.';

-- No policy and no grant, so only the functions that use the table reach it.
ALTER TABLE vibetype_private.app_secret ENABLE ROW LEVEL SECURITY;

CREATE FUNCTION vibetype.app_secret_create(app_id uuid) RETURNS text
    LANGUAGE plpgsql STRICT SECURITY DEFINER
    SET search_path = pg_catalog, public, pg_temp
    AS $$
DECLARE
  _secret TEXT;
BEGIN
  IF NOT EXISTS (
    SELECT 1
    FROM vibetype.app
    WHERE app.id = app_secret_create.app_id
      AND app.created_by = vibetype.invoker_account_id()
  ) THEN
    RAISE 'Only the creator of an app may create its secret!' USING ERRCODE = 'insufficient_privilege';
  END IF;

  _secret := encode(public.gen_random_bytes(32), 'hex');

  INSERT INTO vibetype_private.app_secret (app_id, secret_hash)
  VALUES (app_secret_create.app_id, encode(sha256(convert_to(_secret, 'UTF8')), 'hex'))
  ON CONFLICT ON CONSTRAINT app_secret_pkey DO UPDATE
  SET secret_hash = EXCLUDED.secret_hash, created_at = CURRENT_TIMESTAMP;

  RETURN _secret;
END;
$$;

COMMENT ON FUNCTION vibetype.app_secret_create(UUID) IS E'Generates the client secret of an app and returns it, which is the only time it is readable.\n\nOnly the creator of the app may call it. Calling it again replaces the secret, so the previous one stops working.';

GRANT EXECUTE ON FUNCTION vibetype.app_secret_create(UUID) TO vibetype_account;

COMMIT;
