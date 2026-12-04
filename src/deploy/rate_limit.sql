BEGIN;

CREATE TABLE vibetype_private.rate_limit (
  action  TEXT NOT NULL,
  key     TEXT NOT NULL,
  count   INTEGER NOT NULL DEFAULT 1,
  last_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (action, key)
);

COMMENT ON TABLE vibetype_private.rate_limit IS 'Attempts per action and key, e.g. failed sign-ins per account or password reset requests per email address, that rate limit further attempts.';
COMMENT ON COLUMN vibetype_private.rate_limit.action IS 'The rate limited action, e.g. `jwt_create`.';
COMMENT ON COLUMN vibetype_private.rate_limit.key IS 'The subject of the limit, e.g. an account''s id, or for an identifier the hex-encoded SHA-256 hash of its lowercased form.';
COMMENT ON COLUMN vibetype_private.rate_limit.count IS 'The number of counted attempts since the counter was last cleared.';
COMMENT ON COLUMN vibetype_private.rate_limit.last_at IS 'The timestamp of the latest counted attempt.';

CREATE INDEX idx_rate_limit_last_at ON vibetype_private.rate_limit USING btree (last_at);

COMMENT ON INDEX vibetype_private.idx_rate_limit_last_at IS 'Speeds up deleting expired rows.';

ALTER TABLE vibetype_private.rate_limit ENABLE ROW LEVEL SECURITY;

\set role_service_grafana_username `cat /run/secrets/postgres-role-service-grafana-username`
GRANT SELECT ON TABLE vibetype_private.rate_limit TO :role_service_grafana_username;

-- Without a policy, row level security would hide every row from the alerts that read this table.
CREATE POLICY rate_limit_select_grafana ON vibetype_private.rate_limit FOR SELECT TO :role_service_grafana_username USING (true);

CREATE FUNCTION vibetype_private.rate_limit_key(identifier TEXT) RETURNS TEXT
    LANGUAGE sql IMMUTABLE STRICT
    AS $$
  -- Identifiers are keyed by a hash, so no plaintext of them is stored.
  SELECT encode(sha256(convert_to(lower(rate_limit_key.identifier), 'UTF8')), 'hex');
$$;

COMMENT ON FUNCTION vibetype_private.rate_limit_key(TEXT) IS 'Returns the hex-encoded SHA-256 hash of an identifier''s lowercased form, to be used as rate limit key.';

CREATE FUNCTION vibetype_private.rate_limit_assert(action TEXT, key TEXT, threshold INTEGER, wait_base INTERVAL, wait_max INTERVAL) RETURNS VOID
    LANGUAGE plpgsql STRICT
    AS $$
BEGIN
  DELETE FROM vibetype_private.rate_limit
  WHERE last_at < CURRENT_TIMESTAMP - INTERVAL '1 day';

  IF EXISTS (
    SELECT 1
    FROM vibetype_private.rate_limit
    WHERE rate_limit.action = rate_limit_assert.action
      AND rate_limit.key = rate_limit_assert.key
      AND rate_limit.count >= rate_limit_assert.threshold
      AND CURRENT_TIMESTAMP < rate_limit.last_at + least(rate_limit_assert.wait_base * 2 ^ least(rate_limit.count - rate_limit_assert.threshold, 10), rate_limit_assert.wait_max)
  ) THEN
    RAISE 'Too many attempts, try again later!' USING ERRCODE = 'VTRLE';
  END IF;
END;
$$;

COMMENT ON FUNCTION vibetype_private.rate_limit_assert(TEXT, TEXT, INTEGER, INTERVAL, INTERVAL) IS 'Deletes rows older than a day and raises `VTRLE` when the key has reached the threshold and its wait, which doubles with each further attempt up to the maximum, has not passed yet.';

CREATE FUNCTION vibetype_private.rate_limit_hit(action TEXT, key TEXT) RETURNS VOID
    LANGUAGE sql STRICT
    AS $$
  INSERT INTO vibetype_private.rate_limit (action, key)
  VALUES (rate_limit_hit.action, rate_limit_hit.key)
  ON CONFLICT (action, key) DO UPDATE
  SET count = rate_limit.count + 1, last_at = CURRENT_TIMESTAMP;
