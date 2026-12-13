BEGIN;

CREATE OR REPLACE FUNCTION vibetype.account_registration(birth_date date, email_address text, language text, legal_term_id uuid, password text, username text, time_zone text DEFAULT 'UTC'::text) RETURNS void
    LANGUAGE plpgsql STRICT SECURITY DEFINER
    SET search_path = pg_catalog, public, pg_temp
    AS $$
DECLARE
  _new_account_private vibetype_private.account;
  _new_account_public vibetype.account;
  _new_account_notify RECORD;
  _expired_account_id UUID;
  _invoker TEXT := current_setting('jwt.claims.sub', true);
BEGIN
  IF account_registration.birth_date > CURRENT_DATE - INTERVAL '18 years' THEN
    RAISE EXCEPTION 'The birth date must be at least 18 years in the past'
      USING ERRCODE = 'VTBDA';
  END IF;

  IF (char_length(account_registration.password) < 8) THEN
    RAISE 'Password too short!' USING ERRCODE = 'VTPLL';
  END IF;

  -- Nobody can sign in to an unverified account, so once its verification expired it would only keep its email address and username from their owners.
  FOR _expired_account_id IN
    SELECT account_private.id
    FROM vibetype_private.account account_private
    JOIN vibetype.account account_public ON account_public.id = account_private.id
    WHERE account_private.email_address_verification IS NOT NULL
      AND account_private.email_address_verification_valid_until < CURRENT_TIMESTAMP
      AND (
        lower(account_private.email_address) = lower(account_registration.email_address)
        OR lower(account_public.username) = lower(account_registration.username)
      )
  LOOP
    -- Deletes as `account_delete` does, invoked as the expired account, as the contact trigger refuses to unlink other accounts' contacts from it without an invoker.
    PERFORM set_config('jwt.claims.sub', _expired_account_id::TEXT, true);
    DELETE FROM vibetype.contact WHERE created_by = _expired_account_id AND account_id = _expired_account_id;
    DELETE FROM vibetype.contact WHERE account_id = _expired_account_id AND email_addresses IS NULL AND phone_number IS NULL;
    DELETE FROM vibetype_private.account WHERE account.id = _expired_account_id;
    PERFORM set_config('jwt.claims.sub', COALESCE(_invoker, ''), true);
  END LOOP;

  IF (EXISTS (SELECT 1 FROM vibetype.account WHERE lower(account.username) = lower(account_registration.username))) THEN
    RAISE 'An account with this username already exists!' USING ERRCODE = 'VTAUV';
  END IF;

  IF (EXISTS (SELECT 1 FROM vibetype_private.account WHERE lower(account.email_address) = lower(account_registration.email_address))) THEN
    PERFORM public.crypt(account_registration.password, public.gen_salt('bf', 10)); -- the same work as for a new account
    RETURN; -- silent fail as we cannot return meta information about users' email addresses
  END IF;

  INSERT INTO vibetype_private.account(birth_date, email_address, guest_claims, password_hash, last_activity) VALUES
    (account_registration.birth_date, account_registration.email_address, NULLIF(vibetype.guest_claim_array(), ARRAY[]::UUID[]), public.crypt(account_registration.password, public.gen_salt('bf', 10)), CURRENT_TIMESTAMP)
    RETURNING * INTO _new_account_private;

  INSERT INTO vibetype.account(id, username) VALUES
    (_new_account_private.id, account_registration.username)
    RETURNING * INTO _new_account_public;

  SELECT
    _new_account_public.username,
    _new_account_private.email_address,
    _new_account_private.email_address_verification,
    _new_account_private.email_address_verification_valid_until
  INTO _new_account_notify;

  INSERT INTO vibetype.legal_term_acceptance(account_id, legal_term_id) VALUES
    (_new_account_private.id, account_registration.legal_term_id);

  INSERT INTO vibetype.contact(account_id, created_by, language) VALUES
    (_new_account_private.id, _new_account_private.id, CASE WHEN account_registration.language IN ('de', 'en') THEN account_registration.language::vibetype.language END);

  INSERT INTO vibetype_private.notification (channel, payload) VALUES (
    'account_registration',
    jsonb_pretty(jsonb_build_object(
      'account', row_to_json(_new_account_notify),
      'template', jsonb_build_object('language', account_registration.language, 'time_zone', account_registration.time_zone)
    ))
  );

  -- not possible to return data here as this would make the silent return above for email address duplicates distinguishable from a successful registration
END;
$$;

COMMENT ON FUNCTION vibetype.account_registration(DATE, TEXT, TEXT, UUID, TEXT, TEXT, TEXT) IS E'@turnstileProtected\nCreates a contact and registers an account referencing it.\n\nAn unverified account whose email address verification expired is replaced when its email address or username is registered again.\n\nError codes:\n- **VTBDA** when the birth date is not at least 18 years old.\n- **VTPLL** when the password length does not reach its minimum.\n- **VTAUV** when an account with the given username already exists.';

COMMIT;
