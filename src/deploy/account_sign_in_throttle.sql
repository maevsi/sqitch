BEGIN;

CREATE TABLE vibetype_private.sign_in_failure (
  key             TEXT PRIMARY KEY,
  count           INTEGER NOT NULL DEFAULT 1,
  last_failure_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT CURRENT_TIMESTAMP
);

COMMENT ON TABLE vibetype_private.sign_in_failure IS 'Failed sign-in attempts per account, or per unknown identifier, that throttle further attempts.';
COMMENT ON COLUMN vibetype_private.sign_in_failure.key IS 'The account''s id, or for an unknown identifier the hex-encoded SHA-256 hash of its lowercased form.';
COMMENT ON COLUMN vibetype_private.sign_in_failure.count IS 'The number of failed sign-in attempts since the counter was last reset.';
COMMENT ON COLUMN vibetype_private.sign_in_failure.last_failure_at IS 'The timestamp of the latest failed sign-in attempt.';

CREATE INDEX idx_sign_in_failure_last_failure_at ON vibetype_private.sign_in_failure USING btree (last_failure_at);

COMMENT ON INDEX vibetype_private.idx_sign_in_failure_last_failure_at IS 'Speeds up deleting expired failures.';

ALTER TABLE vibetype_private.sign_in_failure ENABLE ROW LEVEL SECURITY;

\set role_service_grafana_username `cat /run/secrets/postgres-role-service-grafana-username`
GRANT SELECT ON TABLE vibetype_private.sign_in_failure TO :role_service_grafana_username;

CREATE OR REPLACE FUNCTION vibetype.jwt_create(username text, password text) RETURNS vibetype.jwt
    LANGUAGE plpgsql STRICT SECURITY DEFINER
    SET search_path = pg_catalog, public, pg_temp
    AS $$
DECLARE
  _account_id UUID;
  _key TEXT;
  _result RECORD;
BEGIN
  _account_id := CASE
    WHEN position('@' IN jwt_create.username) = 0 THEN
      (SELECT account.id FROM vibetype.account WHERE lower(account.username) = lower(jwt_create.username))
    ELSE
      (SELECT id FROM vibetype_private.account WHERE lower(email_address) = lower(jwt_create.username))
  END;

  -- Unknown identifiers are keyed by a hash, so no plaintext of them is stored.
  _key := COALESCE(_account_id::TEXT, encode(sha256(convert_to(lower(jwt_create.username), 'UTF8')), 'hex'));

  DELETE FROM vibetype_private.sign_in_failure
  WHERE last_failure_at < CURRENT_TIMESTAMP - INTERVAL '1 day';

  -- Known and unknown identifiers are throttled alike, so this reveals nothing about account existence.
  IF EXISTS (
    SELECT 1
    FROM vibetype_private.sign_in_failure
    WHERE key = _key
      AND count >= 5
      AND CURRENT_TIMESTAMP < last_failure_at + least(INTERVAL '1 minute' * 2 ^ least(count - 5, 10), INTERVAL '15 minutes')
  ) THEN
    RAISE 'Too many failed sign-in attempts, try again later!' USING ERRCODE = 'VTSIT';
  END IF;

  WITH
  _current_time AS (
    SELECT date_trunc('second', CURRENT_TIMESTAMP) AS now
  ),
  _expiry_duration AS (
    SELECT COALESCE(current_setting('vibetype.jwt_expiry_duration', true), '1 day')::INTERVAL AS duration
  ),
  _account_lookup AS (
    SELECT _account_id AS id
  ),
  _account_validation AS MATERIALIZED (
    SELECT
      account_lookup.id,
      public_account.username,
      private_account.email_address_verification IS NOT NULL AS email_not_verified,
      -- An unknown account hashes as well, so the time taken does not tell it apart from a wrong password.
      COALESCE(
        private_account.password_hash = public.crypt(jwt_create.password, private_account.password_hash),
        public.crypt(jwt_create.password, public.gen_salt('bf', 10)) IS NULL
      ) AS password_valid
    FROM _account_lookup account_lookup
    LEFT JOIN vibetype.account public_account ON public_account.id = account_lookup.id
    LEFT JOIN vibetype_private.account private_account ON private_account.id = account_lookup.id
  ),
  _authenticated_account AS (
    SELECT account_validation.id, account_validation.username
    FROM _account_validation account_validation
    WHERE id IS NOT NULL
      AND password_valid = true
      AND email_not_verified = false
  ),
  _account_activity_update AS (
    UPDATE vibetype_private.account
    SET
      last_activity = DEFAULT,
      -- A hash with a lower work factor is replaced on sign-in, the only time the password is known.
      password_hash = CASE
        WHEN account.password_hash LIKE '$2a$10$%' THEN account.password_hash
        ELSE public.crypt(jwt_create.password, public.gen_salt('bf', 10))
      END,
      password_reset_verification = NULL
    WHERE id = (SELECT id FROM _authenticated_account)
    RETURNING id
  ),
  _jwt_expired_delete AS (
    DELETE FROM vibetype_private.jwt
    USING _current_time
    WHERE jwt.subject = (SELECT id FROM _authenticated_account)
      AND jwt.expiry < _current_time.now
  ),
  _jwt_token AS (
    SELECT
      ROW(
        NULL,
        EXTRACT(EPOCH FROM (_current_time.now + _expiry_duration.duration)),
        NULL,
        gen_random_uuid(),
        'vibetype_account',
        authenticated_account.id,
        authenticated_account.username,
        (SELECT contact.language FROM vibetype.contact WHERE contact.created_by = authenticated_account.id AND contact.account_id = authenticated_account.id)
      )::vibetype.jwt AS token
    FROM _authenticated_account authenticated_account, _current_time, _expiry_duration
    WHERE EXISTS (SELECT 1 FROM _account_activity_update)
  ),
  _guest_claim_contact_link AS (
    SELECT vibetype_private.guest_claim_contact_link(authenticated_account.id, vibetype.guest_claim_array())
    FROM _authenticated_account authenticated_account
    WHERE EXISTS (SELECT 1 FROM _account_activity_update)
  ),
  _jwt_insert AS (
    INSERT INTO vibetype_private.jwt (id, token)
    SELECT (token).jti, token
    FROM _jwt_token
    RETURNING token
  )
  SELECT
    (SELECT token FROM _jwt_insert, _guest_claim_contact_link) AS token,
    -- Only reached with the correct password, so the unverified state is not revealed to anyone else.
    COALESCE((SELECT password_valid AND email_not_verified FROM _account_validation WHERE id IS NOT NULL), false) AS unverified
  INTO _result;

  IF _result.unverified THEN
    RAISE 'The email address has not been verified yet!' USING ERRCODE = 'VTAEV';
  END IF;

  IF _result.token IS NULL THEN
    INSERT INTO vibetype_private.sign_in_failure (key)
    VALUES (_key)
    ON CONFLICT (key) DO UPDATE
    SET count = sign_in_failure.count + 1, last_failure_at = CURRENT_TIMESTAMP;
  ELSE
    DELETE FROM vibetype_private.sign_in_failure WHERE key = _key;
  END IF;

  RETURN _result.token;
END;
$$;

COMMENT ON FUNCTION vibetype.jwt_create(TEXT, TEXT) IS E'@turnstileProtected\nCreates a JWT token that will securely identify an account and give it certain permissions.\n\nError codes:\n- **VTAEV** when the password is correct but the email address has not been verified yet.\n- **VTSIT** when too many sign-in attempts failed recently and the next one has to wait.';

COMMIT;