$$;

COMMENT ON FUNCTION vibetype_private.rate_limit_hit(TEXT, TEXT) IS 'Counts an attempt for the key.';

CREATE FUNCTION vibetype_private.rate_limit_clear(action TEXT, key TEXT) RETURNS VOID
    LANGUAGE sql STRICT
    AS $$
  DELETE FROM vibetype_private.rate_limit
  WHERE rate_limit.action = rate_limit_clear.action
    AND rate_limit.key = rate_limit_clear.key;
$$;

COMMENT ON FUNCTION vibetype_private.rate_limit_clear(TEXT, TEXT) IS 'Resets the counter of the key.';

REVOKE EXECUTE ON FUNCTION vibetype_private.rate_limit_key(TEXT) FROM PUBLIC;
REVOKE EXECUTE ON FUNCTION vibetype_private.rate_limit_assert(TEXT, TEXT, INTEGER, INTERVAL, INTERVAL) FROM PUBLIC;
REVOKE EXECUTE ON FUNCTION vibetype_private.rate_limit_hit(TEXT, TEXT) FROM PUBLIC;
REVOKE EXECUTE ON FUNCTION vibetype_private.rate_limit_clear(TEXT, TEXT) FROM PUBLIC;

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

  -- Known and unknown identifiers are limited alike, so this reveals nothing about account existence.
  _key := COALESCE(_account_id::TEXT, vibetype_private.rate_limit_key(jwt_create.username));

  PERFORM vibetype_private.rate_limit_assert('jwt_create', _key, 5, INTERVAL '1 minute', INTERVAL '15 minutes');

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
    PERFORM vibetype_private.rate_limit_hit('jwt_create', _key);
  ELSE
    PERFORM vibetype_private.rate_limit_clear('jwt_create', _key);
  END IF;

  RETURN _result.token;
END;
$$;

COMMENT ON FUNCTION vibetype.jwt_create(TEXT, TEXT) IS E'@turnstileProtected\nCreates a JWT token that will securely identify an account and give it certain permissions.\n\nError codes:\n- **VTAEV** when the password is correct but the email address has not been verified yet.\n- **VTRLE** when too many sign-in attempts failed recently and the next one has to wait.';

CREATE OR REPLACE FUNCTION vibetype.account_password_reset_request(email_address text, language text, time_zone text DEFAULT 'UTC') RETURNS void
    LANGUAGE plpgsql STRICT SECURITY DEFINER
    SET search_path = pg_catalog, public, pg_temp
    AS $$
DECLARE
  _key TEXT := vibetype_private.rate_limit_key(account_password_reset_request.email_address);
BEGIN
  PERFORM vibetype_private.rate_limit_assert('account_password_reset_request', _key, 3, INTERVAL '15 minutes', INTERVAL '15 minutes');

  -- Every request counts, for known and unknown addresses alike, so this reveals nothing about account existence.
  PERFORM vibetype_private.rate_limit_hit('account_password_reset_request', _key);

  WITH updated AS (
    UPDATE vibetype_private.account
    SET password_reset_verification = gen_random_uuid()
    WHERE lower(account.email_address) = lower(account_password_reset_request.email_address)
    RETURNING account.id, account.email_address, account.password_reset_verification, account.password_reset_verification_valid_until
  )
  INSERT INTO vibetype_private.notification (channel, payload)
  SELECT
    'account_password_reset_request',
    jsonb_pretty(jsonb_build_object(
    'account', jsonb_build_object(
      'username', a.username,
      'email_address', u.email_address,
      'password_reset_verification', u.password_reset_verification,
      'password_reset_verification_valid_until', u.password_reset_verification_valid_until
    ),
    'template', jsonb_build_object('language', account_password_reset_request.language, 'time_zone', account_password_reset_request.time_zone)
    ))
  FROM updated u
  JOIN vibetype.account a ON a.id = u.id;
END;
$$;

COMMENT ON FUNCTION vibetype.account_password_reset_request(TEXT, TEXT, TEXT) IS E'@turnstileProtected\nSets a new password reset verification code for an account.\n\nError codes:\n- **VTRLE** when too many password resets were requested for the email address recently and the next one has to wait.';

COMMIT;
