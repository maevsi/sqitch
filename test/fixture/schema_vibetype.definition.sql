--
-- PostgreSQL database dump
--

\restrict restrictkey


SET statement_timeout = 0;
SET lock_timeout = 0;
SET idle_in_transaction_session_timeout = 0;
SET transaction_timeout = 0;
SET client_encoding = 'UTF8';
SET standard_conforming_strings = on;
SELECT pg_catalog.set_config('search_path', '', false);
SET check_function_bodies = false;
SET xmloption = content;
SET client_min_messages = warning;
SET row_security = off;

--
-- Name: vibetype; Type: SCHEMA; Schema: -; Owner: ci
--

CREATE SCHEMA vibetype;


ALTER SCHEMA vibetype OWNER TO ci;

--
-- Name: SCHEMA vibetype; Type: COMMENT; Schema: -; Owner: ci
--

COMMENT ON SCHEMA vibetype IS 'Is used by PostGraphile.';


--
-- Name: vibetype_private; Type: SCHEMA; Schema: -; Owner: ci
--

CREATE SCHEMA vibetype_private;


ALTER SCHEMA vibetype_private OWNER TO ci;

--
-- Name: SCHEMA vibetype_private; Type: COMMENT; Schema: -; Owner: ci
--

COMMENT ON SCHEMA vibetype_private IS 'Contains account information and is not used by PostGraphile.';


--
-- Name: achievement_type; Type: TYPE; Schema: vibetype; Owner: ci
--

CREATE TYPE vibetype.achievement_type AS ENUM (
    'early_bird',
    'meet_the_team'
);


ALTER TYPE vibetype.achievement_type OWNER TO ci;

--
-- Name: TYPE achievement_type; Type: COMMENT; Schema: vibetype; Owner: ci
--

COMMENT ON TYPE vibetype.achievement_type IS 'Achievements that can be unlocked by users.';


--
-- Name: attendance_guest; Type: TYPE; Schema: vibetype; Owner: ci
--

CREATE TYPE vibetype.attendance_guest AS (
	first_name text,
	account_id uuid,
	username text
);


ALTER TYPE vibetype.attendance_guest OWNER TO ci;

--
-- Name: TYPE attendance_guest; Type: COMMENT; Schema: vibetype; Owner: ci
--

COMMENT ON TYPE vibetype.attendance_guest IS 'The public part of the guest behind an attendance: the first name of the guest''s contact and the guest''s account, if any.';


--
-- Name: email_address; Type: DOMAIN; Schema: vibetype; Owner: ci
--

CREATE DOMAIN vibetype.email_address AS text NOT NULL
	CONSTRAINT email_address_check CHECK ((char_length(VALUE) <= 254));


ALTER DOMAIN vibetype.email_address OWNER TO ci;

--
-- Name: DOMAIN email_address; Type: COMMENT; Schema: vibetype; Owner: ci
--

COMMENT ON DOMAIN vibetype.email_address IS 'An email address. Must not exceed 254 characters (RFC 5321).';


--
-- Name: event_size; Type: TYPE; Schema: vibetype; Owner: ci
--

CREATE TYPE vibetype.event_size AS ENUM (
    'small',
    'medium',
    'large',
    'huge'
);


ALTER TYPE vibetype.event_size OWNER TO ci;

--
-- Name: TYPE event_size; Type: COMMENT; Schema: vibetype; Owner: ci
--

COMMENT ON TYPE vibetype.event_size IS 'Possible event sizes: small, medium, large, huge.';


--
-- Name: event_visibility; Type: TYPE; Schema: vibetype; Owner: ci
--

CREATE TYPE vibetype.event_visibility AS ENUM (
    'public',
    'private'
);


ALTER TYPE vibetype.event_visibility OWNER TO ci;

--
-- Name: TYPE event_visibility; Type: COMMENT; Schema: vibetype; Owner: ci
--

COMMENT ON TYPE vibetype.event_visibility IS 'Possible visibilities of events and event groups: public and private.';


--
-- Name: friendship_status; Type: TYPE; Schema: vibetype; Owner: ci
--

CREATE TYPE vibetype.friendship_status AS ENUM (
    'accepted',
    'requested'
);


ALTER TYPE vibetype.friendship_status OWNER TO ci;

--
-- Name: TYPE friendship_status; Type: COMMENT; Schema: vibetype; Owner: ci
--

COMMENT ON TYPE vibetype.friendship_status IS 'Possible status values of a friend relation.
There is no status `rejected` because friendship records will be deleted when a friendship request is rejected.';


--
-- Name: invitation_feedback; Type: TYPE; Schema: vibetype; Owner: ci
--

CREATE TYPE vibetype.invitation_feedback AS ENUM (
    'accepted',
    'canceled'
);


ALTER TYPE vibetype.invitation_feedback OWNER TO ci;

--
-- Name: TYPE invitation_feedback; Type: COMMENT; Schema: vibetype; Owner: ci
--

COMMENT ON TYPE vibetype.invitation_feedback IS 'Possible answers to an invitation: accepted, canceled.';


--
-- Name: language; Type: TYPE; Schema: vibetype; Owner: ci
--

CREATE TYPE vibetype.language AS ENUM (
    'de',
    'en'
);


ALTER TYPE vibetype.language OWNER TO ci;

--
-- Name: TYPE language; Type: COMMENT; Schema: vibetype; Owner: ci
--

COMMENT ON TYPE vibetype.language IS 'Supported ISO 639 language codes.';


--
-- Name: jwt; Type: TYPE; Schema: vibetype; Owner: ci
--

CREATE TYPE vibetype.jwt AS (
	attendances uuid[],
	exp bigint,
	guests uuid[],
	jti uuid,
	role text,
	sub uuid,
	username text,
	language vibetype.language
);


ALTER TYPE vibetype.jwt OWNER TO ci;

--
-- Name: social_network; Type: TYPE; Schema: vibetype; Owner: ci
--

CREATE TYPE vibetype.social_network AS ENUM (
    'facebook',
    'instagram',
    'tiktok',
    'x'
);


ALTER TYPE vibetype.social_network OWNER TO ci;

--
-- Name: TYPE social_network; Type: COMMENT; Schema: vibetype; Owner: ci
--

COMMENT ON TYPE vibetype.social_network IS 'Social networks.';


--
-- Name: email_status; Type: TYPE; Schema: vibetype_private; Owner: ci
--

CREATE TYPE vibetype_private.email_status AS ENUM (
    'active',
    'bounced',
    'complained',
    'unsubscribed'
);


ALTER TYPE vibetype_private.email_status OWNER TO ci;

--
-- Name: TYPE email_status; Type: COMMENT; Schema: vibetype_private; Owner: ci
--

COMMENT ON TYPE vibetype_private.email_status IS 'Email deliverability statuses: active, bounced, complained, or unsubscribed.';


--
-- Name: account_block_accounts(); Type: FUNCTION; Schema: vibetype; Owner: ci
--

CREATE FUNCTION vibetype.account_block_accounts() RETURNS TABLE(id uuid, username text, storage_key text)
    LANGUAGE sql STABLE STRICT SECURITY DEFINER
    SET search_path TO 'pg_catalog', 'public', 'pg_temp'
    AS $$
  SELECT a.id, a.username, u.storage_key
  FROM vibetype.account AS a
    JOIN vibetype.account_block AS b ON a.id = b.blocked_account_id
    LEFT JOIN vibetype.profile_picture AS p ON a.id = p.account_id
    LEFT JOIN vibetype.upload AS u ON p.upload_id = u.id
  WHERE b.created_by = vibetype.invoker_account_id()
$$;


ALTER FUNCTION vibetype.account_block_accounts() OWNER TO ci;

--
-- Name: FUNCTION account_block_accounts(); Type: COMMENT; Schema: vibetype; Owner: ci
--

COMMENT ON FUNCTION vibetype.account_block_accounts() IS 'Returns the id, username, and storage key of the profile picture, if it exists, of all accounts blocked by the invoker account.';


--
-- Name: account_delete(text); Type: FUNCTION; Schema: vibetype; Owner: ci
--

CREATE FUNCTION vibetype.account_delete(password text) RETURNS void
    LANGUAGE plpgsql STRICT SECURITY DEFINER
    SET search_path TO 'pg_catalog', 'public', 'pg_temp'
    AS $$
DECLARE
  _current_account_id UUID;
BEGIN
  _current_account_id := current_setting('jwt.claims.sub')::UUID;

  IF (EXISTS (SELECT 1 FROM vibetype_private.account WHERE account.id = _current_account_id AND account.password_hash = public.crypt(account_delete.password, account.password_hash))) THEN
    DELETE FROM vibetype.contact WHERE created_by = _current_account_id AND account_id = _current_account_id; -- needed because the ON DELETE SET NULL FK action on contact.account_id fires a BEFORE UPDATE trigger that blocks nullifying the own contact while the deleting account's JWT claims are still active in the same transaction
    DELETE FROM vibetype.contact WHERE account_id = _current_account_id AND email_addresses IS NULL AND phone_number IS NULL; -- contacts with no email or phone fallback would violate contact_identity_check once ON DELETE SET NULL nullifies account_id
    DELETE FROM vibetype_private.account WHERE account.id = _current_account_id;
  ELSE
    RAISE 'Account with given password not found!' USING ERRCODE = 'invalid_password';
  END IF;
END;
$$;


ALTER FUNCTION vibetype.account_delete(password text) OWNER TO ci;

--
-- Name: FUNCTION account_delete(password text); Type: COMMENT; Schema: vibetype; Owner: ci
--

COMMENT ON FUNCTION vibetype.account_delete(password text) IS 'Allows to delete an account.

Error codes:
- **28P01** when the password is invalid.

Deleting an account that organizes many events can take several seconds.';


--
-- Name: account_email_address(); Type: FUNCTION; Schema: vibetype; Owner: ci
--

CREATE FUNCTION vibetype.account_email_address() RETURNS text
    LANGUAGE sql STABLE STRICT SECURITY DEFINER
    SET search_path TO 'pg_catalog', 'public', 'pg_temp'
    AS $$
  SELECT email_address FROM vibetype_private.account WHERE account.id = vibetype.invoker_account_id();
$$;


ALTER FUNCTION vibetype.account_email_address() OWNER TO ci;

--
-- Name: FUNCTION account_email_address(); Type: COMMENT; Schema: vibetype; Owner: ci
--

COMMENT ON FUNCTION vibetype.account_email_address() IS 'Gets the email address of the invoking account, which stays private to it.';


--
-- Name: account_email_address_verification(uuid); Type: FUNCTION; Schema: vibetype; Owner: ci
--

CREATE FUNCTION vibetype.account_email_address_verification(code uuid) RETURNS void
    LANGUAGE plpgsql STRICT SECURITY DEFINER
    SET search_path TO 'pg_catalog', 'public', 'pg_temp'
    AS $$
DECLARE
  _account vibetype_private.account;
BEGIN
  SELECT *
    FROM vibetype_private.account
    INTO _account
    WHERE account.email_address_verification = account_email_address_verification.code;

  IF (_account IS NULL) THEN
    RAISE 'Unknown verification code!' USING ERRCODE = 'no_data_found';
  END IF;

  IF (_account.email_address_verification_valid_until < CURRENT_TIMESTAMP) THEN
    RAISE 'Verification code expired!' USING ERRCODE = 'object_not_in_prerequisite_state';
  END IF;

  UPDATE vibetype_private.account
    SET
      email_address_verification = NULL,
      guest_claims = NULL
    WHERE email_address_verification = account_email_address_verification.code;

  IF (_account.guest_claims IS NOT NULL) THEN
    PERFORM vibetype_private.guest_claim_contact_link(_account.id, _account.guest_claims);
  END IF;
END;
$$;


ALTER FUNCTION vibetype.account_email_address_verification(code uuid) OWNER TO ci;

--
-- Name: FUNCTION account_email_address_verification(code uuid); Type: COMMENT; Schema: vibetype; Owner: ci
--

COMMENT ON FUNCTION vibetype.account_email_address_verification(code uuid) IS 'Sets the account''s email address verification code to `NULL` for which the email address verification code equals the one passed and is up to date.\n\nError codes:\n- **P0002** when the verification code is unknown.\n- **55000** when the verification code has expired.';


--
-- Name: account_password_change(text, text); Type: FUNCTION; Schema: vibetype; Owner: ci
--

CREATE FUNCTION vibetype.account_password_change(password_current text, password_new text) RETURNS void
    LANGUAGE plpgsql STRICT SECURITY DEFINER
    SET search_path TO 'pg_catalog', 'public', 'pg_temp'
    AS $$
DECLARE
  _current_account_id UUID;
BEGIN
  IF (char_length(account_password_change.password_new) < 8) THEN
      RAISE 'New password too short!' USING ERRCODE = 'invalid_parameter_value';
  END IF;

  _current_account_id := current_setting('jwt.claims.sub')::UUID;

  IF (EXISTS (SELECT 1 FROM vibetype_private.account WHERE account.id = _current_account_id AND account.password_hash = public.crypt(account_password_change.password_current, account.password_hash))) THEN
    UPDATE vibetype_private.account SET password_hash = public.crypt(account_password_change.password_new, public.gen_salt('bf', 10)) WHERE account.id = _current_account_id;
    DELETE FROM vibetype_private.jwt
      WHERE subject = _current_account_id
        AND id IS DISTINCT FROM NULLIF(current_setting('jwt.claims.jti', true), '')::UUID;
  ELSE
    RAISE 'Account with given password not found!' USING ERRCODE = 'invalid_password';
  END IF;
END;
$$;


ALTER FUNCTION vibetype.account_password_change(password_current text, password_new text) OWNER TO ci;

--
-- Name: FUNCTION account_password_change(password_current text, password_new text); Type: COMMENT; Schema: vibetype; Owner: ci
--

COMMENT ON FUNCTION vibetype.account_password_change(password_current text, password_new text) IS 'Allows to change an account''s password.\n\nError codes:\n- **22023** when the new password is too short.\n- **28P01** when an account with the given password is not found.';


--
-- Name: account_password_reset(uuid, text); Type: FUNCTION; Schema: vibetype; Owner: ci
--

CREATE FUNCTION vibetype.account_password_reset(code uuid, password text) RETURNS void
    LANGUAGE plpgsql STRICT SECURITY DEFINER
    SET search_path TO 'pg_catalog', 'public', 'pg_temp'
    AS $$
DECLARE
  _account vibetype_private.account;
BEGIN
  IF (char_length(account_password_reset.password) < 8) THEN
    RAISE 'Password too short!' USING ERRCODE = 'invalid_parameter_value';
  END IF;

  SELECT *
    FROM vibetype_private.account
    INTO _account
    WHERE account.password_reset_verification = account_password_reset.code;

  IF (_account IS NULL) THEN
    RAISE 'Unknown reset code!' USING ERRCODE = 'no_data_found';
  END IF;

  IF (_account.password_reset_verification_valid_until < CURRENT_TIMESTAMP) THEN
    RAISE 'Reset code expired!' USING ERRCODE = 'object_not_in_prerequisite_state';
  END IF;

  UPDATE vibetype_private.account
    SET
      password_hash = public.crypt(account_password_reset.password, public.gen_salt('bf', 10)),
      password_reset_verification = NULL
    WHERE account.password_reset_verification = account_password_reset.code;

  DELETE FROM vibetype_private.jwt WHERE subject = _account.id;
END;
$$;


ALTER FUNCTION vibetype.account_password_reset(code uuid, password text) OWNER TO ci;

--
-- Name: FUNCTION account_password_reset(code uuid, password text); Type: COMMENT; Schema: vibetype; Owner: ci
--

COMMENT ON FUNCTION vibetype.account_password_reset(code uuid, password text) IS 'Sets a new password for an account if there was a request to do so before that''s still up to date.\n\nError codes:\n- **22023** when the password is too short.\n- **P0002** when the reset code is unknown.\n- **55000** when the reset code has expired.';


--
-- Name: account_password_reset_request(text, text, text); Type: FUNCTION; Schema: vibetype; Owner: ci
--

CREATE FUNCTION vibetype.account_password_reset_request(email_address text, language text, time_zone text DEFAULT 'UTC'::text) RETURNS void
    LANGUAGE plpgsql STRICT SECURITY DEFINER
    SET search_path TO 'pg_catalog', 'public', 'pg_temp'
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


ALTER FUNCTION vibetype.account_password_reset_request(email_address text, language text, time_zone text) OWNER TO ci;

--
-- Name: FUNCTION account_password_reset_request(email_address text, language text, time_zone text); Type: COMMENT; Schema: vibetype; Owner: ci
--

COMMENT ON FUNCTION vibetype.account_password_reset_request(email_address text, language text, time_zone text) IS '@turnstileProtected
Sets a new password reset verification code for an account.

Error codes:
- **VTRLE** when too many password resets were requested for the email address recently and the next one has to wait.';


--
-- Name: account_registration(date, text, text, uuid, text, text, text); Type: FUNCTION; Schema: vibetype; Owner: ci
--

CREATE FUNCTION vibetype.account_registration(birth_date date, email_address text, language text, legal_term_id uuid, password text, username text, time_zone text DEFAULT 'UTC'::text) RETURNS void
    LANGUAGE plpgsql STRICT SECURITY DEFINER
    SET search_path TO 'pg_catalog', 'public', 'pg_temp'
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


ALTER FUNCTION vibetype.account_registration(birth_date date, email_address text, language text, legal_term_id uuid, password text, username text, time_zone text) OWNER TO ci;

--
-- Name: FUNCTION account_registration(birth_date date, email_address text, language text, legal_term_id uuid, password text, username text, time_zone text); Type: COMMENT; Schema: vibetype; Owner: ci
--

COMMENT ON FUNCTION vibetype.account_registration(birth_date date, email_address text, language text, legal_term_id uuid, password text, username text, time_zone text) IS '@turnstileProtected
Creates a contact and registers an account referencing it.

An unverified account whose email address verification expired is replaced when its email address or username is registered again.

Error codes:
- **VTBDA** when the birth date is not at least 18 years old.
- **VTPLL** when the password length does not reach its minimum.
- **VTAUV** when an account with the given username already exists.';


--
-- Name: account_registration_refresh(uuid, text); Type: FUNCTION; Schema: vibetype; Owner: ci
--

CREATE FUNCTION vibetype.account_registration_refresh(account_id uuid, language text) RETURNS void
    LANGUAGE plpgsql STRICT SECURITY DEFINER
    SET search_path TO 'pg_catalog', 'public', 'pg_temp'
    AS $$
DECLARE
  _new_account_notify RECORD;
BEGIN
  RAISE 'Refreshing registrations is currently not available due to missing rate limiting!' USING ERRCODE = 'deprecated_feature';

  IF (NOT EXISTS (SELECT 1 FROM vibetype_private.account WHERE account.id = account_registration_refresh.account_id)) THEN
    RAISE 'An account with this account id does not exist!' USING ERRCODE = 'invalid_parameter_value';
  END IF;

  WITH updated AS (
    UPDATE vibetype_private.account
      SET email_address_verification = DEFAULT
      WHERE account.id = account_registration_refresh.account_id
      RETURNING *
  ) SELECT
    account.username,
    updated.email_address,
    updated.email_address_verification,
    updated.email_address_verification_valid_until
    INTO _new_account_notify
    FROM updated, vibetype.account
    WHERE updated.id = account.id;

  INSERT INTO vibetype_private.notification (channel, payload) VALUES (
    'account_registration',
    jsonb_pretty(jsonb_build_object(
      'account', row_to_json(_new_account_notify),
      'template', jsonb_build_object('language', account_registration_refresh.language)
    ))
  );
END;
$$;


ALTER FUNCTION vibetype.account_registration_refresh(account_id uuid, language text) OWNER TO ci;

--
-- Name: FUNCTION account_registration_refresh(account_id uuid, language text); Type: COMMENT; Schema: vibetype; Owner: ci
--

COMMENT ON FUNCTION vibetype.account_registration_refresh(account_id uuid, language text) IS 'Refreshes an account''s email address verification validity period.\n\nError codes:\n- **01P01** in all cases right now as refreshing registrations is currently not available due to missing rate limiting.\n- **22023** when an account with this account id does not exist.';


SET default_tablespace = '';

SET default_table_access_method = heap;

--
-- Name: account; Type: TABLE; Schema: vibetype; Owner: ci
--

CREATE TABLE vibetype.account (
    id uuid NOT NULL,
    description text,
    imprint_url text,
    username text NOT NULL COLLATE pg_catalog.unicode,
    display_name text,
    is_discoverable boolean DEFAULT false NOT NULL,
    email_address_verified boolean DEFAULT false NOT NULL,
    CONSTRAINT account_description_check CHECK ((char_length(description) <= 1000)),
    CONSTRAINT account_display_name_check CHECK (((char_length(display_name) > 0) AND (char_length(display_name) <= 100))),
    CONSTRAINT account_imprint_url_check CHECK (((char_length(imprint_url) <= 2000) AND (imprint_url ~ '^https://[^[:space:]]+$'::text))),
    CONSTRAINT account_username_check CHECK (((char_length(username) <= 100) AND (username ~ '^[-A-Za-z0-9]+$'::text)))
);


ALTER TABLE vibetype.account OWNER TO ci;

--
-- Name: TABLE account; Type: COMMENT; Schema: vibetype; Owner: ci
--

COMMENT ON TABLE vibetype.account IS '@behavior -insert -delete -query:resource:connection -query:resource:list
Public account data.';


--
-- Name: COLUMN account.id; Type: COMMENT; Schema: vibetype; Owner: ci
--

COMMENT ON COLUMN vibetype.account.id IS '@behavior -insert -update
The account''s internal id.';


--
-- Name: COLUMN account.description; Type: COMMENT; Schema: vibetype; Owner: ci
--

COMMENT ON COLUMN vibetype.account.description IS 'The account''s description. Must not exceed 1,000 characters.';


--
-- Name: COLUMN account.imprint_url; Type: COMMENT; Schema: vibetype; Owner: ci
--

COMMENT ON COLUMN vibetype.account.imprint_url IS 'The account''s imprint URL. Must start with "https://" and not exceed 2,000 characters.';


--
-- Name: COLUMN account.username; Type: COMMENT; Schema: vibetype; Owner: ci
--

COMMENT ON COLUMN vibetype.account.username IS '@behavior -update
The account''s username. Must be alphanumeric with hyphens and not exceed 100 characters.';


--
-- Name: COLUMN account.display_name; Type: COMMENT; Schema: vibetype; Owner: ci
--

COMMENT ON COLUMN vibetype.account.display_name IS 'The account''s display name, shown in place of the username where set. Must be between 1 and 100 characters.';


--
-- Name: COLUMN account.is_discoverable; Type: COMMENT; Schema: vibetype; Owner: ci
--

COMMENT ON COLUMN vibetype.account.is_discoverable IS 'Whether signed-out visitors and search engines may find the account, through account search and the sitemap. Signed-in accounts find every account they are not blocked from regardless. Opening the account by its username works either way.';


--
-- Name: COLUMN account.email_address_verified; Type: COMMENT; Schema: vibetype; Owner: ci
--

COMMENT ON COLUMN vibetype.account.email_address_verified IS '@behavior -*
Whether the account''s email address is verified, kept in sync from `vibetype_private.account` so that the `account_select` policy checks the row itself.';


--
-- Name: account_search(text); Type: FUNCTION; Schema: vibetype; Owner: ci
--

CREATE FUNCTION vibetype.account_search(query text) RETURNS SETOF vibetype.account
    LANGUAGE sql STABLE
    AS $$
  SELECT a.*
  FROM vibetype.account_search_match(account_search.query) m
  JOIN vibetype.account a ON a.id = m.account_id
  ORDER BY
    m.similarity DESC,
    a.username;
$$;


ALTER FUNCTION vibetype.account_search(query text) OWNER TO ci;

--
-- Name: FUNCTION account_search(query text); Type: COMMENT; Schema: vibetype; Owner: ci
--

COMMENT ON FUNCTION vibetype.account_search(query text) IS 'Returns accounts with a username containing a given substring, closest matches first. Signed out, only discoverable accounts are returned.
Ordering is fully deterministic, so paginate through results via the GraphQL connection arguments rather than assuming a fixed result size.
Queries under 3 characters match few trigrams and so scan a larger share of the index; keep that in mind if this backs search-as-you-type.';


--
-- Name: account_search_match(text); Type: FUNCTION; Schema: vibetype; Owner: ci
--

CREATE FUNCTION vibetype.account_search_match(query text) RETURNS TABLE(account_id uuid, similarity real)
    LANGUAGE sql STABLE STRICT SECURITY DEFINER
    SET search_path TO 'pg_catalog', 'public', 'pg_temp'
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


ALTER FUNCTION vibetype.account_search_match(query text) OWNER TO ci;

--
-- Name: FUNCTION account_search_match(query text); Type: COMMENT; Schema: vibetype; Owner: ci
--

COMMENT ON FUNCTION vibetype.account_search_match(query text) IS '@behavior -*
Returns ids of accounts with a username containing the given substring, excluding accounts blocked by or blocking the invoker and, for signed-out invokers, accounts that are not discoverable, with their trigram similarity to the query.';


--
-- Name: account_upload_quota_bytes(); Type: FUNCTION; Schema: vibetype; Owner: ci
--

CREATE FUNCTION vibetype.account_upload_quota_bytes() RETURNS bigint
    LANGUAGE sql STABLE STRICT SECURITY DEFINER
    SET search_path TO 'pg_catalog', 'public', 'pg_temp'
    AS $$
  SELECT upload_quota_bytes FROM vibetype_private.account WHERE account.id = current_setting('jwt.claims.sub')::UUID;
$$;


ALTER FUNCTION vibetype.account_upload_quota_bytes() OWNER TO ci;

--
-- Name: FUNCTION account_upload_quota_bytes(); Type: COMMENT; Schema: vibetype; Owner: ci
--

COMMENT ON FUNCTION vibetype.account_upload_quota_bytes() IS 'Gets the total upload quota in bytes for the invoking account.';


--
-- Name: account_upload_usage_bytes(); Type: FUNCTION; Schema: vibetype; Owner: ci
--

CREATE FUNCTION vibetype.account_upload_usage_bytes() RETURNS bigint
    LANGUAGE sql STABLE STRICT SECURITY DEFINER
    SET search_path TO 'pg_catalog', 'public', 'pg_temp'
    AS $$
  SELECT COALESCE(SUM(size_byte), 0) FROM vibetype.upload WHERE created_by = vibetype.invoker_account_id();
$$;


ALTER FUNCTION vibetype.account_upload_usage_bytes() OWNER TO ci;

--
-- Name: FUNCTION account_upload_usage_bytes(); Type: COMMENT; Schema: vibetype; Owner: ci
--

COMMENT ON FUNCTION vibetype.account_upload_usage_bytes() IS 'Gets the upload usage in bytes that counts against the invoking account''s quota, unfinished uploads included.';


--
-- Name: achievement_unlock(uuid, text); Type: FUNCTION; Schema: vibetype; Owner: ci
--

CREATE FUNCTION vibetype.achievement_unlock(code uuid, alias text) RETURNS uuid
    LANGUAGE plpgsql STRICT SECURITY DEFINER
    SET search_path TO 'pg_catalog', 'public', 'pg_temp'
    AS $$
DECLARE
  _account_id UUID;
  _achievement vibetype.achievement_type;
  _achievement_id UUID;
BEGIN
  _account_id := vibetype.invoker_account_id();

  SELECT achievement
    FROM vibetype_private.achievement_code
    INTO _achievement
    WHERE achievement_code.id = achievement_unlock.code OR achievement_code.alias = achievement_unlock.alias;

  IF (_achievement IS NULL) THEN
    RAISE 'Unknown achievement!' USING ERRCODE = 'no_data_found';
  END IF;

  IF (_account_id IS NULL) THEN
    RAISE 'Unknown account!' USING ERRCODE = 'no_data_found';
  END IF;

  _achievement_id := (
    SELECT id FROM vibetype.achievement
    WHERE achievement.account_id = _account_id AND achievement.achievement = _achievement
  );

  IF (_achievement_id IS NULL) THEN
    INSERT INTO vibetype.achievement(account_id, achievement)
      VALUES (_account_id,  _achievement)
      RETURNING achievement.id INTO _achievement_id;
  END IF;

  RETURN _achievement_id;
END;
$$;


ALTER FUNCTION vibetype.achievement_unlock(code uuid, alias text) OWNER TO ci;

--
-- Name: FUNCTION achievement_unlock(code uuid, alias text); Type: COMMENT; Schema: vibetype; Owner: ci
--

COMMENT ON FUNCTION vibetype.achievement_unlock(code uuid, alias text) IS 'Inserts an achievement unlock for the user that gave an existing achievement code.\n\nError codes:\n- **P0002** when the achievement or the account is unknown.';


--
-- Name: attendance_claim_array(); Type: FUNCTION; Schema: vibetype; Owner: ci
--

CREATE FUNCTION vibetype.attendance_claim_array() RETURNS uuid[]
    LANGUAGE sql STABLE STRICT SECURITY DEFINER
    SET search_path TO 'pg_catalog', 'public', 'pg_temp'
    AS $$
  WITH
  _claimed_attendance_ids AS (
    SELECT json_array_elements_text(NULLIF(current_setting('jwt.claims.attendances', true), '')::json)::UUID AS id
  ),
  _blocked AS MATERIALIZED (
    SELECT vibetype_private.account_block_ids() AS ids
    WHERE EXISTS (SELECT 1 FROM _claimed_attendance_ids)
  ),
  _accessible_attendances AS (
    SELECT attendance.id
    FROM _claimed_attendance_ids claimed
    INNER JOIN vibetype.attendance ON attendance.id = claimed.id
    INNER JOIN vibetype.guest ON guest.id = attendance.guest_id
    INNER JOIN vibetype.event ON event.id = guest.event_id
    INNER JOIN vibetype.contact ON contact.id = guest.contact_id,
    _blocked
    WHERE NOT (event.created_by = ANY(_blocked.ids))
      AND NOT (contact.created_by = ANY(_blocked.ids))
      AND (contact.account_id IS NULL OR NOT (contact.account_id = ANY(_blocked.ids)))
  )
  SELECT COALESCE(array_agg(id), ARRAY[]::UUID[])
  FROM _accessible_attendances;
$$;


ALTER FUNCTION vibetype.attendance_claim_array() OWNER TO ci;

--
-- Name: FUNCTION attendance_claim_array(); Type: COMMENT; Schema: vibetype; Owner: ci
--

COMMENT ON FUNCTION vibetype.attendance_claim_array() IS 'Returns the current attendance claims as UUID array.';


--
-- Name: attendance_guard(); Type: FUNCTION; Schema: vibetype; Owner: ci
--

CREATE FUNCTION vibetype.attendance_guard() RETURNS trigger
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'pg_catalog', 'public', 'pg_temp'
    AS $$
BEGIN
  IF TG_OP = 'UPDATE' THEN
    -- Allow organizer to modify entries freely
    IF EXISTS (
      SELECT 1
      FROM vibetype.guest g
      JOIN vibetype.event e ON e.id = g.event_id
      WHERE g.id = NEW.guest_id
        AND e.created_by = vibetype.invoker_account_id()
    ) THEN
      RETURN NEW;
    END IF;

    -- A guest binding their entry to another tag would make a copied tag pass as the original.
    IF NEW.tag_serial_number IS DISTINCT FROM OLD.tag_serial_number THEN
      RAISE EXCEPTION 'tag_serial_number can only be modified by the organizer' USING ERRCODE = 'insufficient_privilege';
    END IF;

    -- For non-organizers, allow checkout exactly once: transition from FALSE/NULL -> TRUE only
    IF NEW.checked_out IS DISTINCT FROM OLD.checked_out THEN
      IF OLD.checked_out IS TRUE THEN
        RAISE EXCEPTION 'checked_out cannot be modified once set' USING ERRCODE = 'data_exception';
      END IF;
      IF NEW.checked_out IS DISTINCT FROM TRUE THEN
        RAISE EXCEPTION 'checked_out must be set to true to check out' USING ERRCODE = 'data_exception';
      END IF;
    END IF;
  END IF;

  RETURN NEW;
END;
$$;


ALTER FUNCTION vibetype.attendance_guard() OWNER TO ci;

--
-- Name: FUNCTION attendance_guard(); Type: COMMENT; Schema: vibetype; Owner: ci
--

COMMENT ON FUNCTION vibetype.attendance_guard() IS 'Ensures that checking out can happen only once.';


--
-- Name: attendance_guest(uuid); Type: FUNCTION; Schema: vibetype; Owner: ci
--

CREATE FUNCTION vibetype.attendance_guest(attendance_id uuid) RETURNS vibetype.attendance_guest
    LANGUAGE sql STABLE STRICT SECURITY DEFINER
    SET search_path TO 'pg_catalog', 'public', 'pg_temp'
    AS $$
  SELECT contact.first_name, account.id, account.username
  FROM vibetype.attendance
  JOIN vibetype.guest ON guest.id = attendance.guest_id
  JOIN vibetype.event ON event.id = guest.event_id
  JOIN vibetype.contact ON contact.id = COALESCE(attendance.contact_id, guest.contact_id)
  LEFT JOIN vibetype.account ON account.id = contact.account_id AND account.email_address_verified
  WHERE attendance.id = attendance_guest.attendance_id
    AND (
      attendance.id = ANY(vibetype.attendance_claim_array())
      OR guest.id = ANY(vibetype.guest_claim_array())
      OR event.created_by = vibetype.invoker_account_id()
    )
    AND NOT (event.created_by = ANY(vibetype_private.account_block_ids()))
    AND NOT (contact.created_by = ANY(vibetype_private.account_block_ids()))
    AND (contact.account_id IS NULL OR NOT (contact.account_id = ANY(vibetype_private.account_block_ids())))
$$;


ALTER FUNCTION vibetype.attendance_guest(attendance_id uuid) OWNER TO ci;

--
-- Name: FUNCTION attendance_guest(attendance_id uuid); Type: COMMENT; Schema: vibetype; Owner: ci
--

COMMENT ON FUNCTION vibetype.attendance_guest(attendance_id uuid) IS 'Returns the first name and account of the guest behind an attendance, without revealing the rest of the guest''s contact. Returns nothing unless the attendance is in the attendance claims, its guest is in the guest claims, or the invoker organizes the event, and nothing when an account block exists between the invoker and the event organizer, the contact''s creator or the guest''s account.';


--
-- Name: contact; Type: TABLE; Schema: vibetype; Owner: ci
--

CREATE TABLE vibetype.contact (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    account_id uuid,
    address_id uuid,
    email_addresses vibetype.email_address[],
    email_address_hash text GENERATED ALWAYS AS (md5(lower("substring"((email_addresses[1])::text, '\S(?:.*\S)*'::text)))) STORED,
    first_name text,
    language vibetype.language,
    last_name text,
    nickname text,
    note text,
    phone_number text,
    time_zone text,
    url text,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    created_by uuid NOT NULL,
    CONSTRAINT contact_email_addresses_check CHECK (((cardinality(email_addresses) >= 1) AND (cardinality(email_addresses) <= 10))),
    CONSTRAINT contact_first_name_check CHECK (((char_length(first_name) > 0) AND (char_length(first_name) <= 100))),
    CONSTRAINT contact_identity_check CHECK (((account_id IS NOT NULL) OR (email_addresses IS NOT NULL) OR (phone_number IS NOT NULL))),
    CONSTRAINT contact_last_name_check CHECK (((char_length(last_name) > 0) AND (char_length(last_name) <= 100))),
    CONSTRAINT contact_nickname_check CHECK (((char_length(nickname) > 0) AND (char_length(nickname) <= 100))),
    CONSTRAINT contact_note_check CHECK (((char_length(note) > 0) AND (char_length(note) <= 1000))),
    CONSTRAINT contact_phone_number_check CHECK ((phone_number ~ '^\+(?:[0-9] ?){6,14}[0-9]$'::text)),
    CONSTRAINT contact_url_check CHECK (((char_length(url) <= 2000) AND (url ~ '^https://[^[:space:]]+$'::text)))
);


ALTER TABLE vibetype.contact OWNER TO ci;

--
-- Name: TABLE contact; Type: COMMENT; Schema: vibetype; Owner: ci
--

COMMENT ON TABLE vibetype.contact IS 'Stores contact information related to accounts, including personal details, communication preferences, and metadata.';


--
-- Name: COLUMN contact.id; Type: COMMENT; Schema: vibetype; Owner: ci
--

COMMENT ON COLUMN vibetype.contact.id IS '@behavior -insert -update
Primary key, uniquely identifies each contact.';


--
-- Name: COLUMN contact.account_id; Type: COMMENT; Schema: vibetype; Owner: ci
--

COMMENT ON COLUMN vibetype.contact.account_id IS 'Optional reference to an associated account.';


--
-- Name: COLUMN contact.address_id; Type: COMMENT; Schema: vibetype; Owner: ci
--

COMMENT ON COLUMN vibetype.contact.address_id IS 'Optional reference to the physical address of the contact.';


--
-- Name: COLUMN contact.email_addresses; Type: COMMENT; Schema: vibetype; Owner: ci
--

COMMENT ON COLUMN vibetype.contact.email_addresses IS 'Email addresses of the contact, between 1 and 10 when set. The first one is the primary address, which invitations are sent to.';


--
-- Name: COLUMN contact.email_address_hash; Type: COMMENT; Schema: vibetype; Owner: ci
--

COMMENT ON COLUMN vibetype.contact.email_address_hash IS '@behavior -insert -update
Hash of the primary email address, generated using md5 on the lowercased trimmed version of the email. Useful to display a profile picture from Gravatar.';


--
-- Name: COLUMN contact.first_name; Type: COMMENT; Schema: vibetype; Owner: ci
--

COMMENT ON COLUMN vibetype.contact.first_name IS 'First name of the contact. Must be between 1 and 100 characters.';


--
-- Name: COLUMN contact.language; Type: COMMENT; Schema: vibetype; Owner: ci
--

COMMENT ON COLUMN vibetype.contact.language IS 'Reference to the preferred language of the contact.';


--
-- Name: COLUMN contact.last_name; Type: COMMENT; Schema: vibetype; Owner: ci
--

COMMENT ON COLUMN vibetype.contact.last_name IS 'Last name of the contact. Must be between 1 and 100 characters.';


--
-- Name: COLUMN contact.nickname; Type: COMMENT; Schema: vibetype; Owner: ci
--

COMMENT ON COLUMN vibetype.contact.nickname IS 'Nickname of the contact. Must be between 1 and 100 characters. Useful when the contact is not commonly referred to by their legal name.';


--
-- Name: COLUMN contact.note; Type: COMMENT; Schema: vibetype; Owner: ci
--

COMMENT ON COLUMN vibetype.contact.note IS 'Additional notes about the contact. Must be between 1 and 1,000 characters. Useful for providing context or distinguishing details if the name alone is insufficient.';


--
-- Name: COLUMN contact.phone_number; Type: COMMENT; Schema: vibetype; Owner: ci
--

COMMENT ON COLUMN vibetype.contact.phone_number IS 'The international phone number of the contact, formatted according to E.164 (https://wikipedia.org/wiki/E.164).';


--
-- Name: COLUMN contact.time_zone; Type: COMMENT; Schema: vibetype; Owner: ci
--

COMMENT ON COLUMN vibetype.contact.time_zone IS 'Time zone of the contact in IANA format, e.g., `Europe/Berlin` or `America/New_York`.';


--
-- Name: COLUMN contact.url; Type: COMMENT; Schema: vibetype; Owner: ci
--

COMMENT ON COLUMN vibetype.contact.url IS 'URL associated with the contact, must start with "https://" and not exceed 2,000 characters.';


--
-- Name: COLUMN contact.created_at; Type: COMMENT; Schema: vibetype; Owner: ci
--

COMMENT ON COLUMN vibetype.contact.created_at IS '@behavior -insert -update
Timestamp when the contact was created. Defaults to the current timestamp.';


--
-- Name: COLUMN contact.created_by; Type: COMMENT; Schema: vibetype; Owner: ci
--

COMMENT ON COLUMN vibetype.contact.created_by IS 'Reference to the account that created this contact. Enforces cascading deletion.';


--
-- Name: CONSTRAINT contact_identity_check ON contact; Type: COMMENT; Schema: vibetype; Owner: ci
--

COMMENT ON CONSTRAINT contact_identity_check ON vibetype.contact IS 'Ensures each contact is reachable via a linked account (which always has an email address), one of its own `email_addresses`, or its own `phone_number`, to satisfy the GDPR duty to inform data subjects whose personal data is stored.';


--
-- Name: contact_merge(uuid, uuid, vibetype.contact); Type: FUNCTION; Schema: vibetype; Owner: ci
--

CREATE FUNCTION vibetype.contact_merge(contact_id uuid, contact_id_merged uuid, contact vibetype.contact) RETURNS vibetype.contact
    LANGUAGE plpgsql STRICT SECURITY DEFINER
    SET search_path TO 'pg_catalog', 'public', 'pg_temp'
    AS $$
DECLARE
  _account_id UUID := vibetype.invoker_account_id();
  _blocked UUID[] := vibetype_private.account_block_ids();
  _kept vibetype.contact;
  _merged vibetype.contact;
  _result vibetype.contact;
BEGIN
  SELECT * INTO _kept
  FROM vibetype.contact c
  WHERE c.id = contact_merge.contact_id
    AND c.created_by = _account_id
    AND (c.account_id IS NULL OR NOT (c.account_id = ANY (_blocked)))
  FOR UPDATE;

  SELECT * INTO _merged
  FROM vibetype.contact c
  WHERE c.id = contact_merge.contact_id_merged
    AND c.created_by = _account_id
    AND (c.account_id IS NULL OR NOT (c.account_id = ANY (_blocked)))
  FOR UPDATE;

  IF _kept.id IS NULL OR _merged.id IS NULL OR _kept.id = _merged.id THEN
    RAISE 'Both contacts must be distinct contacts of yours.' USING ERRCODE = 'VTCMN';
  END IF;

  IF _kept.account_id = _account_id OR _merged.account_id = _account_id THEN
    RAISE 'Your own account''s contact cannot be merged.' USING ERRCODE = 'VTCMS';
  END IF;

  IF _kept.account_id <> _merged.account_id THEN
    RAISE 'Contacts of two different accounts cannot be merged.' USING ERRCODE = 'VTCMA';
  END IF;

  IF contact_merge.contact.account_id IS DISTINCT FROM COALESCE(_kept.account_id, _merged.account_id)
    OR (
      contact_merge.contact.address_id IS NOT NULL
      AND contact_merge.contact.address_id IS DISTINCT FROM _kept.address_id
      AND contact_merge.contact.address_id IS DISTINCT FROM _merged.address_id
    )
  THEN
    RAISE 'The account and address must be taken from either contact.' USING ERRCODE = 'VTCMV';
  END IF;

  IF EXISTS (
    SELECT 1
    FROM vibetype.guest g_kept
    JOIN vibetype.guest g_merged ON g_merged.event_id = g_kept.event_id
    WHERE g_kept.contact_id = _kept.id
      AND g_merged.contact_id = _merged.id
  ) THEN
    RAISE 'Both contacts are guests of the same event.' USING ERRCODE = 'VTCMG';
  END IF;

  UPDATE vibetype.guest SET contact_id = _kept.id WHERE guest.contact_id = _merged.id;
  UPDATE vibetype.attendance SET contact_id = _kept.id WHERE attendance.contact_id = _merged.id;

  INSERT INTO vibetype.contact_group_member (contact_group_id, contact_id)
  SELECT m.contact_group_id, _kept.id
  FROM vibetype.contact_group_member m
  WHERE m.contact_id = _merged.id
  ON CONFLICT DO NOTHING;

  -- Deleted before the update, as the unique constraint on `created_by` and `account_id` would reject the kept contact taking over the merged contact's account.
  DELETE FROM vibetype.contact WHERE id = _merged.id;

  UPDATE vibetype.contact SET
    account_id = contact_merge.contact.account_id,
    address_id = contact_merge.contact.address_id,
    email_addresses = contact_merge.contact.email_addresses,
    first_name = contact_merge.contact.first_name,
    language = contact_merge.contact.language,
    last_name = contact_merge.contact.last_name,
    nickname = contact_merge.contact.nickname,
    note = contact_merge.contact.note,
    phone_number = contact_merge.contact.phone_number,
    time_zone = contact_merge.contact.time_zone,
    url = contact_merge.contact.url
  WHERE id = _kept.id
  RETURNING * INTO _result;

  RETURN _result;
END;
$$;


ALTER FUNCTION vibetype.contact_merge(contact_id uuid, contact_id_merged uuid, contact vibetype.contact) OWNER TO ci;

--
-- Name: FUNCTION contact_merge(contact_id uuid, contact_id_merged uuid, contact vibetype.contact); Type: COMMENT; Schema: vibetype; Owner: ci
--

COMMENT ON FUNCTION vibetype.contact_merge(contact_id uuid, contact_id_merged uuid, contact vibetype.contact) IS 'Merges a contact into another one of yours and returns the kept contact. The kept contact takes over the given contact''s account, address, email addresses, names, language, note, phone number, time zone and URL, so the caller picks each value. The merged contact''s guests, attendances and group memberships move to the kept contact, so existing invitations stay valid, and the merged contact is deleted.

Error codes:
- **VTCMN** when either contact is not one of yours or both are the same.
- **VTCMS** when either contact is your own account''s contact.
- **VTCMA** when the contacts refer to two different accounts.
- **VTCMV** when the account or address is not taken from either contact.
- **VTCMG** when both contacts are guests of the same event.';


--
-- Name: contact_group_member; Type: TABLE; Schema: vibetype; Owner: ci
--

CREATE TABLE vibetype.contact_group_member (
    contact_group_id uuid NOT NULL,
    contact_id uuid NOT NULL
);


ALTER TABLE vibetype.contact_group_member OWNER TO ci;

--
-- Name: TABLE contact_group_member; Type: COMMENT; Schema: vibetype; Owner: ci
--

COMMENT ON TABLE vibetype.contact_group_member IS '@behavior -update
Mapping contacts to contact groups (M:N relationship).';


--
-- Name: COLUMN contact_group_member.contact_group_id; Type: COMMENT; Schema: vibetype; Owner: ci
--

COMMENT ON COLUMN vibetype.contact_group_member.contact_group_id IS 'A contact group id.';


--
-- Name: COLUMN contact_group_member.contact_id; Type: COMMENT; Schema: vibetype; Owner: ci
--

COMMENT ON COLUMN vibetype.contact_group_member.contact_id IS 'A contact id.';


--
-- Name: create_contact_group_members(uuid[], uuid[]); Type: FUNCTION; Schema: vibetype; Owner: ci
--

CREATE FUNCTION vibetype.create_contact_group_members(contact_group_ids uuid[], contact_ids uuid[]) RETURNS SETOF vibetype.contact_group_member
    LANGUAGE sql STRICT
    AS $$
  INSERT INTO vibetype.contact_group_member(contact_group_id, contact_id)
  SELECT contact_group_id, contact_id
  FROM unnest(contact_group_ids, contact_ids) AS m(contact_group_id, contact_id)
  ON CONFLICT DO NOTHING
  RETURNING *
$$;


ALTER FUNCTION vibetype.create_contact_group_members(contact_group_ids uuid[], contact_ids uuid[]) OWNER TO ci;

--
-- Name: FUNCTION create_contact_group_members(contact_group_ids uuid[], contact_ids uuid[]); Type: COMMENT; Schema: vibetype; Owner: ci
--

COMMENT ON FUNCTION vibetype.create_contact_group_members(contact_group_ids uuid[], contact_ids uuid[]) IS 'Pairs the group ids and contact ids by position and inserts the memberships that do not exist yet. Arrays of different lengths pad with NULL, which fails the whole call.';


--
-- Name: contact_group; Type: TABLE; Schema: vibetype; Owner: ci
--

CREATE TABLE vibetype.contact_group (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    name text NOT NULL,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    created_by uuid NOT NULL,
    CONSTRAINT contact_group_name_check CHECK (((char_length(name) > 0) AND (char_length(name) <= 100)))
);


ALTER TABLE vibetype.contact_group OWNER TO ci;

--
-- Name: TABLE contact_group; Type: COMMENT; Schema: vibetype; Owner: ci
--

COMMENT ON TABLE vibetype.contact_group IS 'A private group an account sorts its contacts into, e.g. to filter the invitation contact picker.';


--
-- Name: COLUMN contact_group.id; Type: COMMENT; Schema: vibetype; Owner: ci
--

COMMENT ON COLUMN vibetype.contact_group.id IS '@behavior -insert -update
Primary key, uniquely identifies each contact group.';


--
-- Name: COLUMN contact_group.name; Type: COMMENT; Schema: vibetype; Owner: ci
--

COMMENT ON COLUMN vibetype.contact_group.name IS 'Name of the group. Must be between 1 and 100 characters and unique per account, ignoring case.';


--
-- Name: COLUMN contact_group.created_at; Type: COMMENT; Schema: vibetype; Owner: ci
--

COMMENT ON COLUMN vibetype.contact_group.created_at IS '@behavior -insert -update
Timestamp when the group was created. Defaults to the current timestamp.';


--
-- Name: COLUMN contact_group.created_by; Type: COMMENT; Schema: vibetype; Owner: ci
--

COMMENT ON COLUMN vibetype.contact_group.created_by IS '@behavior -update
Reference to the account that created this group. Enforces cascading deletion.';


--
-- Name: create_contact_groups(text[]); Type: FUNCTION; Schema: vibetype; Owner: ci
--

CREATE FUNCTION vibetype.create_contact_groups(names text[]) RETURNS SETOF vibetype.contact_group
    LANGUAGE sql STRICT
    AS $$
  INSERT INTO vibetype.contact_group(created_by, name)
  SELECT (SELECT vibetype.invoker_account_id()), n
  FROM unnest(names) AS n
  ON CONFLICT (created_by, lower(name)) DO NOTHING;

  SELECT g.*
  FROM vibetype.contact_group g
  WHERE g.created_by = (SELECT vibetype.invoker_account_id())
    AND lower(g.name) IN (SELECT lower(n) FROM unnest(names) AS n);
$$;


ALTER FUNCTION vibetype.create_contact_groups(names text[]) OWNER TO ci;

--
-- Name: FUNCTION create_contact_groups(names text[]); Type: COMMENT; Schema: vibetype; Owner: ci
--

COMMENT ON FUNCTION vibetype.create_contact_groups(names text[]) IS 'Creates the contact groups of the invoker that do not exist yet, ignoring case, and returns all groups matching the names, existing ones included.';


--
-- Name: create_contacts(vibetype.contact[]); Type: FUNCTION; Schema: vibetype; Owner: ci
--

CREATE FUNCTION vibetype.create_contacts(contacts vibetype.contact[]) RETURNS SETOF vibetype.contact
    LANGUAGE sql STRICT
    AS $$
  INSERT INTO vibetype.contact(
    account_id,
    address_id,
    created_by,
    email_addresses,
    first_name,
    language,
    last_name,
    nickname,
    note,
    phone_number,
    time_zone,
    url
  )
  SELECT
    c.account_id,
    c.address_id,
    (SELECT vibetype.invoker_account_id()),
    c.email_addresses,
    c.first_name,
    c.language,
    c.last_name,
    c.nickname,
    c.note,
    c.phone_number,
    c.time_zone,
    c.url
  FROM unnest(contacts) AS c
  RETURNING *
$$;


ALTER FUNCTION vibetype.create_contacts(contacts vibetype.contact[]) OWNER TO ci;

--
-- Name: FUNCTION create_contacts(contacts vibetype.contact[]); Type: COMMENT; Schema: vibetype; Owner: ci
--

COMMENT ON FUNCTION vibetype.create_contacts(contacts vibetype.contact[]) IS 'Inserts multiple contacts for the invoker. Ids, timestamps and the creator passed in are ignored. Rows are not returned in input order.';


--
-- Name: guest; Type: TABLE; Schema: vibetype; Owner: ci
--

CREATE TABLE vibetype.guest (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    contact_id uuid NOT NULL,
    event_id uuid NOT NULL,
    feedback vibetype.invitation_feedback,
    feedback_override vibetype.invitation_feedback,
    feedback_reason text,
    companion_count integer DEFAULT 0 NOT NULL,
    companion_count_requested integer,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    updated_at timestamp with time zone,
    updated_by uuid,
    invited_at timestamp with time zone,
    CONSTRAINT guest_companion_count_check CHECK ((companion_count >= 0)),
    CONSTRAINT guest_companion_count_requested_check CHECK ((companion_count_requested > 0)),
    CONSTRAINT guest_feedback_reason_check CHECK (((char_length(feedback_reason) > 0) AND (char_length(feedback_reason) <= 1000)))
);


ALTER TABLE vibetype.guest OWNER TO ci;

--
-- Name: TABLE guest; Type: COMMENT; Schema: vibetype; Owner: ci
--

COMMENT ON TABLE vibetype.guest IS 'A guest for a contact. A bidirectional mapping between an event and a contact.';


--
-- Name: COLUMN guest.id; Type: COMMENT; Schema: vibetype; Owner: ci
--

COMMENT ON COLUMN vibetype.guest.id IS '@behavior -insert -update
The guest''s internal id.';


--
-- Name: COLUMN guest.contact_id; Type: COMMENT; Schema: vibetype; Owner: ci
--

COMMENT ON COLUMN vibetype.guest.contact_id IS 'The internal id of the guest''s contact.';


--
-- Name: COLUMN guest.event_id; Type: COMMENT; Schema: vibetype; Owner: ci
--

COMMENT ON COLUMN vibetype.guest.event_id IS 'The internal id of the guest''s event.';


--
-- Name: COLUMN guest.feedback; Type: COMMENT; Schema: vibetype; Owner: ci
--

COMMENT ON COLUMN vibetype.guest.feedback IS 'The guest''s own feedback status. Only the guest can set it.';


--
-- Name: COLUMN guest.feedback_override; Type: COMMENT; Schema: vibetype; Owner: ci
--

COMMENT ON COLUMN vibetype.guest.feedback_override IS 'The organizer''s correction of the guest''s feedback, which takes precedence over it. Only the event''s organizer can set it, so the guest''s own feedback stays as given.';


--
-- Name: COLUMN guest.feedback_reason; Type: COMMENT; Schema: vibetype; Owner: ci
--

COMMENT ON COLUMN vibetype.guest.feedback_reason IS 'The guest''s optional reason for their feedback, e.g. why they declined. Only the guest can set it.';


--
-- Name: COLUMN guest.companion_count; Type: COMMENT; Schema: vibetype; Owner: ci
--

COMMENT ON COLUMN vibetype.guest.companion_count IS 'The number of additional guests the organizer approved for the guest, each of whom takes a seat of the event. The organizer can raise it up to the request, the guest can only lower it. Setting it fails with error code **VTGCM** when the event''s maximum guest count would be exceeded. Resets to 0 when the guest''s effective feedback is `canceled`.';


--
-- Name: COLUMN guest.companion_count_requested; Type: COMMENT; Schema: vibetype; Owner: ci
--

COMMENT ON COLUMN vibetype.guest.companion_count_requested IS 'The number of additional guests the guest asks the organizer to approve in total. `NULL` when there is no pending request, which also holds for a request that does not exceed the approved companion count. The organizer clears it by approving or rejecting. Resets to `NULL` when the guest''s effective feedback is `canceled`.';


--
-- Name: COLUMN guest.created_at; Type: COMMENT; Schema: vibetype; Owner: ci
--

COMMENT ON COLUMN vibetype.guest.created_at IS '@behavior -insert -update
Timestamp of when the guest was created, defaults to the current timestamp.';


--
-- Name: COLUMN guest.updated_at; Type: COMMENT; Schema: vibetype; Owner: ci
--

COMMENT ON COLUMN vibetype.guest.updated_at IS '@behavior -insert -update
Timestamp of when the guest was last updated.';


--
-- Name: COLUMN guest.updated_by; Type: COMMENT; Schema: vibetype; Owner: ci
--

COMMENT ON COLUMN vibetype.guest.updated_by IS '@behavior -insert -update
The id of the account which last updated the guest. `NULL` if the guest was updated by an anonymous user.';


--
-- Name: COLUMN guest.invited_at; Type: COMMENT; Schema: vibetype; Owner: ci
--

COMMENT ON COLUMN vibetype.guest.invited_at IS '@behavior -insert
Timestamp of when the organizer marked the guest as invited, as the organizer passes invitations on from their own device and the platform cannot tell whether they did. `NULL` while the guest is not marked as invited. Only the event''s organizer can set it.';


--
-- Name: create_guests(uuid, uuid[]); Type: FUNCTION; Schema: vibetype; Owner: ci
--

CREATE FUNCTION vibetype.create_guests(event_id uuid, contact_ids uuid[]) RETURNS SETOF vibetype.guest
    LANGUAGE sql STRICT
    AS $$
  INSERT INTO vibetype.guest(event_id, contact_id)
  SELECT event_id, unnest(contact_ids)
  RETURNING *
$$;


ALTER FUNCTION vibetype.create_guests(event_id uuid, contact_ids uuid[]) OWNER TO ci;

--
-- Name: FUNCTION create_guests(event_id uuid, contact_ids uuid[]); Type: COMMENT; Schema: vibetype; Owner: ci
--

COMMENT ON FUNCTION vibetype.create_guests(event_id uuid, contact_ids uuid[]) IS 'Function for inserting multiple guest records.';


--
-- Name: event; Type: TABLE; Schema: vibetype; Owner: ci
--

CREATE TABLE vibetype.event (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    address_id uuid,
    description text,
    "end" timestamp with time zone,
    feedback_deadline timestamp with time zone,
    guest_count_maximum integer,
    invitation_text text,
    is_archived boolean DEFAULT false NOT NULL,
    is_in_person boolean,
    is_remote boolean,
    language vibetype.language,
    name text NOT NULL,
    published_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP,
    slug text NOT NULL,
    start timestamp with time zone NOT NULL,
    time_zone text NOT NULL,
    url text,
    visibility vibetype.event_visibility NOT NULL,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    created_by uuid NOT NULL,
    guest_count integer DEFAULT 0 NOT NULL,
    guest_count_accepted integer DEFAULT 0 NOT NULL,
    effective_end timestamp with time zone GENERATED ALWAYS AS (COALESCE("end", start)) STORED,
    CONSTRAINT event_description_check CHECK (((char_length(description) > 0) AND (char_length(description) <= 10000))),
    CONSTRAINT event_guest_count_maximum_check CHECK ((guest_count_maximum > 0)),
    CONSTRAINT event_invitation_text_check CHECK ((((char_length(invitation_text) >= 1) AND (char_length(invitation_text) <= 1000)) AND (invitation_text !~ '\{(?!(event|link|name|organizer|start)\})'::text))),
    CONSTRAINT event_name_check CHECK (((char_length(name) > 0) AND (char_length(name) <= 100))),
    CONSTRAINT event_slug_check CHECK (((char_length(slug) <= 100) AND (slug ~ '^[-A-Za-z0-9]+$'::text))),
    CONSTRAINT event_url_check CHECK (((char_length(url) <= 2000) AND (url ~ '^https://[^[:space:]]+$'::text)))
);


ALTER TABLE vibetype.event OWNER TO ci;

--
-- Name: TABLE event; Type: COMMENT; Schema: vibetype; Owner: ci
--

COMMENT ON TABLE vibetype.event IS 'An event.';


--
-- Name: COLUMN event.id; Type: COMMENT; Schema: vibetype; Owner: ci
--

COMMENT ON COLUMN vibetype.event.id IS '@behavior -insert -update
The event''s internal id.';


--
-- Name: COLUMN event.address_id; Type: COMMENT; Schema: vibetype; Owner: ci
--

COMMENT ON COLUMN vibetype.event.address_id IS 'Optional reference to the physical address of the event.';


--
-- Name: COLUMN event.description; Type: COMMENT; Schema: vibetype; Owner: ci
--

COMMENT ON COLUMN vibetype.event.description IS 'The event''s description. Must be non-empty and not exceed 10,000 characters.';


--
-- Name: COLUMN event."end"; Type: COMMENT; Schema: vibetype; Owner: ci
--

COMMENT ON COLUMN vibetype.event."end" IS 'The event''s end date and time, with time zone.';


--
-- Name: COLUMN event.feedback_deadline; Type: COMMENT; Schema: vibetype; Owner: ci
--

COMMENT ON COLUMN vibetype.event.feedback_deadline IS 'The point in time from which on only the organizer can change the feedback of the event''s guests. No deadline when `NULL`.';


--
-- Name: COLUMN event.guest_count_maximum; Type: COMMENT; Schema: vibetype; Owner: ci
--

COMMENT ON COLUMN vibetype.event.guest_count_maximum IS 'The event''s maximum guest count. Must be greater than 0.';


--
-- Name: COLUMN event.invitation_text; Type: COMMENT; Schema: vibetype; Owner: ci
--

COMMENT ON COLUMN vibetype.event.invitation_text IS 'The text an organizer shares along with a guest''s invitation link, in place of the default text when not `NULL`. Must be non-empty and not exceed 1,000 characters.

Curly braces may only open one of the placeholders `{event}`, `{link}`, `{name}`, `{organizer}` and `{start}`, which the client replaces with the event''s name, the invitation link, the guest''s name, the organizer''s name and the event''s start.';


--
-- Name: COLUMN event.is_archived; Type: COMMENT; Schema: vibetype; Owner: ci
--

COMMENT ON COLUMN vibetype.event.is_archived IS 'Indicates whether the event is archived.';


--
-- Name: COLUMN event.is_in_person; Type: COMMENT; Schema: vibetype; Owner: ci
--

COMMENT ON COLUMN vibetype.event.is_in_person IS 'Indicates whether the event takes place in person.';


--
-- Name: COLUMN event.is_remote; Type: COMMENT; Schema: vibetype; Owner: ci
--

COMMENT ON COLUMN vibetype.event.is_remote IS 'Indicates whether the event takes place remotely.';


--
-- Name: COLUMN event.name; Type: COMMENT; Schema: vibetype; Owner: ci
--

COMMENT ON COLUMN vibetype.event.name IS 'The event''s name. Must be non-empty and not exceed 100 characters.';


--
-- Name: COLUMN event.published_at; Type: COMMENT; Schema: vibetype; Owner: ci
--

COMMENT ON COLUMN vibetype.event.published_at IS 'The timestamp from which the event is published. An event without one is a draft and one with a future timestamp is scheduled; until then only its organizer can see it.';


--
-- Name: COLUMN event.slug; Type: COMMENT; Schema: vibetype; Owner: ci
--

COMMENT ON COLUMN vibetype.event.slug IS 'The event''s name, slugified. Must be alphanumeric with hyphens and not exceed 100 characters.';


--
-- Name: COLUMN event.start; Type: COMMENT; Schema: vibetype; Owner: ci
--

COMMENT ON COLUMN vibetype.event.start IS 'The event''s start date and time, with time zone.';


--
-- Name: COLUMN event.time_zone; Type: COMMENT; Schema: vibetype; Owner: ci
--

COMMENT ON COLUMN vibetype.event.time_zone IS 'The time zone in which the event takes place, in IANA format, e.g. `Europe/Berlin` or `America/New_York`. Its start and end are shown in it, so that they read the same for every viewer.';


--
-- Name: COLUMN event.url; Type: COMMENT; Schema: vibetype; Owner: ci
--

COMMENT ON COLUMN vibetype.event.url IS 'The event''s unified resource locator. Must start with "https://" and not exceed 2,000 characters.';


--
-- Name: COLUMN event.visibility; Type: COMMENT; Schema: vibetype; Owner: ci
--

COMMENT ON COLUMN vibetype.event.visibility IS 'The event''s visibility.';


--
-- Name: COLUMN event.created_at; Type: COMMENT; Schema: vibetype; Owner: ci
--

COMMENT ON COLUMN vibetype.event.created_at IS '@behavior -insert -update
Timestamp of when the event was created, defaults to the current timestamp.';


--
-- Name: COLUMN event.created_by; Type: COMMENT; Schema: vibetype; Owner: ci
--

COMMENT ON COLUMN vibetype.event.created_by IS 'The event creator''s id.';


--
-- Name: COLUMN event.guest_count; Type: COMMENT; Schema: vibetype; Owner: ci
--

COMMENT ON COLUMN vibetype.event.guest_count IS '@behavior -insert -update
The number of seats taken at the event, each guest taking one plus their approved companions, maintained by triggers on the guest table.';


--
-- Name: COLUMN event.guest_count_accepted; Type: COMMENT; Schema: vibetype; Owner: ci
--

COMMENT ON COLUMN vibetype.event.guest_count_accepted IS '@behavior -insert -update
The number of seats taken by guests whose effective feedback is accepted, the organizer''s override taking precedence, each such guest taking one plus their approved companions, maintained by triggers on the guest table.';


--
-- Name: COLUMN event.effective_end; Type: COMMENT; Schema: vibetype; Owner: ci
--

COMMENT ON COLUMN vibetype.event.effective_end IS '@behavior -*
The event''s end date and time, falling back to its start when no explicit end is set.';


--
-- Name: event_by_attendance_id(uuid); Type: FUNCTION; Schema: vibetype; Owner: ci
--

CREATE FUNCTION vibetype.event_by_attendance_id(attendance_id uuid) RETURNS vibetype.event
    LANGUAGE sql STABLE STRICT SECURITY DEFINER
    SET search_path TO 'pg_catalog', 'public', 'pg_temp'
    AS $$
  SELECT e.*
  FROM vibetype.event e
  JOIN vibetype.guest g ON g.event_id = e.id
  JOIN vibetype.attendance a ON a.guest_id = g.id
  WHERE a.id = event_by_attendance_id.attendance_id
    AND (e.published_at <= CURRENT_TIMESTAMP OR e.created_by = vibetype.invoker_account_id())
$$;


ALTER FUNCTION vibetype.event_by_attendance_id(attendance_id uuid) OWNER TO ci;

--
-- Name: FUNCTION event_by_attendance_id(attendance_id uuid); Type: COMMENT; Schema: vibetype; Owner: ci
--

COMMENT ON FUNCTION vibetype.event_by_attendance_id(attendance_id uuid) IS 'Returns the event associated with the given attendance ID, unless it is a draft or scheduled and not organized by the invoker.';


--
-- Name: event_by_invitation_link(uuid); Type: FUNCTION; Schema: vibetype; Owner: ci
--

CREATE FUNCTION vibetype.event_by_invitation_link(invitation_link_id uuid) RETURNS vibetype.event
    LANGUAGE sql STABLE STRICT SECURITY DEFINER
    SET search_path TO 'pg_catalog', 'public', 'pg_temp'
    AS $$
  SELECT e.*
  FROM vibetype.event_invitation_link l
  JOIN vibetype.event e ON e.id = l.event_id
  WHERE l.id = event_by_invitation_link.invitation_link_id
    AND (e.published_at <= CURRENT_TIMESTAMP OR e.created_by = vibetype.invoker_account_id())
    AND e.created_by <> ALL (vibetype_private.account_block_ids());
$$;


ALTER FUNCTION vibetype.event_by_invitation_link(invitation_link_id uuid) OWNER TO ci;

--
-- Name: FUNCTION event_by_invitation_link(invitation_link_id uuid); Type: COMMENT; Schema: vibetype; Owner: ci
--

COMMENT ON FUNCTION vibetype.event_by_invitation_link(invitation_link_id uuid) IS 'Returns the event a general invitation link invites to, also when it is private, unless the link was deleted, the event is a draft or scheduled and not organized by the invoker, or its organizer is involved in a block with the invoker.';


--
-- Name: event_delete(uuid, text); Type: FUNCTION; Schema: vibetype; Owner: ci
--

CREATE FUNCTION vibetype.event_delete(id uuid, password text) RETURNS vibetype.event
    LANGUAGE plpgsql STRICT SECURITY DEFINER
    SET search_path TO 'pg_catalog', 'public', 'pg_temp'
    AS $$
DECLARE
  _current_account_id UUID;
  _event_deleted vibetype.event;
BEGIN
  _current_account_id := current_setting('jwt.claims.sub')::UUID;

  IF (EXISTS (SELECT 1 FROM vibetype_private.account WHERE account.id = _current_account_id AND account.password_hash = public.crypt(event_delete.password, account.password_hash))) THEN
    DELETE
      FROM vibetype.event
      WHERE
            "event".id = event_delete.id
        AND "event".created_by = _current_account_id
      RETURNING * INTO _event_deleted;

    IF (_event_deleted IS NULL) THEN
      RAISE 'Event not found!' USING ERRCODE = 'no_data_found';
    ELSE
      RETURN _event_deleted;
    END IF;
  ELSE
    RAISE 'Account with given password not found!' USING ERRCODE = 'invalid_password';
  END IF;
END;
$$;


ALTER FUNCTION vibetype.event_delete(id uuid, password text) OWNER TO ci;

--
-- Name: FUNCTION event_delete(id uuid, password text); Type: COMMENT; Schema: vibetype; Owner: ci
--

COMMENT ON FUNCTION vibetype.event_delete(id uuid, password text) IS 'Allows to delete an event.\n\nError codes:\n- **P0002** when the event was not found.\n- **28P01** when the account with the given password was not found.';


--
-- Name: event_guest_count_maximum(uuid); Type: FUNCTION; Schema: vibetype; Owner: ci
--

CREATE FUNCTION vibetype.event_guest_count_maximum(event_id uuid) RETURNS integer
    LANGUAGE sql STABLE STRICT SECURITY DEFINER
    SET search_path TO 'pg_catalog', 'public', 'pg_temp'
    AS $$
  SELECT e.guest_count_maximum
  FROM vibetype.event e
  WHERE
    e.id = event_guest_count_maximum.event_id
    AND (
      -- Event organized by invoker
      e.created_by = vibetype.invoker_account_id()
      -- Or event is published and accessible (public, invited, or has claimed attendance)
      OR (
        e.published_at <= CURRENT_TIMESTAMP
        AND (
          (
            e.visibility = 'public'
            AND (e.guest_count_maximum IS NULL OR e.guest_count_maximum > e.guest_count)
            AND NOT EXISTS (SELECT 1 FROM unnest(vibetype_private.account_block_ids()) AS b WHERE b = e.created_by)
          )
          OR e.id = ANY(vibetype_private.events_invited())
          OR e.id = ANY(vibetype_private.events_with_claimed_attendance())
        )
      )
    );
$$;


ALTER FUNCTION vibetype.event_guest_count_maximum(event_id uuid) OWNER TO ci;

--
-- Name: FUNCTION event_guest_count_maximum(event_id uuid); Type: COMMENT; Schema: vibetype; Owner: ci
--

COMMENT ON FUNCTION vibetype.event_guest_count_maximum(event_id uuid) IS 'Add a function that returns the maximum guest count of an accessible event.';


--
-- Name: event_invitation_link_redeem(uuid, text, text); Type: FUNCTION; Schema: vibetype; Owner: ci
--

CREATE FUNCTION vibetype.event_invitation_link_redeem(invitation_link_id uuid, email_address text DEFAULT NULL::text, first_name text DEFAULT NULL::text) RETURNS uuid
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'pg_catalog', 'public', 'pg_temp'
    AS $$
DECLARE
  _account_id UUID := vibetype.invoker_account_id();
  _contact_id UUID;
  _event_created_by UUID;
  _event_effective_end TIMESTAMP WITH TIME ZONE;
  _event_id UUID;
  _event_published_at TIMESTAMP WITH TIME ZONE;
  _guest_id UUID;
BEGIN
  SELECT e.id, e.created_by, e.effective_end, e.published_at
  INTO _event_id, _event_created_by, _event_effective_end, _event_published_at
  FROM vibetype.event_by_invitation_link(event_invitation_link_redeem.invitation_link_id) e;

  IF _event_id IS NULL OR _event_published_at IS NULL OR _event_published_at > CURRENT_TIMESTAMP THEN
    RAISE 'The invitation link does not exist.' USING ERRCODE = 'VTILN';
  END IF;

  IF _event_effective_end <= CURRENT_TIMESTAMP THEN
    RAISE 'The event has ended.' USING ERRCODE = 'VTEEN';
  END IF;

  IF _account_id IS NOT NULL THEN
    SELECT c.id INTO _contact_id
    FROM vibetype.contact c
    WHERE c.created_by = _account_id
      AND c.account_id = _account_id;

    SELECT g.id INTO _guest_id
    FROM vibetype.guest g
    WHERE g.event_id = _event_id
      AND g.contact_id = _contact_id;

    IF _guest_id IS NOT NULL THEN
      RETURN _guest_id;
    END IF;
  ELSE
    IF event_invitation_link_redeem.email_address IS NULL OR event_invitation_link_redeem.first_name IS NULL THEN
      RAISE 'An email address and a first name are required without an account.' USING ERRCODE = 'VTIDM';
    END IF;

    -- A new contact every time, as reusing one by its email address would hand its guests and details to whoever types that address.
    INSERT INTO vibetype.contact (created_by, email_addresses, first_name)
    VALUES (_event_created_by, ARRAY[event_invitation_link_redeem.email_address], event_invitation_link_redeem.first_name)
    RETURNING id INTO _contact_id;
  END IF;

  INSERT INTO vibetype.guest (contact_id, event_id, feedback)
  VALUES (_contact_id, _event_id, 'accepted')
  RETURNING id INTO _guest_id;

  RETURN _guest_id;
END;
$$;


ALTER FUNCTION vibetype.event_invitation_link_redeem(invitation_link_id uuid, email_address text, first_name text) OWNER TO ci;

--
-- Name: FUNCTION event_invitation_link_redeem(invitation_link_id uuid, email_address text, first_name text); Type: COMMENT; Schema: vibetype; Owner: ci
--

COMMENT ON FUNCTION vibetype.event_invitation_link_redeem(invitation_link_id uuid, email_address text, first_name text) IS '@turnstileProtected
Joins the event of a general invitation link as a guest who accepted, and returns the guest''s id. An account joins with its own contact and gets its existing guest back if it already joined. Without an account, the email address and first name become a new contact of the organizer.

Error codes:
- **VTILN** when the invitation link does not exist or its event is a draft or not yet published.
- **VTEEN** when the event has ended.
- **VTFDP** when the event''s feedback deadline has passed.
- **VTIDM** when an email address or first name is missing without an account.
- **VTGCM** when the event''s maximum guest count is reached.';


--
-- Name: event_nearby(double precision, double precision, double precision, boolean); Type: FUNCTION; Schema: vibetype; Owner: ci
--

CREATE FUNCTION vibetype.event_nearby(latitude double precision, longitude double precision, radius double precision, include_ended boolean DEFAULT false) RETURNS SETOF vibetype.event
    LANGUAGE sql STABLE
    AS $$
  SELECT e.*
  FROM vibetype.event_nearby_match(event_nearby.latitude, event_nearby.longitude, event_nearby.radius) m
  JOIN vibetype.event e ON e.id = m.event_id
  WHERE
    COALESCE(event_nearby.include_ended, false)
    OR e.effective_end >= now()
  ORDER BY
    m.distance,
    e.id;
$$;


ALTER FUNCTION vibetype.event_nearby(latitude double precision, longitude double precision, radius double precision, include_ended boolean) OWNER TO ci;

--
-- Name: FUNCTION event_nearby(latitude double precision, longitude double precision, radius double precision, include_ended boolean); Type: COMMENT; Schema: vibetype; Owner: ci
--

COMMENT ON FUNCTION vibetype.event_nearby(latitude double precision, longitude double precision, radius double precision, include_ended boolean) IS 'Lists public, published (not draft or scheduled), non-archived in-person events within the given radius in meters around the given coordinates, nearest first. Events that have ended are left out unless `include_ended` is true. Following RFC 5545, an event without an end ends at its start. Ordering is fully deterministic, so paginate through results via the GraphQL connection arguments rather than assuming a fixed result size.';


--
-- Name: event_nearby_match(double precision, double precision, double precision); Type: FUNCTION; Schema: vibetype; Owner: ci
--

CREATE FUNCTION vibetype.event_nearby_match(latitude double precision, longitude double precision, radius double precision) RETURNS TABLE(event_id uuid, distance double precision)
    LANGUAGE sql STABLE STRICT SECURITY DEFINER
    SET search_path TO 'pg_catalog', 'public', 'pg_temp'
    AS $$
  WITH _origin AS MATERIALIZED (
    SELECT ST_Point(event_nearby_match.longitude, event_nearby_match.latitude, 4326)::geography AS location
  )
  SELECT
    e.id,
    ST_Distance(a.location, o.location)
  FROM _origin o
  JOIN vibetype.address a
    ON ST_DWithin(a.location, o.location, event_nearby_match.radius)
  JOIN vibetype.event e
    ON e.address_id = a.id
  WHERE
    e.visibility = 'public'
    AND e.published_at <= CURRENT_TIMESTAMP
    AND NOT e.is_archived
    AND e.is_in_person;
$$;


ALTER FUNCTION vibetype.event_nearby_match(latitude double precision, longitude double precision, radius double precision) OWNER TO ci;

--
-- Name: FUNCTION event_nearby_match(latitude double precision, longitude double precision, radius double precision); Type: COMMENT; Schema: vibetype; Owner: ci
--

COMMENT ON FUNCTION vibetype.event_nearby_match(latitude double precision, longitude double precision, radius double precision) IS '@behavior -*
Returns ids of public, published (not draft or scheduled), non-archived, in-person events located within the given radius in meters around the given coordinates, with their distance in meters.';


--
-- Name: event_search(text, boolean); Type: FUNCTION; Schema: vibetype; Owner: ci
--

CREATE FUNCTION vibetype.event_search(query text, include_ended boolean DEFAULT false) RETURNS SETOF vibetype.event
    LANGUAGE sql STABLE
    AS $$
  -- Falls back to trigram similarity on the name for typo tolerance, alongside the prefix match from event_search_rank().
  -- The caller does not need to know (or guess) which language a given event was authored in; see vibetype_private.event_search_vector and the trigger that populates it.
  SELECT e.*
  FROM vibetype.event_search_match(event_search.query) m
  JOIN vibetype.event e ON e.id = m.event_id
  WHERE
    COALESCE(event_search.include_ended, false)
    OR e.effective_end >= now()
  ORDER BY
    m.score DESC,
    e.id;
$$;


ALTER FUNCTION vibetype.event_search(query text, include_ended boolean) OWNER TO ci;

--
-- Name: FUNCTION event_search(query text, include_ended boolean); Type: COMMENT; Schema: vibetype; Owner: ci
--

COMMENT ON FUNCTION vibetype.event_search(query text, include_ended boolean) IS 'Searches events by name and description. Matches by prefix so partial words match as the user types, and falls back to trigram similarity on the name for typo tolerance. Events that have ended are left out unless `include_ended` is true. Following RFC 5545, an event without an end ends at its start. Ordering is fully deterministic, so paginate through results via the GraphQL connection arguments rather than assuming a fixed result size.';


--
-- Name: event_search_match(text); Type: FUNCTION; Schema: vibetype; Owner: ci
--

CREATE FUNCTION vibetype.event_search_match(query text) RETURNS TABLE(event_id uuid, score real)
    LANGUAGE sql STABLE STRICT SECURITY DEFINER
    SET search_path TO 'pg_catalog', 'public', 'pg_temp'
    AS $$
  -- The two candidate sources are combined with UNION ALL, not an OR condition, so each can use its own index.
  WITH _candidate AS (
    SELECT r.event_id, r.rank FROM vibetype.event_search_rank(event_search_match.query) r
    UNION ALL
    SELECT e.id, 0::REAL FROM vibetype.event e WHERE e.name % event_search_match.query
  ),
  _best AS (
    SELECT event_id, MAX(rank) AS rank FROM _candidate GROUP BY event_id
  )
  SELECT
    e.id,
    GREATEST(b.rank, similarity(e.name, event_search_match.query))
  FROM _best b
  JOIN vibetype.event e ON e.id = b.event_id;
$$;


ALTER FUNCTION vibetype.event_search_match(query text) OWNER TO ci;

--
-- Name: FUNCTION event_search_match(query text); Type: COMMENT; Schema: vibetype; Owner: ci
--

COMMENT ON FUNCTION vibetype.event_search_match(query text) IS '@behavior -*
Returns ids of events matching the given query by prefix or by name trigram similarity, with their relevance score.';


--
-- Name: event_search_rank(text); Type: FUNCTION; Schema: vibetype; Owner: ci
--

CREATE FUNCTION vibetype.event_search_rank(query text) RETURNS TABLE(event_id uuid, rank real)
    LANGUAGE sql STABLE STRICT SECURITY DEFINER
    SET search_path TO 'pg_catalog', 'public', 'pg_temp'
    AS $$
  -- Each text search configuration's tsquery is built once per call in a materialized CTE, not per row.
  -- The `@@` condition on the tsquery column of the CTE row stays a parameterized GIN index condition on search_vector inside the nested loop; the ts_config equality then only filters the rows the index returned, instead of scanning the whole primary key.
  -- The list of configs tried is static rather than derived the same way the vector-populating trigger does; revisit if more (non-'simple') configurations are added, and keep event_search_rank_configs_covered's test in sync.
  WITH _q AS MATERIALIZED (
    SELECT
      c.ts_config,
      vibetype_private.tsquery_prefix(c.ts_config, event_search_rank.query) AS tsquery
    FROM (VALUES ('german'::regconfig), ('english'::regconfig), ('simple'::regconfig)) AS c(ts_config)
  )
  SELECT
    esv.event_id,
    MAX(ts_rank_cd(esv.search_vector, _q.tsquery)) AS rank
  FROM _q
  JOIN vibetype_private.event_search_vector esv
    ON esv.search_vector @@ _q.tsquery
    AND esv.ts_config = _q.ts_config
  GROUP BY esv.event_id;
$$;


ALTER FUNCTION vibetype.event_search_rank(query text) OWNER TO ci;

--
-- Name: FUNCTION event_search_rank(query text); Type: COMMENT; Schema: vibetype; Owner: ci
--

COMMENT ON FUNCTION vibetype.event_search_rank(query text) IS '@behavior -*
Returns event ids matching the given query by prefix, across every text search configuration event_search_vector rows are stored in, with their relevance rank.';


--
-- Name: friendship_request(uuid); Type: FUNCTION; Schema: vibetype; Owner: ci
--

CREATE FUNCTION vibetype.friendship_request(account_id uuid) RETURNS vibetype.friendship_status
    LANGUAGE plpgsql STRICT SECURITY DEFINER
    SET search_path TO 'pg_catalog', 'public', 'pg_temp'
    AS $$
DECLARE
  _a_account_id UUID;
  _b_account_id UUID;
  _existing vibetype.friendship;
  _invoker_account_id UUID := vibetype.invoker_account_id();
BEGIN
  IF (_invoker_account_id IS NULL) THEN
    RAISE 'Unauthenticated!' USING ERRCODE = 'insufficient_privilege';
  END IF;

  IF (friendship_request.account_id = _invoker_account_id) THEN
    RAISE 'You cannot request a friendship with yourself!' USING ERRCODE = 'VTFSR';
  END IF;

  IF (friendship_request.account_id = ANY(vibetype_private.account_block_ids())) THEN
    RETURN NULL;
  END IF;

  IF (_invoker_account_id < friendship_request.account_id) THEN
    _a_account_id := _invoker_account_id;
    _b_account_id := friendship_request.account_id;
  ELSE
    _a_account_id := friendship_request.account_id;
    _b_account_id := _invoker_account_id;
  END IF;

  SELECT * INTO _existing FROM vibetype.friendship WHERE a_account_id = _a_account_id AND b_account_id = _b_account_id;

  IF (FOUND) THEN
    IF (_existing.status = 'requested' AND _existing.created_by <> _invoker_account_id) THEN
      UPDATE vibetype.friendship SET status = 'accepted' WHERE id = _existing.id;
      RETURN 'accepted'::vibetype.friendship_status;
    END IF;

    RETURN _existing.status;
  END IF;

  INSERT INTO vibetype.friendship (a_account_id, b_account_id, created_by)
  VALUES (_a_account_id, _b_account_id, _invoker_account_id);

  RETURN 'requested'::vibetype.friendship_status;
END;
$$;


ALTER FUNCTION vibetype.friendship_request(account_id uuid) OWNER TO ci;

--
-- Name: FUNCTION friendship_request(account_id uuid); Type: COMMENT; Schema: vibetype; Owner: ci
--

COMMENT ON FUNCTION vibetype.friendship_request(account_id uuid) IS 'Requests a friendship with the given account, or accepts the account''s own request to the invoker, and returns the resulting status. Returns `NULL` without creating anything when either side blocked the other.\n\nError codes:\n- **VTFSR** when the account is the invoker.';


--
-- Name: friendship_request_by_attendance(uuid); Type: FUNCTION; Schema: vibetype; Owner: ci
--

CREATE FUNCTION vibetype.friendship_request_by_attendance(attendance_id uuid) RETURNS vibetype.friendship_status
    LANGUAGE plpgsql STRICT SECURITY DEFINER
    SET search_path TO 'pg_catalog', 'public', 'pg_temp'
    AS $$
DECLARE
  _contact_account_id UUID;
  _contact_created_by UUID;
  _contact_id UUID;
  _event_created_by UUID;
  _invoker_account_id UUID := vibetype.invoker_account_id();
BEGIN
  IF (_invoker_account_id IS NULL) THEN
    RAISE 'Unauthenticated!' USING ERRCODE = 'insufficient_privilege';
  END IF;

  IF (
    NOT EXISTS (
      SELECT 1
      FROM json_array_elements_text(COALESCE(NULLIF(current_setting('jwt.claims.attendances', true), ''), '[]')::json) AS claimed
      WHERE claimed = friendship_request_by_attendance.attendance_id::TEXT
    )
  ) THEN
    RAISE 'Attendance not accessible!' USING ERRCODE = 'no_data_found';
  END IF;

  SELECT contact.account_id, contact.created_by, contact.id, event.created_by
  INTO _contact_account_id, _contact_created_by, _contact_id, _event_created_by
  FROM vibetype.attendance
  JOIN vibetype.guest ON guest.id = attendance.guest_id
  JOIN vibetype.event ON event.id = guest.event_id
  JOIN vibetype.contact ON contact.id = guest.contact_id
  WHERE attendance.id = friendship_request_by_attendance.attendance_id;

  IF (NOT FOUND) THEN
    RAISE 'Attendance not accessible!' USING ERRCODE = 'no_data_found';
  END IF;

  IF (
    _event_created_by = ANY(vibetype_private.account_block_ids())
    OR _contact_created_by = ANY(vibetype_private.account_block_ids())
  ) THEN
    RETURN NULL;
  END IF;

  IF (_contact_account_id IS NOT NULL) THEN
    RETURN vibetype.friendship_request(_contact_account_id);
  END IF;

  INSERT INTO vibetype_private.friendship_pending (account_id, contact_id)
  VALUES (_invoker_account_id, _contact_id)
  ON CONFLICT DO NOTHING;

  RETURN NULL;
END;
$$;


ALTER FUNCTION vibetype.friendship_request_by_attendance(attendance_id uuid) OWNER TO ci;

--
-- Name: FUNCTION friendship_request_by_attendance(attendance_id uuid); Type: COMMENT; Schema: vibetype; Owner: ci
--

COMMENT ON FUNCTION vibetype.friendship_request_by_attendance(attendance_id uuid) IS 'Requests a friendship with the guest behind an attendance of the session''s attendance claims, without revealing the guest''s contact. Stores a pending request when the guest has no account yet, which becomes a friendship request once the contact is linked to an account. Returns `NULL` for a pending request or when either side blocked the other.\n\nError codes:\n- **P0002** when the attendance is not in the attendance claims.\n- **VTFSR** when the guest is the invoker.';


--
-- Name: friendship_status_by_attendance(uuid); Type: FUNCTION; Schema: vibetype; Owner: ci
--

CREATE FUNCTION vibetype.friendship_status_by_attendance(attendance_id uuid) RETURNS vibetype.friendship_status
    LANGUAGE plpgsql STABLE STRICT SECURITY DEFINER
    SET search_path TO 'pg_catalog', 'public', 'pg_temp'
    AS $$
DECLARE
  _contact_account_id UUID;
  _contact_created_by UUID;
  _contact_id UUID;
  _event_created_by UUID;
  _invoker_account_id UUID := vibetype.invoker_account_id();
BEGIN
  IF (_invoker_account_id IS NULL) THEN
    RAISE 'Unauthenticated!' USING ERRCODE = 'insufficient_privilege';
  END IF;

  IF (
    NOT EXISTS (
      SELECT 1
      FROM json_array_elements_text(COALESCE(NULLIF(current_setting('jwt.claims.attendances', true), ''), '[]')::json) AS claimed
      WHERE claimed = friendship_status_by_attendance.attendance_id::TEXT
    )
  ) THEN
    RAISE 'Attendance not accessible!' USING ERRCODE = 'no_data_found';
  END IF;

  SELECT contact.account_id, contact.created_by, contact.id, event.created_by
  INTO _contact_account_id, _contact_created_by, _contact_id, _event_created_by
  FROM vibetype.attendance
  JOIN vibetype.guest ON guest.id = attendance.guest_id
  JOIN vibetype.event ON event.id = guest.event_id
  JOIN vibetype.contact ON contact.id = guest.contact_id
  WHERE attendance.id = friendship_status_by_attendance.attendance_id;

  IF (NOT FOUND) THEN
    RAISE 'Attendance not accessible!' USING ERRCODE = 'no_data_found';
  END IF;

  IF (
    _event_created_by = ANY(vibetype_private.account_block_ids())
    OR _contact_created_by = ANY(vibetype_private.account_block_ids())
    OR _contact_account_id = ANY(vibetype_private.account_block_ids())
  ) THEN
    RETURN NULL;
  END IF;

  IF (_contact_account_id IS NOT NULL) THEN
    RETURN (
      SELECT status
      FROM vibetype.friendship
      WHERE a_account_id = LEAST(_invoker_account_id, _contact_account_id)
        AND b_account_id = GREATEST(_invoker_account_id, _contact_account_id)
    );
  END IF;

  IF (EXISTS (SELECT 1 FROM vibetype_private.friendship_pending WHERE account_id = _invoker_account_id AND contact_id = _contact_id)) THEN
    RETURN 'requested'::vibetype.friendship_status;
  END IF;

  RETURN NULL;
END;
$$;


ALTER FUNCTION vibetype.friendship_status_by_attendance(attendance_id uuid) OWNER TO ci;

--
-- Name: FUNCTION friendship_status_by_attendance(attendance_id uuid); Type: COMMENT; Schema: vibetype; Owner: ci
--

COMMENT ON FUNCTION vibetype.friendship_status_by_attendance(attendance_id uuid) IS 'Returns the invoker''s friendship status with the guest behind an attendance of the session''s attendance claims, `requested` for a pending request and `NULL` otherwise.\n\nError codes:\n- **P0002** when the attendance is not in the attendance claims.';


--
-- Name: guest_claim_array(); Type: FUNCTION; Schema: vibetype; Owner: ci
--

CREATE FUNCTION vibetype.guest_claim_array() RETURNS uuid[]
    LANGUAGE sql STABLE STRICT SECURITY DEFINER
    SET search_path TO 'pg_catalog', 'public', 'pg_temp'
    AS $$
  WITH
  _claimed_guest_ids AS (
    SELECT json_array_elements_text(NULLIF(current_setting('jwt.claims.guests', true), '')::json)::UUID AS id
  ),
  _blocked AS MATERIALIZED (
    SELECT vibetype_private.account_block_ids() AS ids
    WHERE EXISTS (SELECT 1 FROM _claimed_guest_ids)
  ),
  _accessible_guests AS (
    SELECT guest.id
    FROM _claimed_guest_ids claimed
    INNER JOIN vibetype.guest ON guest.id = claimed.id
    INNER JOIN vibetype.event ON event.id = guest.event_id
    INNER JOIN vibetype.contact ON contact.id = guest.contact_id,
    _blocked
    WHERE NOT (event.created_by = ANY(_blocked.ids))
      AND NOT (contact.created_by = ANY(_blocked.ids))
      AND (contact.account_id IS NULL OR NOT (contact.account_id = ANY(_blocked.ids)))
  )
  SELECT COALESCE(array_agg(id), ARRAY[]::UUID[])
  FROM _accessible_guests;
$$;


ALTER FUNCTION vibetype.guest_claim_array() OWNER TO ci;

--
-- Name: FUNCTION guest_claim_array(); Type: COMMENT; Schema: vibetype; Owner: ci
--

COMMENT ON FUNCTION vibetype.guest_claim_array() IS 'Returns the current guest claims as UUID array.';


--
-- Name: guest_contact_ids(); Type: FUNCTION; Schema: vibetype; Owner: ci
--

CREATE FUNCTION vibetype.guest_contact_ids() RETURNS TABLE(contact_id uuid)
    LANGUAGE sql STABLE STRICT SECURITY DEFINER
    SET search_path TO 'pg_catalog', 'public', 'pg_temp'
    AS $$
  WITH _blocked AS MATERIALIZED (
    SELECT vibetype_private.account_block_ids() AS ids
  )
  -- get all contacts of guests
  SELECT g.contact_id
  FROM vibetype.guest g
  WHERE g.id IN (
    -- that are known through a guest claim
    SELECT unnest(vibetype.guest_claim_array())
    UNION ALL
    -- or for events organized by the invoker, omitting contacts created by or pointing at a blocked account
    SELECT g_own.id
    FROM vibetype.event e
    JOIN vibetype.guest g_own ON g_own.event_id = e.id
    JOIN vibetype.contact c ON c.id = g_own.contact_id,
    _blocked
    WHERE e.created_by = vibetype.invoker_account_id()
      AND NOT (c.created_by = ANY (_blocked.ids))
      AND (c.account_id IS NULL OR NOT (c.account_id = ANY (_blocked.ids)))
  );
$$;


ALTER FUNCTION vibetype.guest_contact_ids() OWNER TO ci;

--
-- Name: FUNCTION guest_contact_ids(); Type: COMMENT; Schema: vibetype; Owner: ci
--

COMMENT ON FUNCTION vibetype.guest_contact_ids() IS 'Returns contact ids that are accessible through guests.';


--
-- Name: guest_count(uuid); Type: FUNCTION; Schema: vibetype; Owner: ci
--

CREATE FUNCTION vibetype.guest_count(event_id uuid) RETURNS integer
    LANGUAGE sql STABLE STRICT SECURITY DEFINER
    SET search_path TO 'pg_catalog', 'public', 'pg_temp'
    AS $$
  SELECT COALESCE(SUM(1 + companion_count), 0)::INTEGER FROM vibetype.guest WHERE guest.event_id = guest_count.event_id;
$$;


ALTER FUNCTION vibetype.guest_count(event_id uuid) OWNER TO ci;

--
-- Name: FUNCTION guest_count(event_id uuid); Type: COMMENT; Schema: vibetype; Owner: ci
--

COMMENT ON FUNCTION vibetype.guest_count(event_id uuid) IS 'Returns the number of seats taken for an event: each guest plus their approved companions.';


--
-- Name: invite(uuid, text); Type: FUNCTION; Schema: vibetype; Owner: ci
--

CREATE FUNCTION vibetype.invite(guest_id uuid, language text) RETURNS void
    LANGUAGE plpgsql STRICT SECURITY DEFINER
    SET search_path TO 'pg_catalog', 'public', 'pg_temp'
    AS $$
DECLARE
  _contact RECORD;
  _email_address TEXT;
  _event RECORD;
  _event_creator_display_name TEXT;
  _event_creator_profile_picture_upload_id UUID;
  _event_creator_profile_picture_upload_storage_key TEXT;
  _event_creator_username TEXT;
  _guest RECORD;
BEGIN
  -- Guest UUID
  SELECT * INTO _guest FROM vibetype.guest WHERE guest.id = invite.guest_id;

  IF (
    _guest IS NULL
    OR
    NOT EXISTS ( -- Initial validation, every query below is expected to be secure.
      SELECT 1
      FROM vibetype.event e
      WHERE e.id = _guest.event_id
        AND e.created_by = vibetype.invoker_account_id()
    )
  ) THEN
    RAISE 'Guest not accessible!' USING ERRCODE = 'no_data_found';
  END IF;

  -- Event
  SELECT
    id,
    address_id,
    description,
    "end",
    guest_count_maximum,
    is_archived,
    is_in_person,
    is_remote,
    name,
    published_at,
    slug,
    start,
    url,
    visibility,
    created_at,
    created_by
  INTO _event
  FROM vibetype.event
  WHERE "event".id = _guest.event_id;

  IF (_event IS NULL) THEN
    RAISE 'Event not accessible!' USING ERRCODE = 'no_data_found';
  END IF;

  IF (_event.published_at IS NULL OR _event.published_at > CURRENT_TIMESTAMP) THEN
    RAISE 'Cannot invite to an unpublished event!' USING ERRCODE = 'VTEUP';
  END IF;

  -- Contact
  SELECT account_id, email_addresses[1] AS email_address, contact.language, time_zone INTO _contact FROM vibetype.contact WHERE contact.id = _guest.contact_id;

  IF (_contact IS NULL) THEN
    RAISE 'Contact not accessible!' USING ERRCODE = 'no_data_found';
  END IF;

  IF (_contact.account_id IS NULL) THEN
    IF (_contact.email_address IS NULL) THEN
      RAISE 'Contact email address not accessible!' USING ERRCODE = 'no_data_found';
    ELSE
      _email_address := _contact.email_address;
    END IF;
  ELSE
    -- Account
    SELECT email_address INTO _email_address FROM vibetype_private.account WHERE account.id = _contact.account_id;

    IF (_email_address IS NULL) THEN
      RAISE 'Account email address not accessible!' USING ERRCODE = 'no_data_found';
    END IF;
  END IF;

  -- Event creator display name and username
  SELECT display_name, username INTO _event_creator_display_name, _event_creator_username FROM vibetype.account WHERE account.id = _event.created_by;

  -- Event creator profile picture storage key
  SELECT upload_id INTO _event_creator_profile_picture_upload_id FROM vibetype.profile_picture WHERE profile_picture.account_id = _event.created_by;
  SELECT storage_key INTO _event_creator_profile_picture_upload_storage_key FROM vibetype.upload WHERE upload.id = _event_creator_profile_picture_upload_id;

  INSERT INTO vibetype_private.notification (channel, payload)
    VALUES (
      'event_invitation',
      jsonb_pretty(jsonb_build_object(
        'data', jsonb_build_object(
          'contact', jsonb_build_object(
            'emailAddress', _email_address,
            'timeZone', _contact.time_zone
          ),
          'event', _event,
          'eventCreatorDisplayName', _event_creator_display_name,
          'eventCreatorProfilePictureUploadStorageKey', _event_creator_profile_picture_upload_storage_key,
          'eventCreatorUsername', _event_creator_username,
          'guest', jsonb_build_object(
            'id', _guest.id
          )
        ),
        'template', jsonb_build_object('language', COALESCE(_contact.language::text, invite.language))
      ))
    );
END;
$$;


ALTER FUNCTION vibetype.invite(guest_id uuid, language text) OWNER TO ci;

--
-- Name: FUNCTION invite(guest_id uuid, language text); Type: COMMENT; Schema: vibetype; Owner: ci
--

COMMENT ON FUNCTION vibetype.invite(guest_id uuid, language text) IS '@behavior -*
Adds a notification for the invitation channel. Not executable by accounts while platform-sent invitation emails are disabled.

Error codes:
- **P0002** when the guest, event, contact, the contact email address, or the account email address is not accessible.
- **VTEUP** when the event is a draft or not yet published.';


--
-- Name: invoker_account_id(); Type: FUNCTION; Schema: vibetype; Owner: ci
--

CREATE FUNCTION vibetype.invoker_account_id() RETURNS uuid
    LANGUAGE sql STABLE
    AS $$
  SELECT NULLIF(current_setting('jwt.claims.sub', true), '')::UUID;
$$;


ALTER FUNCTION vibetype.invoker_account_id() OWNER TO ci;

--
-- Name: FUNCTION invoker_account_id(); Type: COMMENT; Schema: vibetype; Owner: ci
--

COMMENT ON FUNCTION vibetype.invoker_account_id() IS 'Returns the session''s account id.';


--
-- Name: jwt_create(text, text); Type: FUNCTION; Schema: vibetype; Owner: ci
--

CREATE FUNCTION vibetype.jwt_create(username text, password text) RETURNS vibetype.jwt
    LANGUAGE plpgsql STRICT SECURITY DEFINER
    SET search_path TO 'pg_catalog', 'public', 'pg_temp'
    AS $_$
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
$_$;


ALTER FUNCTION vibetype.jwt_create(username text, password text) OWNER TO ci;

--
-- Name: FUNCTION jwt_create(username text, password text); Type: COMMENT; Schema: vibetype; Owner: ci
--

COMMENT ON FUNCTION vibetype.jwt_create(username text, password text) IS '@turnstileProtected
Creates a JWT token that will securely identify an account and give it certain permissions.

Error codes:
- **VTAEV** when the password is correct but the email address has not been verified yet.
- **VTRLE** when too many sign-in attempts failed recently and the next one has to wait.';


--
-- Name: jwt_update(uuid); Type: FUNCTION; Schema: vibetype; Owner: ci
--

CREATE FUNCTION vibetype.jwt_update(jwt_id uuid) RETURNS vibetype.jwt
    LANGUAGE sql STRICT SECURITY DEFINER
    SET search_path TO 'pg_catalog', 'public', 'pg_temp'
    AS $$
  WITH
  _current_time AS (
    SELECT date_trunc('second', CURRENT_TIMESTAMP) AS now
  ),
  _expiry_duration AS (
    SELECT COALESCE(current_setting('vibetype.jwt_expiry_duration', true), '1 day')::INTERVAL AS duration
  ),
  _valid_jwt AS (
    SELECT
      jwt.id,
      jwt.token,
      (jwt.token).sub AS account_id
    FROM vibetype_private.jwt, _current_time
    WHERE jwt.id = jwt_update.jwt_id
      AND (jwt.token).exp >= EXTRACT(EPOCH FROM _current_time.now)
  ),
  _account_activity_update AS (
    UPDATE vibetype_private.account
    SET last_activity = DEFAULT
    WHERE id = (SELECT account_id FROM _valid_jwt)
    RETURNING id
  ),
  _jwt_update AS (
    UPDATE vibetype_private.jwt
    SET
      token.exp = EXTRACT(EPOCH FROM (_current_time.now + _expiry_duration.duration)),
      token.language = (SELECT contact.language FROM vibetype.contact WHERE contact.created_by = jwt.subject AND contact.account_id = jwt.subject)
    FROM _current_time, _expiry_duration
    WHERE jwt.id = (SELECT id FROM _valid_jwt)
    RETURNING token
  )
  SELECT token FROM _jwt_update;
$$;


ALTER FUNCTION vibetype.jwt_update(jwt_id uuid) OWNER TO ci;

--
-- Name: FUNCTION jwt_update(jwt_id uuid); Type: COMMENT; Schema: vibetype; Owner: ci
--

COMMENT ON FUNCTION vibetype.jwt_update(jwt_id uuid) IS 'Refreshes a JWT.';


--
-- Name: jwt_update_attendance_add(uuid); Type: FUNCTION; Schema: vibetype; Owner: ci
--

CREATE FUNCTION vibetype.jwt_update_attendance_add(attendance_id uuid) RETURNS vibetype.jwt
    LANGUAGE sql STRICT SECURITY DEFINER
    SET search_path TO 'pg_catalog', 'public', 'pg_temp'
    AS $$
  WITH
  _current_time AS (
    SELECT date_trunc('second', CURRENT_TIMESTAMP) AS now
  ),
  _expiry_duration AS (
    SELECT COALESCE(current_setting('vibetype.jwt_expiry_duration', true), '1 day')::INTERVAL AS duration
  ),
  _claimed_jwt_id AS (
    SELECT NULLIF(current_setting('jwt.claims.jti', true), '')::UUID AS id
  ),
  _existing_jwt_id AS (
    SELECT
      (SELECT jwt.id FROM vibetype_private.jwt WHERE jwt.id = claimed.id) AS id,
      claimed.id IS NOT NULL AND NOT EXISTS (SELECT 1 FROM vibetype_private.jwt WHERE jwt.id = claimed.id) AS is_ended
    FROM _claimed_jwt_id claimed
  ),
  _jwt_claims AS (
    SELECT
      CASE
        WHEN existing_jwt.id IS NOT NULL THEN
          (SELECT ARRAY(SELECT DISTINCT UNNEST(vibetype.attendance_claim_array() || jwt_update_attendance_add.attendance_id) ORDER BY 1))
        ELSE ARRAY[jwt_update_attendance_add.attendance_id]
      END AS attendance_claims,
      CASE
        WHEN existing_jwt.id IS NOT NULL THEN vibetype.guest_claim_array()
        ELSE NULL
      END AS guest_claims,
      COALESCE(
        CASE WHEN NOT existing_jwt.is_ended THEN NULLIF(current_setting('jwt.claims.exp', true), '')::BIGINT END,
        EXTRACT(EPOCH FROM (_current_time.now + _expiry_duration.duration))
      ) AS expiration,
      COALESCE(existing_jwt.id, gen_random_uuid()) AS token_id,
      COALESCE(CASE WHEN NOT existing_jwt.is_ended THEN NULLIF(current_setting('jwt.claims.role', true), '') END, 'vibetype_anonymous') AS role,
      CASE WHEN NOT existing_jwt.is_ended THEN vibetype.invoker_account_id() END AS account_id,
      CASE WHEN NOT existing_jwt.is_ended THEN NULLIF(current_setting('jwt.claims.username', true), '') END AS username,
      CASE WHEN NOT existing_jwt.is_ended THEN NULLIF(current_setting('jwt.claims.language', true), '')::vibetype.language END AS language
    FROM _existing_jwt_id existing_jwt, _current_time, _expiry_duration
  ),
  _jwt_upsert AS (
    INSERT INTO vibetype_private.jwt (id, token)
    SELECT
      token_id,
      ROW(
        attendance_claims,
        expiration,
        guest_claims,
        token_id,
        role,
        account_id,
        username,
        language
      )::vibetype.jwt
    FROM _jwt_claims
    ON CONFLICT (id) DO UPDATE
    SET token = EXCLUDED.token
    RETURNING token
  )
  SELECT token FROM _jwt_upsert;
$$;


ALTER FUNCTION vibetype.jwt_update_attendance_add(attendance_id uuid) OWNER TO ci;

--
-- Name: FUNCTION jwt_update_attendance_add(attendance_id uuid); Type: COMMENT; Schema: vibetype; Owner: ci
--

COMMENT ON FUNCTION vibetype.jwt_update_attendance_add(attendance_id uuid) IS 'Adds an attendance claim to the current session.';


--
-- Name: jwt_update_guest_add(uuid); Type: FUNCTION; Schema: vibetype; Owner: ci
--

CREATE FUNCTION vibetype.jwt_update_guest_add(guest_id uuid) RETURNS vibetype.jwt
    LANGUAGE sql STRICT SECURITY DEFINER
    SET search_path TO 'pg_catalog', 'public', 'pg_temp'
    AS $$
  WITH
  _current_time AS (
    SELECT date_trunc('second', CURRENT_TIMESTAMP) AS now
  ),
  _expiry_duration AS (
    SELECT COALESCE(current_setting('vibetype.jwt_expiry_duration', true), '1 day')::INTERVAL AS duration
  ),
  _claimed_jwt_id AS (
    SELECT NULLIF(current_setting('jwt.claims.jti', true), '')::UUID AS id
  ),
  _existing_jwt_id AS (
    SELECT
      (SELECT jwt.id FROM vibetype_private.jwt WHERE jwt.id = claimed.id) AS id,
      claimed.id IS NOT NULL AND NOT EXISTS (SELECT 1 FROM vibetype_private.jwt WHERE jwt.id = claimed.id) AS is_ended
    FROM _claimed_jwt_id claimed
  ),
  _jwt_claims AS (
    SELECT
      CASE
        WHEN existing_jwt.id IS NOT NULL THEN vibetype.attendance_claim_array()
        ELSE NULL
      END AS attendance_claims,
      CASE
        WHEN existing_jwt.id IS NOT NULL THEN
          (SELECT ARRAY(SELECT DISTINCT UNNEST(vibetype.guest_claim_array() || jwt_update_guest_add.guest_id) ORDER BY 1))
        ELSE ARRAY[jwt_update_guest_add.guest_id]
      END AS guest_claims,
      COALESCE(
        CASE WHEN NOT existing_jwt.is_ended THEN NULLIF(current_setting('jwt.claims.exp', true), '')::BIGINT END,
        EXTRACT(EPOCH FROM (_current_time.now + _expiry_duration.duration))
      ) AS expiration,
      COALESCE(existing_jwt.id, gen_random_uuid()) AS token_id,
      COALESCE(CASE WHEN NOT existing_jwt.is_ended THEN NULLIF(current_setting('jwt.claims.role', true), '') END, 'vibetype_anonymous') AS role,
      CASE WHEN NOT existing_jwt.is_ended THEN vibetype.invoker_account_id() END AS account_id,
      CASE WHEN NOT existing_jwt.is_ended THEN NULLIF(current_setting('jwt.claims.username', true), '') END AS username,
      CASE WHEN NOT existing_jwt.is_ended THEN NULLIF(current_setting('jwt.claims.language', true), '')::vibetype.language END AS language
    FROM _existing_jwt_id existing_jwt, _current_time, _expiry_duration
  ),
  _jwt_upsert AS (
    INSERT INTO vibetype_private.jwt (id, token)
    SELECT
      token_id,
      ROW(
        attendance_claims,
        expiration,
        guest_claims,
        token_id,
        role,
        account_id,
        username,
        language
      )::vibetype.jwt
    FROM _jwt_claims
    ON CONFLICT (id) DO UPDATE
    SET token = EXCLUDED.token
    RETURNING token
  )
  SELECT token FROM _jwt_upsert;
$$;


ALTER FUNCTION vibetype.jwt_update_guest_add(guest_id uuid) OWNER TO ci;

--
-- Name: FUNCTION jwt_update_guest_add(guest_id uuid); Type: COMMENT; Schema: vibetype; Owner: ci
--

COMMENT ON FUNCTION vibetype.jwt_update_guest_add(guest_id uuid) IS 'Adds a guest claim to the current session.';


--
-- Name: jwt_update_guest_remove(uuid); Type: FUNCTION; Schema: vibetype; Owner: ci
--

CREATE FUNCTION vibetype.jwt_update_guest_remove(guest_id uuid) RETURNS vibetype.jwt
    LANGUAGE sql STRICT SECURITY DEFINER
    SET search_path TO 'pg_catalog', 'public', 'pg_temp'
    AS $$
  WITH
  _current_time AS (
    SELECT date_trunc('second', CURRENT_TIMESTAMP) AS now
  ),
  _expiry_duration AS (
    SELECT COALESCE(current_setting('vibetype.jwt_expiry_duration', true), '1 day')::INTERVAL AS duration
  ),
  _claimed_jwt_id AS (
    SELECT NULLIF(current_setting('jwt.claims.jti', true), '')::UUID AS id
  ),
  _existing_jwt_id AS (
    SELECT
      (SELECT jwt.id FROM vibetype_private.jwt WHERE jwt.id = claimed.id) AS id,
      claimed.id IS NOT NULL AND NOT EXISTS (SELECT 1 FROM vibetype_private.jwt WHERE jwt.id = claimed.id) AS is_ended
    FROM _claimed_jwt_id claimed
  ),
  _jwt_claims AS (
    SELECT
      CASE
        WHEN existing_jwt.id IS NOT NULL THEN vibetype.attendance_claim_array()
        ELSE NULL
      END AS attendance_claims,
      CASE
        WHEN existing_jwt.id IS NOT NULL THEN array_remove(vibetype.guest_claim_array(), jwt_update_guest_remove.guest_id)
        ELSE NULL
      END AS guest_claims,
      COALESCE(
        CASE WHEN NOT existing_jwt.is_ended THEN NULLIF(current_setting('jwt.claims.exp', true), '')::BIGINT END,
        EXTRACT(EPOCH FROM (_current_time.now + _expiry_duration.duration))
      ) AS expiration,
      COALESCE(existing_jwt.id, gen_random_uuid()) AS token_id,
      COALESCE(CASE WHEN NOT existing_jwt.is_ended THEN NULLIF(current_setting('jwt.claims.role', true), '') END, 'vibetype_anonymous') AS role,
      CASE WHEN NOT existing_jwt.is_ended THEN vibetype.invoker_account_id() END AS account_id,
      CASE WHEN NOT existing_jwt.is_ended THEN NULLIF(current_setting('jwt.claims.username', true), '') END AS username,
      CASE WHEN NOT existing_jwt.is_ended THEN NULLIF(current_setting('jwt.claims.language', true), '')::vibetype.language END AS language
    FROM _existing_jwt_id existing_jwt, _current_time, _expiry_duration
  ),
  _jwt_upsert AS (
    INSERT INTO vibetype_private.jwt (id, token)
    SELECT
      token_id,
      ROW(
        attendance_claims,
        expiration,
        guest_claims,
        token_id,
        role,
        account_id,
        username,
        language
      )::vibetype.jwt
    FROM _jwt_claims
    ON CONFLICT (id) DO UPDATE
    SET token = EXCLUDED.token
    RETURNING token
  )
  SELECT token FROM _jwt_upsert;
$$;


ALTER FUNCTION vibetype.jwt_update_guest_remove(guest_id uuid) OWNER TO ci;

--
-- Name: FUNCTION jwt_update_guest_remove(guest_id uuid); Type: COMMENT; Schema: vibetype; Owner: ci
--

COMMENT ON FUNCTION vibetype.jwt_update_guest_remove(guest_id uuid) IS 'Removes a guest claim from the current session.';


--
-- Name: language_iso_full_text_search(vibetype.language); Type: FUNCTION; Schema: vibetype; Owner: ci
--

CREATE FUNCTION vibetype.language_iso_full_text_search(language vibetype.language) RETURNS regconfig
    LANGUAGE sql STABLE
    AS $$
  SELECT
    CASE language
      -- WHEN 'ar' THEN 'arabic'
      -- WHEN 'ca' THEN 'catalan'
      -- WHEN 'da' THEN 'danish'
      WHEN 'de' THEN 'german'
      -- WHEN 'el' THEN 'greek'
      WHEN 'en' THEN 'english'
      -- WHEN 'es' THEN 'spanish'
      -- WHEN 'eu' THEN 'basque'
      -- WHEN 'fi' THEN 'finnish'
      -- WHEN 'fr' THEN 'french'
      -- WHEN 'ga' THEN 'irish'
      -- WHEN 'hi' THEN 'hindi'
      -- WHEN 'hu' THEN 'hungarian'
      -- WHEN 'hy' THEN 'armenian'
      -- WHEN 'id' THEN 'indonesian'
      -- WHEN 'it' THEN 'italian'
      -- WHEN 'lt' THEN 'lithuanian'
      -- WHEN 'ne' THEN 'nepali'
      -- WHEN 'nl' THEN 'dutch'
      -- WHEN 'no' THEN 'norwegian'
      -- WHEN 'pt' THEN 'portuguese'
      -- WHEN 'ro' THEN 'romanian'
      -- WHEN 'ru' THEN 'russian'
      -- WHEN 'sr' THEN 'serbian'
      -- WHEN 'sv' THEN 'swedish'
      -- WHEN 'ta' THEN 'tamil'
      -- WHEN 'tr' THEN 'turkish'
      -- WHEN 'yi' THEN 'yiddish'
      ELSE 'simple'
    END::regconfig;
$$;


ALTER FUNCTION vibetype.language_iso_full_text_search(language vibetype.language) OWNER TO ci;

--
-- Name: FUNCTION language_iso_full_text_search(language vibetype.language); Type: COMMENT; Schema: vibetype; Owner: ci
--

COMMENT ON FUNCTION vibetype.language_iso_full_text_search(language vibetype.language) IS 'Maps an ISO language code to the corresponding PostgreSQL text search configuration. This function returns the appropriate text search configuration for supported languages, such as "german" for "de" and "english" for "en". If the language code is not explicitly handled, the function defaults to the "simple" configuration, which is a basic tokenizer that does not perform stemming or handle stop words. This ensures that full-text search can work with a wide range of languages even if specific optimizations are not available for some.';


--
-- Name: legal_term_change(); Type: FUNCTION; Schema: vibetype; Owner: ci
--

CREATE FUNCTION vibetype.legal_term_change() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
BEGIN
  RAISE EXCEPTION 'Changes to legal terms are not allowed to keep historical integrity. Publish a new version instead.';
  RETURN NULL;
END;
$$;


ALTER FUNCTION vibetype.legal_term_change() OWNER TO ci;

--
-- Name: notification_acknowledge(uuid, boolean); Type: FUNCTION; Schema: vibetype; Owner: ci
--

CREATE FUNCTION vibetype.notification_acknowledge(id uuid, is_acknowledged boolean) RETURNS void
    LANGUAGE plpgsql STRICT SECURITY DEFINER
    SET search_path TO 'pg_catalog', 'public', 'pg_temp'
    AS $$
BEGIN
  IF (EXISTS (SELECT 1 FROM vibetype_private.notification WHERE "notification".id = notification_acknowledge.id)) THEN
    UPDATE vibetype_private.notification SET is_acknowledged = notification_acknowledge.is_acknowledged WHERE "notification".id = notification_acknowledge.id;
  ELSE
    RAISE 'Notification with given id not found!' USING ERRCODE = 'no_data_found';
  END IF;
END;
$$;


ALTER FUNCTION vibetype.notification_acknowledge(id uuid, is_acknowledged boolean) OWNER TO ci;

--
-- Name: FUNCTION notification_acknowledge(id uuid, is_acknowledged boolean); Type: COMMENT; Schema: vibetype; Owner: ci
--

COMMENT ON FUNCTION vibetype.notification_acknowledge(id uuid, is_acknowledged boolean) IS 'Allows to set the acknowledgement state of a notification.\n\nError codes:\n- **P0002** when no notification with the given id is found.';


--
-- Name: profile_picture_set(uuid); Type: FUNCTION; Schema: vibetype; Owner: ci
--

CREATE FUNCTION vibetype.profile_picture_set(upload_id uuid) RETURNS void
    LANGUAGE sql STRICT
    AS $$
  INSERT INTO vibetype.profile_picture(account_id, upload_id)
  VALUES (
    current_setting('jwt.claims.sub')::UUID,
    upload_id
  )
  ON CONFLICT (account_id)
  DO UPDATE SET upload_id = EXCLUDED.upload_id;
$$;


ALTER FUNCTION vibetype.profile_picture_set(upload_id uuid) OWNER TO ci;

--
-- Name: FUNCTION profile_picture_set(upload_id uuid); Type: COMMENT; Schema: vibetype; Owner: ci
--

COMMENT ON FUNCTION vibetype.profile_picture_set(upload_id uuid) IS 'Sets the picture with the given upload id as the invoker''s profile picture.';


--
-- Name: trigger_contact_check_time_zone(); Type: FUNCTION; Schema: vibetype; Owner: ci
--

CREATE FUNCTION vibetype.trigger_contact_check_time_zone() RETURNS trigger
    LANGUAGE plpgsql STRICT SECURITY DEFINER
    SET search_path TO 'pg_catalog', 'public', 'pg_temp'
    AS $$
  BEGIN
    IF NEW.time_zone IS NOT NULL THEN
      IF NOT EXISTS (
        SELECT 1 FROM pg_catalog.pg_timezone_names WHERE name = NEW.time_zone
      ) THEN
        RAISE EXCEPTION 'Invalid time zone: %', NEW.time_zone;
      END IF;
    END IF;

    RETURN NEW;
  END;
$$;


ALTER FUNCTION vibetype.trigger_contact_check_time_zone() OWNER TO ci;

--
-- Name: FUNCTION trigger_contact_check_time_zone(); Type: COMMENT; Schema: vibetype; Owner: ci
--

COMMENT ON FUNCTION vibetype.trigger_contact_check_time_zone() IS 'Validates that the time zone provided in the contact is a valid IANA time zone.';


--
-- Name: trigger_contact_update_account_id(); Type: FUNCTION; Schema: vibetype; Owner: ci
--

CREATE FUNCTION vibetype.trigger_contact_update_account_id() RETURNS trigger
    LANGUAGE plpgsql STRICT SECURITY DEFINER
    SET search_path TO 'pg_catalog', 'public', 'pg_temp'
    AS $$
  BEGIN
    IF (
      -- invoked without account id
      vibetype.invoker_account_id() IS NULL
      OR
      -- invoked with account id
      -- and
      (
        -- updating own account's contact
        OLD.account_id = vibetype.invoker_account_id()
        AND
        OLD.created_by = vibetype.invoker_account_id()
        AND
        (
          -- trying to detach from account
          NEW.account_id IS DISTINCT FROM OLD.account_id
          OR
          NEW.created_by IS DISTINCT FROM OLD.created_by
        )
      )
    ) THEN
      RAISE 'You cannot remove the association of your account''s own contact with your account.' USING ERRCODE = 'foreign_key_violation';
    END IF;

    RETURN NEW;
  END;
$$;


ALTER FUNCTION vibetype.trigger_contact_update_account_id() OWNER TO ci;

--
-- Name: FUNCTION trigger_contact_update_account_id(); Type: COMMENT; Schema: vibetype; Owner: ci
--

COMMENT ON FUNCTION vibetype.trigger_contact_update_account_id() IS 'Prevents invalid updates to contacts.';


--
-- Name: trigger_device_update_fcm_token(); Type: FUNCTION; Schema: vibetype; Owner: ci
--

CREATE FUNCTION vibetype.trigger_device_update_fcm_token() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
BEGIN
  IF NEW.fcm_token IS DISTINCT FROM OLD.fcm_token THEN
    RAISE EXCEPTION 'When updating a device, the FCM token''s value must stay the same. The update only updates the `updated_at` and `updated_by` metadata columns. If you want to update the FCM token for the device, recreate the device with a new FCM token.'
      USING ERRCODE = 'integrity_constraint_violation';
  END IF;
  RETURN NEW;
END;
$$;


ALTER FUNCTION vibetype.trigger_device_update_fcm_token() OWNER TO ci;

--
-- Name: FUNCTION trigger_device_update_fcm_token(); Type: COMMENT; Schema: vibetype; Owner: ci
--

COMMENT ON FUNCTION vibetype.trigger_device_update_fcm_token() IS 'Trigger function to ensure that only the metadata fields `updated_at` and `updated_by` are updated when a device row is modified. Raises an exception if the `fcm_token` value is changed.';


--
-- Name: trigger_event_check_time_zone(); Type: FUNCTION; Schema: vibetype; Owner: ci
--

CREATE FUNCTION vibetype.trigger_event_check_time_zone() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_catalog.pg_timezone_names WHERE name = NEW.time_zone) THEN
    RAISE EXCEPTION 'Invalid time zone: %', NEW.time_zone USING ERRCODE = 'check_violation';
  END IF;

  RETURN NEW;
END;
$$;


ALTER FUNCTION vibetype.trigger_event_check_time_zone() OWNER TO ci;

--
-- Name: FUNCTION trigger_event_check_time_zone(); Type: COMMENT; Schema: vibetype; Owner: ci
--

COMMENT ON FUNCTION vibetype.trigger_event_check_time_zone() IS 'Validates that the time zone of an event is a valid IANA time zone.';


--
-- Name: trigger_event_published_at(); Type: FUNCTION; Schema: vibetype; Owner: ci
--

CREATE FUNCTION vibetype.trigger_event_published_at() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
BEGIN
  IF (
    NEW.published_at < CURRENT_TIMESTAMP
    AND NOT (TG_OP = 'UPDATE' AND NEW.published_at IS NOT DISTINCT FROM OLD.published_at)
  ) THEN
    NEW.published_at := CURRENT_TIMESTAMP;
  END IF;

  RETURN NEW;
END;
$$;


ALTER FUNCTION vibetype.trigger_event_published_at() OWNER TO ci;

--
-- Name: FUNCTION trigger_event_published_at(); Type: COMMENT; Schema: vibetype; Owner: ci
--

COMMENT ON FUNCTION vibetype.trigger_event_published_at() IS 'Prevents backdating the publication of an event: a past published_at is replaced by the current timestamp, unless an update leaves an existing value unchanged.';


--
-- Name: trigger_event_search_vector(); Type: FUNCTION; Schema: vibetype; Owner: ci
--

CREATE FUNCTION vibetype.trigger_event_search_vector() RETURNS trigger
    LANGUAGE plpgsql STRICT SECURITY DEFINER
    SET search_path TO 'pg_catalog', 'public', 'pg_temp'
    AS $$
DECLARE
  _ts_config regconfig;
BEGIN
  -- One row per language `vibetype.language_iso_full_text_search()` currently maps to (derived from the `vibetype.language` enum, so this automatically picks up newly supported languages, deduplicated by configuration), plus 'simple' as a fallback for languages not yet mapped to a real configuration.
  -- Keeping one pure, single-configuration vector per row (rather than merging all of them into one, as an earlier version of this migration did) keeps `ts_rank_cd` scoring undiluted by cross-language lexeme noise; see `event_search_rank()` for how these get searched without knowing the event's language up front.
  FOR _ts_config IN
    SELECT DISTINCT vibetype.language_iso_full_text_search(language)
    FROM unnest(enum_range(NULL::vibetype.language)) AS language
    UNION
    SELECT 'simple'::regconfig
  LOOP
    INSERT INTO vibetype_private.event_search_vector (event_id, ts_config, search_vector)
    VALUES (
      NEW.id,
      _ts_config,
      setweight(to_tsvector(_ts_config, NEW.name), 'A') ||
        setweight(to_tsvector(_ts_config, coalesce(NEW.description, '')), 'B')
    )
    ON CONFLICT (event_id, ts_config) DO UPDATE SET search_vector = EXCLUDED.search_vector;
  END LOOP;

  RETURN NEW;
END;
$$;


ALTER FUNCTION vibetype.trigger_event_search_vector() OWNER TO ci;

--
-- Name: FUNCTION trigger_event_search_vector(); Type: COMMENT; Schema: vibetype; Owner: ci
--

COMMENT ON FUNCTION vibetype.trigger_event_search_vector() IS 'Populates vibetype_private.event_search_vector with one row per supported text search configuration, based on the name and description columns weighted by their relevance.';


--
-- Name: trigger_guest_update(); Type: FUNCTION; Schema: vibetype; Owner: ci
--

CREATE FUNCTION vibetype.trigger_guest_update() RETURNS trigger
    LANGUAGE plpgsql STRICT
    AS $$
DECLARE
  _is_invited BOOLEAN;
  _is_organizer BOOLEAN;
BEGIN
  _is_invited := (
    OLD.id = ANY (vibetype.guest_claim_array())
    OR
    EXISTS (
      SELECT 1
      FROM vibetype.contact c
      WHERE c.id = OLD.contact_id
      AND c.account_id = vibetype.invoker_account_id()
    )
  );
  -- The invoker has no usage on `vibetype_private`, so `events_organized()` is out of reach here.
  -- An anonymous invoker cannot organize an event, so the event policies hiding events from it do no harm.
  _is_organizer := EXISTS (
    SELECT 1
    FROM vibetype.event e
    WHERE e.id = OLD.event_id
    AND e.created_by = vibetype.invoker_account_id()
  );

  IF (NEW.feedback IS DISTINCT FROM OLD.feedback OR NEW.feedback_reason IS DISTINCT FROM OLD.feedback_reason) AND NOT _is_invited THEN
    RAISE 'Only the guest is allowed to alter the feedback and its reason, the organizer can set feedback_override instead!' USING ERRCODE = 'insufficient_privilege';
  END IF;

  IF NEW.feedback_override IS DISTINCT FROM OLD.feedback_override AND NOT _is_organizer THEN
    RAISE 'Only the organizer is allowed to alter the feedback override!' USING ERRCODE = 'insufficient_privilege';
  END IF;

  IF NEW.invited_at IS DISTINCT FROM OLD.invited_at AND NOT _is_organizer THEN
    RAISE 'Only the organizer is allowed to mark the guest as invited!' USING ERRCODE = 'insufficient_privilege';
  END IF;

  -- The organizer rejects a request by clearing it, anything else about a request is up to the guest.
  IF
    NEW.companion_count_requested IS DISTINCT FROM OLD.companion_count_requested
    AND NOT _is_invited
    AND NOT (_is_organizer AND NEW.companion_count_requested IS NULL)
  THEN
    RAISE 'Only the guest is allowed to request companions, the organizer can only clear the request!' USING ERRCODE = 'insufficient_privilege';
  END IF;

  IF NEW.companion_count > OLD.companion_count THEN
    IF NOT _is_organizer THEN
      RAISE 'Only the organizer is allowed to approve companions!' USING ERRCODE = 'insufficient_privilege';
    END IF;

    IF NEW.companion_count > GREATEST(OLD.companion_count, COALESCE(OLD.companion_count_requested, 0)) THEN
      RAISE 'The organizer can approve at most the requested companions!' USING ERRCODE = 'insufficient_privilege';
    END IF;

    -- An approval settles the request, whether in full or in part.
    NEW.companion_count_requested = NULL;
  ELSIF NEW.companion_count < OLD.companion_count AND NOT (_is_invited OR _is_organizer) THEN
    RAISE 'Only the guest or the organizer is allowed to lower the companions!' USING ERRCODE = 'insufficient_privilege';
  END IF;

  IF COALESCE(NEW.feedback_override, NEW.feedback) = 'canceled' THEN
    NEW.companion_count = 0;
    NEW.companion_count_requested = NULL;
  END IF;

  -- A request that does not exceed the approved companions asks for nothing.
  IF NEW.companion_count_requested <= NEW.companion_count THEN
    NEW.companion_count_requested = NULL;
  END IF;

  IF
      _is_invited
    AND (
      NEW.id IS DISTINCT FROM OLD.id
      OR NEW.contact_id IS DISTINCT FROM OLD.contact_id
      OR NEW.event_id IS DISTINCT FROM OLD.event_id
      OR NEW.created_at IS DISTINCT FROM OLD.created_at
      OR NEW.updated_at IS DISTINCT FROM OLD.updated_at
      OR NEW.updated_by IS DISTINCT FROM OLD.updated_by
    )
  THEN
    RAISE 'You''re only allowed to alter these columns: companion_count, companion_count_requested, feedback, feedback_override, feedback_reason!' USING ERRCODE = 'insufficient_privilege';
  END IF;

  NEW.updated_at = CURRENT_TIMESTAMP;
  NEW.updated_by = vibetype.invoker_account_id();
  RETURN NEW;
END $$;


ALTER FUNCTION vibetype.trigger_guest_update() OWNER TO ci;

--
-- Name: FUNCTION trigger_guest_update(); Type: COMMENT; Schema: vibetype; Owner: ci
--

COMMENT ON FUNCTION vibetype.trigger_guest_update() IS 'Checks if the caller has permissions to alter the desired columns: the guest sets the feedback and its reason, requests companions and lowers them, the organizer sets the feedback override, marks the guest as invited and approves companions up to the request.';


--
-- Name: trigger_metadata_update(); Type: FUNCTION; Schema: vibetype; Owner: ci
--

CREATE FUNCTION vibetype.trigger_metadata_update() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
BEGIN
  NEW.updated_at = CURRENT_TIMESTAMP;

  BEGIN
    NEW.updated_by = vibetype.invoker_account_id();
  EXCEPTION
    WHEN undefined_column THEN
      NULL;
  END;

  RETURN NEW;
END;
$$;


ALTER FUNCTION vibetype.trigger_metadata_update() OWNER TO ci;

--
-- Name: FUNCTION trigger_metadata_update(); Type: COMMENT; Schema: vibetype; Owner: ci
--

COMMENT ON FUNCTION vibetype.trigger_metadata_update() IS 'Trigger function to automatically update metadata fields when a row is modified. Always sets `updated_at` to the current timestamp. Sets `updated_by` to the invoker account ID if the column exists on the table.';


--
-- Name: trigger_upload_insert(); Type: FUNCTION; Schema: vibetype; Owner: ci
--

CREATE FUNCTION vibetype.trigger_upload_insert() RETURNS trigger
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'pg_catalog', 'public', 'pg_temp'
    AS $$
DECLARE
  _current_usage BIGINT;
  _quota BIGINT;
BEGIN
  -- The lock makes concurrent inserts of an account wait for each other, so each one counts the uploads of the ones before it.
  SELECT upload_quota_bytes
    INTO _quota
    FROM vibetype_private.account
    WHERE id = NEW.created_by
    FOR NO KEY UPDATE;

  SELECT COALESCE(SUM(size_byte), 0)
    INTO _current_usage
    FROM vibetype.upload
    WHERE created_by = NEW.created_by;

  IF (_current_usage + NEW.size_byte) > _quota THEN
    RAISE 'Upload quota limit reached!' USING ERRCODE = 'disk_full';
  END IF;

  RETURN NEW;
END;
$$;


ALTER FUNCTION vibetype.trigger_upload_insert() OWNER TO ci;

--
-- Name: FUNCTION trigger_upload_insert(); Type: COMMENT; Schema: vibetype; Owner: ci
--

COMMENT ON FUNCTION vibetype.trigger_upload_insert() IS 'Trigger function to enforce upload quota limits per account when inserting new uploads.';


--
-- Name: account_block_ids(); Type: FUNCTION; Schema: vibetype_private; Owner: ci
--

CREATE FUNCTION vibetype_private.account_block_ids() RETURNS uuid[]
    LANGUAGE sql STABLE STRICT SECURITY DEFINER
    SET search_path TO 'pg_catalog', 'public', 'pg_temp'
    AS $$
  SELECT COALESCE(array_agg(blocked_id), ARRAY[]::UUID[])
  FROM (
    -- users blocked by the current user
    SELECT blocked_account_id AS blocked_id
    FROM vibetype.account_block
    WHERE created_by = vibetype.invoker_account_id()
    UNION ALL
    -- users who blocked the current user
    SELECT created_by AS blocked_id
    FROM vibetype.account_block
    WHERE blocked_account_id = vibetype.invoker_account_id()
  ) sub;
$$;


ALTER FUNCTION vibetype_private.account_block_ids() OWNER TO ci;

--
-- Name: FUNCTION account_block_ids(); Type: COMMENT; Schema: vibetype_private; Owner: ci
--

COMMENT ON FUNCTION vibetype_private.account_block_ids() IS 'Returns all account ids being blocked by the invoker and all accounts that blocked the invoker.';


--
-- Name: adjust_audit_log_id_seq(); Type: FUNCTION; Schema: vibetype_private; Owner: ci
--

CREATE FUNCTION vibetype_private.adjust_audit_log_id_seq() RETURNS void
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'pg_catalog', 'public', 'pg_temp'
    AS $$
DECLARE
  _value_max BIGINT;
BEGIN
  SELECT MAX(id) INTO _value_max
    FROM vibetype_private.audit_log;

  PERFORM setval(
    'vibetype_private.audit_log_id_seq',
    CASE WHEN _value_max IS NOT NULL THEN _value_max + 1 ELSE 1 END,
    false
  );
END;
$$;


ALTER FUNCTION vibetype_private.adjust_audit_log_id_seq() OWNER TO ci;

--
-- Name: FUNCTION adjust_audit_log_id_seq(); Type: COMMENT; Schema: vibetype_private; Owner: ci
--

COMMENT ON FUNCTION vibetype_private.adjust_audit_log_id_seq() IS 'Function resetting the current value of the sequence vibetype_private.audit_log_id_seq according to the content of table audit_log.';


--
-- Name: contacts_blocked(); Type: FUNCTION; Schema: vibetype_private; Owner: ci
--

CREATE FUNCTION vibetype_private.contacts_blocked() RETURNS uuid[]
    LANGUAGE sql STABLE STRICT SECURITY DEFINER
    SET search_path TO 'pg_catalog', 'public', 'pg_temp'
    AS $$
  WITH _blocked AS MATERIALIZED (
    SELECT vibetype_private.account_block_ids() AS ids
  )
  SELECT COALESCE(array_agg(c.id), ARRAY[]::UUID[])
  FROM vibetype.contact c, _blocked
  WHERE c.created_by = ANY (_blocked.ids)
    OR c.account_id = ANY (_blocked.ids);
$$;


ALTER FUNCTION vibetype_private.contacts_blocked() OWNER TO ci;

--
-- Name: contacts_referring_invoker(); Type: FUNCTION; Schema: vibetype_private; Owner: ci
--

CREATE FUNCTION vibetype_private.contacts_referring_invoker() RETURNS uuid[]
    LANGUAGE sql STABLE STRICT SECURITY DEFINER
    SET search_path TO 'pg_catalog', 'public', 'pg_temp'
    AS $$
  SELECT COALESCE(array_agg(c.id), ARRAY[]::UUID[])
  FROM vibetype.contact c
  WHERE c.account_id = vibetype.invoker_account_id()
    AND NOT EXISTS (SELECT 1 FROM unnest(vibetype_private.account_block_ids()) AS b WHERE b = c.created_by);
$$;


ALTER FUNCTION vibetype_private.contacts_referring_invoker() OWNER TO ci;

--
-- Name: events_invited(); Type: FUNCTION; Schema: vibetype_private; Owner: ci
--

CREATE FUNCTION vibetype_private.events_invited() RETURNS uuid[]
    LANGUAGE sql STABLE STRICT SECURITY DEFINER
    SET search_path TO 'pg_catalog', 'public', 'pg_temp'
    AS $$
  -- Return event IDs for events the invoker is invited to.
  WITH _blocked AS MATERIALIZED (
    SELECT vibetype_private.account_block_ids() AS ids
  )
  SELECT COALESCE(array_agg(DISTINCT invited.event_id), ARRAY[]::UUID[])
  FROM (
    -- Guest records explicitly known to the invoker (via guest claim).
    SELECT g.event_id
    FROM vibetype.guest g
    WHERE g.id = ANY (vibetype.guest_claim_array())
    UNION ALL
    -- Guest whose contact belongs to the invoker, with neither the contact nor the event created by a blocked account.
    SELECT g.event_id
    FROM vibetype.contact c
    JOIN vibetype.guest g ON g.contact_id = c.id
    JOIN vibetype.event e ON e.id = g.event_id,
    _blocked
    WHERE c.account_id = vibetype.invoker_account_id()
      AND NOT (c.created_by = ANY (_blocked.ids))
      AND NOT (e.created_by = ANY (_blocked.ids))
  ) invited;
$$;


ALTER FUNCTION vibetype_private.events_invited() OWNER TO ci;

--
-- Name: FUNCTION events_invited(); Type: COMMENT; Schema: vibetype_private; Owner: ci
--

COMMENT ON FUNCTION vibetype_private.events_invited() IS 'Returns all event ids for which the invoker is invited.';


--
-- Name: events_organized(); Type: FUNCTION; Schema: vibetype_private; Owner: ci
--

CREATE FUNCTION vibetype_private.events_organized() RETURNS uuid[]
    LANGUAGE sql STABLE STRICT SECURITY DEFINER
    SET search_path TO 'pg_catalog', 'public', 'pg_temp'
    AS $$
  SELECT COALESCE(array_agg(e.id), ARRAY[]::UUID[])
  FROM vibetype.event e
  WHERE e.created_by = vibetype.invoker_account_id();
$$;


ALTER FUNCTION vibetype_private.events_organized() OWNER TO ci;

--
-- Name: events_with_claimed_attendance(); Type: FUNCTION; Schema: vibetype_private; Owner: ci
--

CREATE FUNCTION vibetype_private.events_with_claimed_attendance() RETURNS uuid[]
    LANGUAGE sql STABLE STRICT SECURITY DEFINER
    SET search_path TO 'pg_catalog', 'public', 'pg_temp'
    AS $$
  SELECT COALESCE(array_agg(DISTINCT g.event_id), ARRAY[]::UUID[])
  FROM vibetype.attendance a
  JOIN vibetype.guest g ON g.id = a.guest_id
  WHERE a.id = ANY (vibetype.attendance_claim_array());
$$;


ALTER FUNCTION vibetype_private.events_with_claimed_attendance() OWNER TO ci;

--
-- Name: guest_claim_contact_link(uuid, uuid[]); Type: FUNCTION; Schema: vibetype_private; Owner: ci
--

CREATE FUNCTION vibetype_private.guest_claim_contact_link(account_id uuid, guest_ids uuid[]) RETURNS integer
    LANGUAGE plpgsql STRICT
    AS $$
DECLARE
  _blocked UUID[];
  _count INTEGER;
  _invoker_account_id TEXT := current_setting('jwt.claims.sub', true);
BEGIN
  -- The contact update trigger rejects updates without an invoker, and the blocks to respect are the account's, not the caller's.
  PERFORM set_config('jwt.claims.sub', guest_claim_contact_link.account_id::TEXT, true);
  _blocked := vibetype_private.account_block_ids();

  WITH _contact AS (
    SELECT DISTINCT ON (contact.created_by) contact.id
    FROM vibetype.guest
    INNER JOIN vibetype.contact ON contact.id = guest.contact_id
    INNER JOIN vibetype.event ON event.id = guest.event_id
    WHERE guest.id = ANY (guest_claim_contact_link.guest_ids)
      AND contact.account_id IS NULL
      AND NOT (contact.created_by = ANY (_blocked))
      AND NOT (event.created_by = ANY (_blocked))
      AND NOT EXISTS (
        SELECT 1
        FROM vibetype.contact existing
        WHERE existing.created_by = contact.created_by
          AND existing.account_id = guest_claim_contact_link.account_id
      )
    ORDER BY contact.created_by, contact.created_at
  )
  UPDATE vibetype.contact
  SET account_id = guest_claim_contact_link.account_id
  FROM _contact
  WHERE contact.id = _contact.id;

  GET DIAGNOSTICS _count = ROW_COUNT;

  PERFORM set_config('jwt.claims.sub', COALESCE(_invoker_account_id, ''), true);

  RETURN _count;
END;
$$;


ALTER FUNCTION vibetype_private.guest_claim_contact_link(account_id uuid, guest_ids uuid[]) OWNER TO ci;

--
-- Name: FUNCTION guest_claim_contact_link(account_id uuid, guest_ids uuid[]); Type: COMMENT; Schema: vibetype_private; Owner: ci
--

COMMENT ON FUNCTION vibetype_private.guest_claim_contact_link(account_id uuid, guest_ids uuid[]) IS 'Links the contacts of the given guests to the given account, so their invitations outlast the session that claimed them. Skips a contact whose creator already has one for the account, which the unique constraint on `created_by` and `account_id` would reject, and the contacts of accounts the account blocks. Returns the number of linked contacts.';


--
-- Name: rate_limit_assert(text, text, integer, interval, interval); Type: FUNCTION; Schema: vibetype_private; Owner: ci
--

CREATE FUNCTION vibetype_private.rate_limit_assert(action text, key text, threshold integer, wait_base interval, wait_max interval) RETURNS void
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


ALTER FUNCTION vibetype_private.rate_limit_assert(action text, key text, threshold integer, wait_base interval, wait_max interval) OWNER TO ci;

--
-- Name: FUNCTION rate_limit_assert(action text, key text, threshold integer, wait_base interval, wait_max interval); Type: COMMENT; Schema: vibetype_private; Owner: ci
--

COMMENT ON FUNCTION vibetype_private.rate_limit_assert(action text, key text, threshold integer, wait_base interval, wait_max interval) IS 'Deletes rows older than a day and raises `VTRLE` when the key has reached the threshold and its wait, which doubles with each further attempt up to the maximum, has not passed yet.';


--
-- Name: rate_limit_clear(text, text); Type: FUNCTION; Schema: vibetype_private; Owner: ci
--

CREATE FUNCTION vibetype_private.rate_limit_clear(action text, key text) RETURNS void
    LANGUAGE sql STRICT
    AS $$
  DELETE FROM vibetype_private.rate_limit
  WHERE rate_limit.action = rate_limit_clear.action
    AND rate_limit.key = rate_limit_clear.key;
$$;


ALTER FUNCTION vibetype_private.rate_limit_clear(action text, key text) OWNER TO ci;

--
-- Name: FUNCTION rate_limit_clear(action text, key text); Type: COMMENT; Schema: vibetype_private; Owner: ci
--

COMMENT ON FUNCTION vibetype_private.rate_limit_clear(action text, key text) IS 'Resets the counter of the key.';


--
-- Name: rate_limit_hit(text, text); Type: FUNCTION; Schema: vibetype_private; Owner: ci
--

CREATE FUNCTION vibetype_private.rate_limit_hit(action text, key text) RETURNS void
    LANGUAGE sql STRICT
    AS $$
  INSERT INTO vibetype_private.rate_limit (action, key)
  VALUES (rate_limit_hit.action, rate_limit_hit.key)
  ON CONFLICT (action, key) DO UPDATE
  SET count = rate_limit.count + 1, last_at = CURRENT_TIMESTAMP;
$$;


ALTER FUNCTION vibetype_private.rate_limit_hit(action text, key text) OWNER TO ci;

--
-- Name: FUNCTION rate_limit_hit(action text, key text); Type: COMMENT; Schema: vibetype_private; Owner: ci
--

COMMENT ON FUNCTION vibetype_private.rate_limit_hit(action text, key text) IS 'Counts an attempt for the key.';


--
-- Name: rate_limit_key(text); Type: FUNCTION; Schema: vibetype_private; Owner: ci
--

CREATE FUNCTION vibetype_private.rate_limit_key(identifier text) RETURNS text
    LANGUAGE sql IMMUTABLE STRICT
    AS $$
  -- Identifiers are keyed by a hash, so no plaintext of them is stored.
  SELECT encode(sha256(convert_to(lower(rate_limit_key.identifier), 'UTF8')), 'hex');
$$;


ALTER FUNCTION vibetype_private.rate_limit_key(identifier text) OWNER TO ci;

--
-- Name: FUNCTION rate_limit_key(identifier text); Type: COMMENT; Schema: vibetype_private; Owner: ci
--

COMMENT ON FUNCTION vibetype_private.rate_limit_key(identifier text) IS 'Returns the hex-encoded SHA-256 hash of an identifier''s lowercased form, to be used as rate limit key.';


--
-- Name: trigger_account_email_address_verification_valid_until(); Type: FUNCTION; Schema: vibetype_private; Owner: ci
--

CREATE FUNCTION vibetype_private.trigger_account_email_address_verification_valid_until() RETURNS trigger
    LANGUAGE plpgsql STRICT SECURITY DEFINER
    SET search_path TO 'pg_catalog', 'public', 'pg_temp'
    AS $$
  BEGIN
    IF (NEW.email_address_verification IS NULL) THEN
      NEW.email_address_verification_valid_until = NULL;
    ELSE
      IF ((OLD IS NULL) OR (OLD.email_address_verification IS DISTINCT FROM NEW.email_address_verification)) THEN
        NEW.email_address_verification_valid_until = (SELECT (CURRENT_TIMESTAMP + INTERVAL '1 day')::TIMESTAMP WITH TIME ZONE);
      END IF;
    END IF;

    RETURN NEW;
  END;
$$;


ALTER FUNCTION vibetype_private.trigger_account_email_address_verification_valid_until() OWNER TO ci;

--
-- Name: FUNCTION trigger_account_email_address_verification_valid_until(); Type: COMMENT; Schema: vibetype_private; Owner: ci
--

COMMENT ON FUNCTION vibetype_private.trigger_account_email_address_verification_valid_until() IS 'Sets the valid until column of the email address verification to its default value.';


--
-- Name: trigger_account_email_address_verified(); Type: FUNCTION; Schema: vibetype_private; Owner: ci
--

CREATE FUNCTION vibetype_private.trigger_account_email_address_verified() RETURNS trigger
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'pg_catalog', 'public', 'pg_temp'
    AS $$
BEGIN
  UPDATE vibetype.account
  SET email_address_verified = NEW.email_address_verification IS NULL
  WHERE id = NEW.id;

  RETURN NULL;
END;
$$;


ALTER FUNCTION vibetype_private.trigger_account_email_address_verified() OWNER TO ci;

--
-- Name: FUNCTION trigger_account_email_address_verified(); Type: COMMENT; Schema: vibetype_private; Owner: ci
--

COMMENT ON FUNCTION vibetype_private.trigger_account_email_address_verified() IS 'Copies whether an account''s email address is verified to `vibetype.account.email_address_verified`.';


--
-- Name: trigger_account_password_reset_verification_valid_until(); Type: FUNCTION; Schema: vibetype_private; Owner: ci
--

CREATE FUNCTION vibetype_private.trigger_account_password_reset_verification_valid_until() RETURNS trigger
    LANGUAGE plpgsql STRICT SECURITY DEFINER
    SET search_path TO 'pg_catalog', 'public', 'pg_temp'
    AS $$
  BEGIN
    IF (NEW.password_reset_verification IS NULL) THEN
      NEW.password_reset_verification_valid_until = NULL;
    ELSE
      IF ((OLD IS NULL) OR (OLD.password_reset_verification IS DISTINCT FROM NEW.password_reset_verification)) THEN
        NEW.password_reset_verification_valid_until = (SELECT (CURRENT_TIMESTAMP + INTERVAL '2 hours')::TIMESTAMP WITH TIME ZONE);
      END IF;
    END IF;

    RETURN NEW;
  END;
$$;


ALTER FUNCTION vibetype_private.trigger_account_password_reset_verification_valid_until() OWNER TO ci;

--
-- Name: FUNCTION trigger_account_password_reset_verification_valid_until(); Type: COMMENT; Schema: vibetype_private; Owner: ci
--

COMMENT ON FUNCTION vibetype_private.trigger_account_password_reset_verification_valid_until() IS 'Sets the valid until column of the password reset verification to its default value.';


--
-- Name: trigger_audit_log(); Type: FUNCTION; Schema: vibetype_private; Owner: ci
--

CREATE FUNCTION vibetype_private.trigger_audit_log() RETURNS trigger
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'pg_catalog', 'public', 'pg_temp'
    AS $$
DECLARE
  _account_id UUID;
  _data_new JSONB;
  _data_old JSONB;
  _key TEXT;
  _user_name TEXT;
  _values_new JSONB;
  _values_old JSONB;
BEGIN
  -- The counter on `vibetype.event` is maintained by a trigger on `vibetype.guest`; an update that only moves `guest_count` and `guest_count_accepted` is not a change anyone made to the event, so it leaves no entry.
  -- `effective_end` is generated and not yet computed in this BEFORE trigger's NEW row, so it is left out of the comparison too.
  IF TG_OP = 'UPDATE'
    AND TG_TABLE_SCHEMA = 'vibetype'
    AND TG_TABLE_NAME = 'event'
    AND to_jsonb(NEW) - 'guest_count' - 'guest_count_accepted' - 'effective_end' = to_jsonb(OLD) - 'guest_count' - 'guest_count_accepted' - 'effective_end'
    AND to_jsonb(NEW) - 'effective_end' IS DISTINCT FROM to_jsonb(OLD) - 'effective_end'
  THEN
    RETURN NEW;
  END IF;

  _account_id := NULLIF(current_setting('jwt.claims.sub', true), '')::UUID;

  IF _account_id IS NULL THEN
    _user_name := current_user;
  ELSE
    SELECT username INTO _user_name
      FROM vibetype.account
      WHERE id = _account_id;
  END IF;

  _values_new := '{}';
  _values_old := '{}';

  IF TG_OP = 'INSERT' THEN
    _data_new := to_jsonb(NEW);
    _values_new := _data_new;

  ELSIF TG_OP = 'UPDATE' THEN
    _data_new := to_jsonb(NEW);
    _data_old := to_jsonb(OLD);

    FOR _key IN SELECT jsonb_object_keys(_data_new) INTERSECT SELECT jsonb_object_keys(_data_old)
    LOOP
      IF _data_new ->> _key != _data_old ->> _key THEN
        _values_new := _values_new || jsonb_build_object(_key, _data_new ->> _key);
        _values_old := _values_old || jsonb_build_object(_key, _data_old ->> _key);
      END IF;
    END LOOP;

  ELSIF TG_OP = 'DELETE' THEN
    _data_old := to_jsonb(OLD);
    _values_old := _data_old;

    FOR _key IN SELECT jsonb_object_keys(_data_old)
    LOOP
      _values_old := _values_old || jsonb_build_object(_key, _data_old ->> _key);
    END LOOP;

  END IF;

  -- Credentials and message contents are not copied into the log.
  IF TG_TABLE_SCHEMA = 'vibetype_private' AND TG_TABLE_NAME IN ('account', 'notification') THEN
    _values_new := _values_new - ARRAY['email_address_verification', 'password_hash', 'password_reset_verification', 'payload'];
    _values_old := _values_old - ARRAY['email_address_verification', 'password_hash', 'password_reset_verification', 'payload'];
  END IF;

  IF TG_OP = 'INSERT' OR TG_OP = 'UPDATE' THEN
    INSERT INTO vibetype_private.audit_log (schema_name, table_name, record_id, operation_type, created_by, values_old, values_new)
      VALUES (TG_TABLE_SCHEMA, TG_TABLE_NAME, NEW.id, TG_OP, _user_name, _values_old, _values_new);

    RETURN NEW;
  ELSE
    INSERT INTO vibetype_private.audit_log (schema_name, table_name, record_id, operation_type, created_by, values_old, values_new)
      VALUES (TG_TABLE_SCHEMA, TG_TABLE_NAME, OLD.id, TG_OP, _user_name, _values_old, _values_new);

    RETURN OLD;
  END IF;
END;
$$;


ALTER FUNCTION vibetype_private.trigger_audit_log() OWNER TO ci;

--
-- Name: FUNCTION trigger_audit_log(); Type: COMMENT; Schema: vibetype_private; Owner: ci
--

COMMENT ON FUNCTION vibetype_private.trigger_audit_log() IS 'Generic audit trigger function creating records in table vibetype_private.audit_log.
inspired by https://medium.com/israeli-tech-radar/postgresql-trigger-based-audit-log-fd9d9d5e412c';


--
-- Name: trigger_audit_log_create(text, text); Type: FUNCTION; Schema: vibetype_private; Owner: ci
--

CREATE FUNCTION vibetype_private.trigger_audit_log_create(schema_name text, table_name text) RETURNS void
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'pg_catalog', 'public', 'pg_temp'
    AS $$
DECLARE
  _trigger_name TEXT := 'z_indexed_audit_log_trigger';
BEGIN
  IF EXISTS(
    SELECT 1
      FROM pg_catalog.pg_class c
        JOIN pg_catalog.pg_attribute a ON c.oid = a.attrelid AND a.attname = 'id' -- audit log triggers works only for tables having an id column
        JOIN pg_catalog.pg_namespace n ON c.relnamespace = n.oid
      WHERE c.relkind = 'r'
        AND n.nspname = trigger_audit_log_create.schema_name
        AND c.relname = trigger_audit_log_create.table_name
        -- negative list, make sure that at least audit_log table is not audited
        AND (n.nspname, c.relname) not in (
          ('vibetype_private', 'audit_log'),
          ('vibetype_private', 'jwt')
        )
  ) THEN
    EXECUTE 'CREATE TRIGGER ' || _trigger_name ||
      ' BEFORE INSERT OR UPDATE OR DELETE ON ' ||
      trigger_audit_log_create.schema_name || '.' || trigger_audit_log_create.table_name ||
      ' FOR EACH ROW EXECUTE FUNCTION vibetype_private.trigger_audit_log()';
  ELSE
    RAISE EXCEPTION 'Table %.% cannot have an audit log trigger.',
      trigger_audit_log_create.schema_name, trigger_audit_log_create.table_name
      USING ERRCODE = 'VTALT';
  END IF;
END;
$$;


ALTER FUNCTION vibetype_private.trigger_audit_log_create(schema_name text, table_name text) OWNER TO ci;

--
-- Name: FUNCTION trigger_audit_log_create(schema_name text, table_name text); Type: COMMENT; Schema: vibetype_private; Owner: ci
--

COMMENT ON FUNCTION vibetype_private.trigger_audit_log_create(schema_name text, table_name text) IS 'Function creating an audit log trigger for a single table.\n\nError codes:\n- **VTALT** when a table cannot have an audit log trigger.';


--
-- Name: trigger_audit_log_create_multiple(); Type: FUNCTION; Schema: vibetype_private; Owner: ci
--

CREATE FUNCTION vibetype_private.trigger_audit_log_create_multiple() RETURNS void
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'pg_catalog', 'public', 'pg_temp'
    AS $$
DECLARE
  _record RECORD;
  _trigger_name TEXT := 'z_indexed_audit_log_trigger'; -- PostgreSql Documentation, section 37.1: If more than one trigger is defined for the same event on the same relation, the triggers will be fired in alphabetical order by trigger name.
BEGIN
  FOR _record IN
    SELECT n.nspname ,c.relname
      FROM pg_catalog.pg_class c
        -- audit log triggers works only for tables having an id column
        JOIN pg_catalog.pg_attribute a ON c.oid = a.attrelid AND a.attname = 'id'
        JOIN pg_catalog.pg_namespace n ON c.relnamespace = n.oid
      WHERE c.relkind = 'r' AND n.nspname IN ('vibetype', 'vibetype_private')
        -- negative list, make sure that at least audit_log table is not audited
        AND (n.nspname, c.relname) NOT IN (
          ('vibetype_private', 'audit_log'),
          ('vibetype_private', 'jwt')
        )
  LOOP
     EXECUTE 'CREATE TRIGGER ' || _trigger_name ||
        ' BEFORE INSERT OR UPDATE OR DELETE ON ' ||
        _record.nspname || '.' || _record.relname ||
        ' FOR EACH ROW EXECUTE FUNCTION vibetype_private.trigger_audit_log()';
  END LOOP;
END;
$$;


ALTER FUNCTION vibetype_private.trigger_audit_log_create_multiple() OWNER TO ci;

--
-- Name: FUNCTION trigger_audit_log_create_multiple(); Type: COMMENT; Schema: vibetype_private; Owner: ci
--

COMMENT ON FUNCTION vibetype_private.trigger_audit_log_create_multiple() IS 'Function creating all audit log triggers for all tables that should be audited.';


--
-- Name: trigger_audit_log_disable(text, text); Type: FUNCTION; Schema: vibetype_private; Owner: ci
--

CREATE FUNCTION vibetype_private.trigger_audit_log_disable(schema_name text, table_name text) RETURNS void
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'pg_catalog', 'public', 'pg_temp'
    AS $$
DECLARE
  _record RECORD;
  _i INTEGER := 0;
BEGIN
  FOR _record IN
    SELECT t.trigger_name, t.schema_name, t.table_name, t.trigger_enabled
      FROM vibetype_private.audit_log_trigger t
      WHERE t.schema_name = trigger_audit_log_disable.schema_name
        AND t.table_name = trigger_audit_log_disable.table_name
  LOOP
    _i := _i + 1;

    IF _record.trigger_enabled != 'D' THEN
      EXECUTE 'ALTER TABLE ' || _record.schema_name || '.' || _record.table_name || ' DISABLE TRIGGER ' || _record.trigger_name;
    END IF;
  END LOOP;

  IF _i = 0 THEN
    RAISE NOTICE 'WARNING: Table %.% has no audit log trigger', trigger_audit_log_enable.schema_name, trigger_audit_log_enable.table_name;
  END IF;
END;
$$;


ALTER FUNCTION vibetype_private.trigger_audit_log_disable(schema_name text, table_name text) OWNER TO ci;

--
-- Name: FUNCTION trigger_audit_log_disable(schema_name text, table_name text); Type: COMMENT; Schema: vibetype_private; Owner: ci
--

COMMENT ON FUNCTION vibetype_private.trigger_audit_log_disable(schema_name text, table_name text) IS 'Function disabling an audit log triggers that are currently enabled.';


--
-- Name: trigger_audit_log_disable_multiple(); Type: FUNCTION; Schema: vibetype_private; Owner: ci
--

CREATE FUNCTION vibetype_private.trigger_audit_log_disable_multiple() RETURNS void
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'pg_catalog', 'public', 'pg_temp'
    AS $$
DECLARE
  _record RECORD;
BEGIN
  FOR _record IN
    SELECT trigger_name, schema_name, table_name
      FROM vibetype_private.audit_log_trigger
      WHERE trigger_enabled != 'D'
  LOOP
    EXECUTE 'ALTER TABLE ' || _record.schema_name || '.' || _record.table_name || ' DISABLE TRIGGER ' || _record.trigger_name;
  END LOOP;
END;
$$;


ALTER FUNCTION vibetype_private.trigger_audit_log_disable_multiple() OWNER TO ci;

--
-- Name: FUNCTION trigger_audit_log_disable_multiple(); Type: COMMENT; Schema: vibetype_private; Owner: ci
--

COMMENT ON FUNCTION vibetype_private.trigger_audit_log_disable_multiple() IS 'Function disabling all audit log triggers that are currently enabled.';


--
-- Name: trigger_audit_log_drop(text, text); Type: FUNCTION; Schema: vibetype_private; Owner: ci
--

CREATE FUNCTION vibetype_private.trigger_audit_log_drop(schema_name text, table_name text) RETURNS void
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'pg_catalog', 'public', 'pg_temp'
    AS $$
DECLARE
  _record RECORD;
  _i INTEGER := 0;
BEGIN
  FOR _record IN
    SELECT t.trigger_name, t.schema_name, t.table_name
      FROM vibetype_private.audit_log_trigger t
      WHERE t.schema_name = trigger_audit_log_drop.schema_name
        AND t.table_name = trigger_audit_log_drop.table_name
  LOOP
    _i := _i + 1;

    EXECUTE 'DROP TRIGGER ' || _record.trigger_name || ' ON ' ||
      _record.schema_name || '.' || _record.table_name;
  END LOOP;

  IF _i = 0 THEN
    RAISE NOTICE 'WARNING: Table %.% had no audit log trigger',
      trigger_audit_log_drop.schema_name, trigger_audit_log_drop.table_name;
  END IF;
END;
$$;


ALTER FUNCTION vibetype_private.trigger_audit_log_drop(schema_name text, table_name text) OWNER TO ci;

--
-- Name: FUNCTION trigger_audit_log_drop(schema_name text, table_name text); Type: COMMENT; Schema: vibetype_private; Owner: ci
--

COMMENT ON FUNCTION vibetype_private.trigger_audit_log_drop(schema_name text, table_name text) IS 'Function dropping all audit log triggers for a single table.';


--
-- Name: trigger_audit_log_drop_multiple(); Type: FUNCTION; Schema: vibetype_private; Owner: ci
--

CREATE FUNCTION vibetype_private.trigger_audit_log_drop_multiple() RETURNS void
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'pg_catalog', 'public', 'pg_temp'
    AS $$
DECLARE
  _record RECORD;
BEGIN
  FOR _record IN
    SELECT trigger_name, schema_name, table_name
      FROM vibetype_private.audit_log_trigger
  LOOP
    EXECUTE 'DROP TRIGGER ' || _record.trigger_name || ' ON ' || _record.schema_name || '.' || _record.table_name;
  END LOOP;
END;
$$;


ALTER FUNCTION vibetype_private.trigger_audit_log_drop_multiple() OWNER TO ci;

--
-- Name: FUNCTION trigger_audit_log_drop_multiple(); Type: COMMENT; Schema: vibetype_private; Owner: ci
--

COMMENT ON FUNCTION vibetype_private.trigger_audit_log_drop_multiple() IS 'Function dropping all audit log triggers for all tables that are currently audited.';


--
-- Name: trigger_audit_log_enable(text, text); Type: FUNCTION; Schema: vibetype_private; Owner: ci
--

CREATE FUNCTION vibetype_private.trigger_audit_log_enable(schema_name text, table_name text) RETURNS void
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'pg_catalog', 'public', 'pg_temp'
    AS $$
DECLARE
  _record RECORD;
  _i INTEGER := 0;
BEGIN
  FOR _record IN
    SELECT t.trigger_name, t.schema_name, t.table_name, t.trigger_enabled
      FROM vibetype_private.audit_log_trigger t
      WHERE t.schema_name = trigger_audit_log_enable.schema_name
        AND t.table_name = trigger_audit_log_enable.table_name
  LOOP
    _i := _i + 1;

    IF _record.trigger_enabled = 'D' THEN
      EXECUTE 'ALTER TABLE ' || _record.schema_name || '.' || _record.table_name || ' ENABLE TRIGGER ' || _record.trigger_name;
    END IF;
  END LOOP;

  IF _i = 0 THEN
    RAISE NOTICE 'WARNING: Table %.% has no audit log trigger', trigger_audit_log_enable.schema_name, trigger_audit_log_enable.table_name;
  END IF;
END;
$$;


ALTER FUNCTION vibetype_private.trigger_audit_log_enable(schema_name text, table_name text) OWNER TO ci;

--
-- Name: FUNCTION trigger_audit_log_enable(schema_name text, table_name text); Type: COMMENT; Schema: vibetype_private; Owner: ci
--

COMMENT ON FUNCTION vibetype_private.trigger_audit_log_enable(schema_name text, table_name text) IS 'Function enabling audit log triggers for a single table.';


--
-- Name: trigger_audit_log_enable_multiple(); Type: FUNCTION; Schema: vibetype_private; Owner: ci
--

CREATE FUNCTION vibetype_private.trigger_audit_log_enable_multiple() RETURNS void
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'pg_catalog', 'public', 'pg_temp'
    AS $$
DECLARE
  _record RECORD;
BEGIN
  FOR _record IN
    SELECT trigger_name, schema_name, table_name
      FROM vibetype_private.audit_log_trigger
      WHERE trigger_enabled = 'D'
  LOOP
    EXECUTE 'ALTER TABLE ' || _record.schema_name || '.' || _record.table_name || ' ENABLE TRIGGER ' || _record.trigger_name;
  END LOOP;
END;
$$;


ALTER FUNCTION vibetype_private.trigger_audit_log_enable_multiple() OWNER TO ci;

--
-- Name: FUNCTION trigger_audit_log_enable_multiple(); Type: COMMENT; Schema: vibetype_private; Owner: ci
--

COMMENT ON FUNCTION vibetype_private.trigger_audit_log_enable_multiple() IS 'Function enabling all audit log triggers that are currently disabled.';


--
-- Name: trigger_contact_friendship_pending_promote(); Type: FUNCTION; Schema: vibetype_private; Owner: ci
--

CREATE FUNCTION vibetype_private.trigger_contact_friendship_pending_promote() RETURNS trigger
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'pg_catalog', 'public', 'pg_temp'
    AS $$
BEGIN
  INSERT INTO vibetype.friendship (a_account_id, b_account_id, created_by)
  SELECT
    LEAST(pending.account_id, NEW.account_id),
    GREATEST(pending.account_id, NEW.account_id),
    pending.account_id
  FROM vibetype_private.friendship_pending pending
  WHERE pending.contact_id = NEW.id
    AND pending.account_id <> NEW.account_id
    AND NOT EXISTS (
      SELECT 1
      FROM vibetype.account_block
      WHERE (created_by = pending.account_id AND blocked_account_id = NEW.account_id)
        OR (created_by = NEW.account_id AND blocked_account_id = pending.account_id)
    )
  ON CONFLICT (a_account_id, b_account_id) DO NOTHING;

  DELETE FROM vibetype_private.friendship_pending WHERE contact_id = NEW.id;

  RETURN NULL;
END;
$$;


ALTER FUNCTION vibetype_private.trigger_contact_friendship_pending_promote() OWNER TO ci;

--
-- Name: FUNCTION trigger_contact_friendship_pending_promote(); Type: COMMENT; Schema: vibetype_private; Owner: ci
--

COMMENT ON FUNCTION vibetype_private.trigger_contact_friendship_pending_promote() IS 'Turns the pending friendship requests to a contact into friendship requests once the contact is linked to an account, unless either side blocked the other.';


--
-- Name: trigger_friendship_notification(); Type: FUNCTION; Schema: vibetype_private; Owner: ci
--

CREATE FUNCTION vibetype_private.trigger_friendship_notification() RETURNS trigger
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'pg_catalog', 'public', 'pg_temp'
    AS $$
DECLARE
  _channel TEXT;
  _recipient_account_id UUID;
  _sender_account_id UUID;
BEGIN
  IF (TG_OP = 'INSERT') THEN
    _channel := 'friendship_requested';
    _sender_account_id := NEW.created_by;
    _recipient_account_id := CASE WHEN NEW.created_by = NEW.a_account_id THEN NEW.b_account_id ELSE NEW.a_account_id END;
  ELSE
    _channel := 'friendship_accepted';
    _recipient_account_id := NEW.created_by;
    _sender_account_id := CASE WHEN NEW.created_by = NEW.a_account_id THEN NEW.b_account_id ELSE NEW.a_account_id END;
  END IF;

  INSERT INTO vibetype_private.notification (channel, payload)
  SELECT
    _channel,
    jsonb_pretty(jsonb_build_object(
      'data', jsonb_build_object(
        'friendship_id', NEW.id,
        'recipient', jsonb_build_object(
          'account_id', recipient.id,
          'email_address', recipient_private.email_address,
          'username', recipient.username
        ),
        'sender', jsonb_build_object(
          'account_id', sender.id,
          'username', sender.username
        )
      ),
      'template', jsonb_build_object('language', COALESCE(
        (SELECT contact.language::TEXT FROM vibetype.contact WHERE contact.account_id = recipient.id AND contact.created_by = recipient.id),
        'en'
      ))
    ))
  FROM vibetype.account recipient
  JOIN vibetype_private.account recipient_private ON recipient_private.id = recipient.id
  JOIN vibetype.account sender ON sender.id = _sender_account_id
  WHERE recipient.id = _recipient_account_id;

  RETURN NULL;
END;
$$;


ALTER FUNCTION vibetype_private.trigger_friendship_notification() OWNER TO ci;

--
-- Name: FUNCTION trigger_friendship_notification(); Type: COMMENT; Schema: vibetype_private; Owner: ci
--

COMMENT ON FUNCTION vibetype_private.trigger_friendship_notification() IS 'Adds a notification for the channel `friendship_requested` to the recipient of a new friendship request, and for `friendship_accepted` to the requester of an accepted one. The language is the one of the recipient''s own contact, `en` without one.';


--
-- Name: trigger_guest_count_delete(); Type: FUNCTION; Schema: vibetype_private; Owner: ci
--

CREATE FUNCTION vibetype_private.trigger_guest_count_delete() RETURNS trigger
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'pg_catalog', 'public', 'pg_temp'
    AS $$
BEGIN
  PERFORM 1
  FROM vibetype.event
  WHERE id IN (SELECT event_id FROM guest_deleted)
  ORDER BY id
  FOR UPDATE;

  UPDATE vibetype.event
  SET guest_count = event.guest_count - g.guest_count,
      guest_count_accepted = event.guest_count_accepted - g.guest_count_accepted
  FROM (
    SELECT event_id,
           SUM(1 + companion_count)::INTEGER AS guest_count,
           (COALESCE(SUM(1 + companion_count) FILTER (WHERE COALESCE(feedback_override, feedback) = 'accepted'), 0))::INTEGER AS guest_count_accepted
    FROM guest_deleted
    GROUP BY event_id
  ) g
  WHERE event.id = g.event_id;

  RETURN NULL;
END;
$$;


ALTER FUNCTION vibetype_private.trigger_guest_count_delete() OWNER TO ci;

--
-- Name: FUNCTION trigger_guest_count_delete(); Type: COMMENT; Schema: vibetype_private; Owner: ci
--

COMMENT ON FUNCTION vibetype_private.trigger_guest_count_delete() IS 'Subtracts the guests of a delete statement from the guest counts of their events.';


--
-- Name: trigger_guest_count_insert(); Type: FUNCTION; Schema: vibetype_private; Owner: ci
--

CREATE FUNCTION vibetype_private.trigger_guest_count_insert() RETURNS trigger
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'pg_catalog', 'public', 'pg_temp'
    AS $$
BEGIN
  PERFORM 1
  FROM vibetype.event
  WHERE id IN (SELECT event_id FROM guest_inserted)
  ORDER BY id
  FOR UPDATE;

  UPDATE vibetype.event
  SET guest_count = event.guest_count + g.guest_count,
      guest_count_accepted = event.guest_count_accepted + g.guest_count_accepted
  FROM (
    SELECT event_id,
           SUM(1 + companion_count)::INTEGER AS guest_count,
           (COALESCE(SUM(1 + companion_count) FILTER (WHERE COALESCE(feedback_override, feedback) = 'accepted'), 0))::INTEGER AS guest_count_accepted
    FROM guest_inserted
    GROUP BY event_id
  ) g
  WHERE event.id = g.event_id;

  IF EXISTS (
    SELECT 1
    FROM vibetype.event
    WHERE id IN (SELECT event_id FROM guest_inserted)
      AND guest_count > guest_count_maximum
  ) THEN
    RAISE 'The event''s maximum guest count is reached.' USING ERRCODE = 'VTGCM';
  END IF;

  RETURN NULL;
END;
$$;


ALTER FUNCTION vibetype_private.trigger_guest_count_insert() OWNER TO ci;

--
-- Name: FUNCTION trigger_guest_count_insert(); Type: COMMENT; Schema: vibetype_private; Owner: ci
--

COMMENT ON FUNCTION vibetype_private.trigger_guest_count_insert() IS 'Adds the guests of an insert statement to the guest counts of their events.';


--
-- Name: trigger_guest_count_update(); Type: FUNCTION; Schema: vibetype_private; Owner: ci
--

CREATE FUNCTION vibetype_private.trigger_guest_count_update() RETURNS trigger
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'pg_catalog', 'public', 'pg_temp'
    AS $$
DECLARE
  _exceeded BOOLEAN;
BEGIN
  PERFORM 1
  FROM vibetype.event
  WHERE id IN (
    SELECT n.event_id
    FROM guest_updated_new n
    JOIN guest_updated_old o ON o.id = n.id
    WHERE n.companion_count <> o.companion_count
      OR n.feedback IS DISTINCT FROM o.feedback
      OR n.feedback_override IS DISTINCT FROM o.feedback_override
  )
  ORDER BY id
  FOR UPDATE;

  WITH delta AS (
    SELECT n.event_id,
           SUM(n.companion_count - o.companion_count)::INTEGER AS delta,
           SUM(
             (CASE WHEN COALESCE(n.feedback_override, n.feedback) = 'accepted' THEN 1 + n.companion_count ELSE 0 END)
             - (CASE WHEN COALESCE(o.feedback_override, o.feedback) = 'accepted' THEN 1 + o.companion_count ELSE 0 END)
           )::INTEGER AS delta_accepted
    FROM guest_updated_new n
    JOIN guest_updated_old o ON o.id = n.id
    GROUP BY n.event_id
    HAVING SUM(n.companion_count - o.companion_count) <> 0
      OR SUM(
        (CASE WHEN COALESCE(n.feedback_override, n.feedback) = 'accepted' THEN 1 + n.companion_count ELSE 0 END)
        - (CASE WHEN COALESCE(o.feedback_override, o.feedback) = 'accepted' THEN 1 + o.companion_count ELSE 0 END)
      ) <> 0
  ),
  updated AS (
    UPDATE vibetype.event
    SET guest_count = event.guest_count + delta.delta,
        guest_count_accepted = event.guest_count_accepted + delta.delta_accepted
    FROM delta
    WHERE event.id = delta.event_id
    RETURNING event.guest_count, event.guest_count_maximum, delta.delta
  )
  SELECT COALESCE(bool_or(delta > 0 AND guest_count > guest_count_maximum), FALSE)
  INTO _exceeded
  FROM updated;

  IF _exceeded THEN
    RAISE 'The event''s maximum guest count is reached.' USING ERRCODE = 'VTGCM';
  END IF;

  RETURN NULL;
END;
$$;


ALTER FUNCTION vibetype_private.trigger_guest_count_update() OWNER TO ci;

--
-- Name: FUNCTION trigger_guest_count_update(); Type: COMMENT; Schema: vibetype_private; Owner: ci
--

COMMENT ON FUNCTION vibetype_private.trigger_guest_count_update() IS 'Applies the change of the guests'' companion counts and effective feedback of an update statement to the guest counts of their events.';


--
-- Name: trigger_guest_feedback_deadline(); Type: FUNCTION; Schema: vibetype_private; Owner: ci
--

CREATE FUNCTION vibetype_private.trigger_guest_feedback_deadline() RETURNS trigger
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'pg_catalog', 'public', 'pg_temp'
    AS $$
BEGIN
  IF EXISTS (
    SELECT 1
    FROM vibetype.event e
    WHERE e.id = NEW.event_id
      AND e.feedback_deadline <= CURRENT_TIMESTAMP
      AND e.created_by IS DISTINCT FROM vibetype.invoker_account_id()
  ) THEN
    RAISE 'The event''s feedback deadline has passed.' USING ERRCODE = 'VTFDP';
  END IF;

  RETURN NEW;
END;
$$;


ALTER FUNCTION vibetype_private.trigger_guest_feedback_deadline() OWNER TO ci;

--
-- Name: FUNCTION trigger_guest_feedback_deadline(); Type: COMMENT; Schema: vibetype_private; Owner: ci
--

COMMENT ON FUNCTION vibetype_private.trigger_guest_feedback_deadline() IS 'Rejects feedback from anyone but the organizer once the event''s feedback deadline has passed.';


--
-- Name: tsquery_prefix(regconfig, text); Type: FUNCTION; Schema: vibetype_private; Owner: ci
--

CREATE FUNCTION vibetype_private.tsquery_prefix(ts_config regconfig, search_text text) RETURNS tsquery
    LANGUAGE sql STABLE STRICT
    AS $$
  -- Builds an AND of prefix-matched lexemes (e.g. 'conc:*') so the last, possibly incomplete, word of a live-typed query matches by prefix instead of requiring a full word.
  -- Without lexemes (e.g. only stop words) this is NULL rather than an empty tsquery, which `@@` treats the same way but whose literal raises a NOTICE every time the body is parsed.
  SELECT string_agg(lexeme || ':*', ' & ')::tsquery
  FROM unnest(tsvector_to_array(to_tsvector(tsquery_prefix.ts_config, tsquery_prefix.search_text))) AS lexeme;
$$;


ALTER FUNCTION vibetype_private.tsquery_prefix(ts_config regconfig, search_text text) OWNER TO ci;

--
-- Name: FUNCTION tsquery_prefix(ts_config regconfig, search_text text); Type: COMMENT; Schema: vibetype_private; Owner: ci
--

COMMENT ON FUNCTION vibetype_private.tsquery_prefix(ts_config regconfig, search_text text) IS 'Converts free text into a prefix-matching tsquery for the given text search configuration.';


--
-- Name: upload_is_own(uuid); Type: FUNCTION; Schema: vibetype_private; Owner: ci
--

CREATE FUNCTION vibetype_private.upload_is_own(upload_id uuid) RETURNS boolean
    LANGUAGE sql STABLE STRICT SECURITY DEFINER
    SET search_path TO 'pg_catalog', 'public', 'pg_temp'
    AS $$
  SELECT EXISTS (
    SELECT 1
    FROM vibetype.upload u
    WHERE u.id = upload_is_own.upload_id
      AND u.created_by = vibetype.invoker_account_id()
  );
$$;


ALTER FUNCTION vibetype_private.upload_is_own(upload_id uuid) OWNER TO ci;

--
-- Name: FUNCTION upload_is_own(upload_id uuid); Type: COMMENT; Schema: vibetype_private; Owner: ci
--

COMMENT ON FUNCTION vibetype_private.upload_is_own(upload_id uuid) IS 'Returns whether the given upload was created by the invoker.';


--
-- Name: account_block; Type: TABLE; Schema: vibetype; Owner: ci
--

CREATE TABLE vibetype.account_block (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    blocked_account_id uuid NOT NULL,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    created_by uuid NOT NULL,
    CONSTRAINT account_block_check CHECK ((created_by <> blocked_account_id))
);


ALTER TABLE vibetype.account_block OWNER TO ci;

--
-- Name: TABLE account_block; Type: COMMENT; Schema: vibetype; Owner: ci
--

COMMENT ON TABLE vibetype.account_block IS '@behavior -update
Blocking of one account by another.';


--
-- Name: COLUMN account_block.id; Type: COMMENT; Schema: vibetype; Owner: ci
--

COMMENT ON COLUMN vibetype.account_block.id IS '@behavior -insert
The account block''s internal id.';


--
-- Name: COLUMN account_block.blocked_account_id; Type: COMMENT; Schema: vibetype; Owner: ci
--

COMMENT ON COLUMN vibetype.account_block.blocked_account_id IS 'The account id of the user who is blocked.';


--
-- Name: COLUMN account_block.created_at; Type: COMMENT; Schema: vibetype; Owner: ci
--

COMMENT ON COLUMN vibetype.account_block.created_at IS '@behavior -insert
Timestamp of when the account block was created.';


--
-- Name: COLUMN account_block.created_by; Type: COMMENT; Schema: vibetype; Owner: ci
--

COMMENT ON COLUMN vibetype.account_block.created_by IS 'The account id of the user who created the account block.';


--
-- Name: account_social_network; Type: TABLE; Schema: vibetype; Owner: ci
--

CREATE TABLE vibetype.account_social_network (
    account_id uuid NOT NULL,
    social_network vibetype.social_network NOT NULL,
    social_network_username text NOT NULL
);


ALTER TABLE vibetype.account_social_network OWNER TO ci;

--
-- Name: TABLE account_social_network; Type: COMMENT; Schema: vibetype; Owner: ci
--

COMMENT ON TABLE vibetype.account_social_network IS 'Links accounts to their social media profiles. Each entry represents a specific social network and associated username for an account.';


--
-- Name: COLUMN account_social_network.account_id; Type: COMMENT; Schema: vibetype; Owner: ci
--

COMMENT ON COLUMN vibetype.account_social_network.account_id IS 'The unique identifier of the account.';


--
-- Name: COLUMN account_social_network.social_network; Type: COMMENT; Schema: vibetype; Owner: ci
--

COMMENT ON COLUMN vibetype.account_social_network.social_network IS 'The social network to which the account is linked.';


--
-- Name: COLUMN account_social_network.social_network_username; Type: COMMENT; Schema: vibetype; Owner: ci
--

COMMENT ON COLUMN vibetype.account_social_network.social_network_username IS 'The username of the account on the specified social network.';


--
-- Name: achievement; Type: TABLE; Schema: vibetype; Owner: ci
--

CREATE TABLE vibetype.achievement (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    account_id uuid NOT NULL,
    achievement vibetype.achievement_type NOT NULL,
    level integer DEFAULT 1 NOT NULL,
    CONSTRAINT achievement_level_check CHECK ((level > 0))
);


ALTER TABLE vibetype.achievement OWNER TO ci;

--
-- Name: TABLE achievement; Type: COMMENT; Schema: vibetype; Owner: ci
--

COMMENT ON TABLE vibetype.achievement IS 'Achievements unlocked by users.';


--
-- Name: COLUMN achievement.id; Type: COMMENT; Schema: vibetype; Owner: ci
--

COMMENT ON COLUMN vibetype.achievement.id IS 'The achievement unlock''s internal id.';


--
-- Name: COLUMN achievement.account_id; Type: COMMENT; Schema: vibetype; Owner: ci
--

COMMENT ON COLUMN vibetype.achievement.account_id IS 'The account which unlocked the achievement.';


--
-- Name: COLUMN achievement.achievement; Type: COMMENT; Schema: vibetype; Owner: ci
--

COMMENT ON COLUMN vibetype.achievement.achievement IS 'The unlock''s achievement.';


--
-- Name: COLUMN achievement.level; Type: COMMENT; Schema: vibetype; Owner: ci
--

COMMENT ON COLUMN vibetype.achievement.level IS 'The achievement unlock''s level.';


--
-- Name: address; Type: TABLE; Schema: vibetype; Owner: ci
--

CREATE TABLE vibetype.address (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    city text,
    country text,
    line_1 text,
    line_2 text,
    location public.geography(Point,4326),
    name text NOT NULL,
    postal_code text,
    region text,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    created_by uuid NOT NULL,
    updated_at timestamp with time zone,
    updated_by uuid,
    CONSTRAINT address_city_check CHECK (((char_length(city) > 0) AND (char_length(city) <= 300))),
    CONSTRAINT address_country_check CHECK (((char_length(country) > 0) AND (char_length(country) <= 300))),
    CONSTRAINT address_line_1_check CHECK (((char_length(line_1) > 0) AND (char_length(line_1) <= 300))),
    CONSTRAINT address_line_2_check CHECK (((char_length(line_2) > 0) AND (char_length(line_2) <= 300))),
    CONSTRAINT address_name_check CHECK (((char_length(name) > 0) AND (char_length(name) <= 300))),
    CONSTRAINT address_postal_code_check CHECK (((char_length(postal_code) > 0) AND (char_length(postal_code) <= 20))),
    CONSTRAINT address_region_check CHECK (((char_length(region) > 0) AND (char_length(region) <= 300)))
);


ALTER TABLE vibetype.address OWNER TO ci;

--
-- Name: TABLE address; Type: COMMENT; Schema: vibetype; Owner: ci
--

COMMENT ON TABLE vibetype.address IS 'Stores detailed address information, including lines, city, state, country, and metadata.';


--
-- Name: COLUMN address.id; Type: COMMENT; Schema: vibetype; Owner: ci
--

COMMENT ON COLUMN vibetype.address.id IS '@behavior -insert -update
Primary key, uniquely identifies each address.';


--
-- Name: COLUMN address.city; Type: COMMENT; Schema: vibetype; Owner: ci
--

COMMENT ON COLUMN vibetype.address.city IS 'City of the address. Must be between 1 and 300 characters.';


--
-- Name: COLUMN address.country; Type: COMMENT; Schema: vibetype; Owner: ci
--

COMMENT ON COLUMN vibetype.address.country IS 'Country of the address. Must be between 1 and 300 characters.';


--
-- Name: COLUMN address.line_1; Type: COMMENT; Schema: vibetype; Owner: ci
--

COMMENT ON COLUMN vibetype.address.line_1 IS 'First line of the address (e.g., street address). Must be between 1 and 300 characters.';


--
-- Name: COLUMN address.line_2; Type: COMMENT; Schema: vibetype; Owner: ci
--

COMMENT ON COLUMN vibetype.address.line_2 IS 'Second line of the address, if needed. Must be between 1 and 300 characters.';


--
-- Name: COLUMN address.location; Type: COMMENT; Schema: vibetype; Owner: ci
--

COMMENT ON COLUMN vibetype.address.location IS 'The geographic location of the address.';


--
-- Name: COLUMN address.name; Type: COMMENT; Schema: vibetype; Owner: ci
--

COMMENT ON COLUMN vibetype.address.name IS 'Person or company name. Must be between 1 and 300 characters.';


--
-- Name: COLUMN address.postal_code; Type: COMMENT; Schema: vibetype; Owner: ci
--

COMMENT ON COLUMN vibetype.address.postal_code IS 'Postal or ZIP code for the address. Must be between 1 and 20 characters.';


--
-- Name: COLUMN address.region; Type: COMMENT; Schema: vibetype; Owner: ci
--

COMMENT ON COLUMN vibetype.address.region IS 'Region of the address (e.g., state, province, county, department or territory). Must be between 1 and 300 characters.';


--
-- Name: COLUMN address.created_at; Type: COMMENT; Schema: vibetype; Owner: ci
--

COMMENT ON COLUMN vibetype.address.created_at IS '@behavior -insert -update
Timestamp when the address was created. Defaults to the current timestamp.';


--
-- Name: COLUMN address.created_by; Type: COMMENT; Schema: vibetype; Owner: ci
--

COMMENT ON COLUMN vibetype.address.created_by IS '@behavior -update
Reference to the account that created the address.';


--
-- Name: COLUMN address.updated_at; Type: COMMENT; Schema: vibetype; Owner: ci
--

COMMENT ON COLUMN vibetype.address.updated_at IS '@behavior -insert -update
Timestamp when the address was last updated.';


--
-- Name: COLUMN address.updated_by; Type: COMMENT; Schema: vibetype; Owner: ci
--

COMMENT ON COLUMN vibetype.address.updated_by IS '@behavior -insert -update
Reference to the account that last updated the address.';


--
-- Name: app; Type: TABLE; Schema: vibetype; Owner: ci
--

CREATE TABLE vibetype.app (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    name text NOT NULL,
    icon_svg text NOT NULL,
    url text NOT NULL,
    url_attendance text NOT NULL,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    created_by uuid NOT NULL,
    CONSTRAINT app_icon_svg_check CHECK (((char_length(icon_svg) > 0) AND (char_length(icon_svg) <= 50000))),
    CONSTRAINT app_name_check CHECK (((char_length(name) > 0) AND (char_length(name) <= 100))),
    CONSTRAINT app_url_attendance_check CHECK (((char_length(url_attendance) > 0) AND (char_length(url_attendance) <= 2000) AND (url_attendance ~ '^https://[^[:space:]]+$'::text))),
    CONSTRAINT app_url_check CHECK (((char_length(url) > 0) AND (char_length(url) <= 2000) AND (url ~ '^https://[^[:space:]]+$'::text)))
);


ALTER TABLE vibetype.app OWNER TO ci;

--
-- Name: TABLE app; Type: COMMENT; Schema: vibetype; Owner: ci
--

COMMENT ON TABLE vibetype.app IS '@behavior -insert -update -delete
Integrations that can be added to events. Each app has a name, icon, and an endpoint for attendance management.';


--
-- Name: COLUMN app.id; Type: COMMENT; Schema: vibetype; Owner: ci
--

COMMENT ON COLUMN vibetype.app.id IS 'A unique reference for this app.';


--
-- Name: COLUMN app.name; Type: COMMENT; Schema: vibetype; Owner: ci
--

COMMENT ON COLUMN vibetype.app.name IS 'The name of the app.';


--
-- Name: COLUMN app.icon_svg; Type: COMMENT; Schema: vibetype; Owner: ci
--

COMMENT ON COLUMN vibetype.app.icon_svg IS 'An SVG icon for displaying the app.';


--
-- Name: COLUMN app.url; Type: COMMENT; Schema: vibetype; Owner: ci
--

COMMENT ON COLUMN vibetype.app.url IS 'The main URL of the app.';


--
-- Name: COLUMN app.url_attendance; Type: COMMENT; Schema: vibetype; Owner: ci
--

COMMENT ON COLUMN vibetype.app.url_attendance IS 'The URL endpoint for managing attendance.';


--
-- Name: COLUMN app.created_at; Type: COMMENT; Schema: vibetype; Owner: ci
--

COMMENT ON COLUMN vibetype.app.created_at IS 'When the app was created.';


--
-- Name: COLUMN app.created_by; Type: COMMENT; Schema: vibetype; Owner: ci
--

COMMENT ON COLUMN vibetype.app.created_by IS 'Who created this app.';


--
-- Name: attendance; Type: TABLE; Schema: vibetype; Owner: ci
--

CREATE TABLE vibetype.attendance (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    checked_out boolean,
    contact_id uuid,
    guest_id uuid NOT NULL,
    tag_serial_number text,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    updated_at timestamp with time zone,
    updated_by uuid,
    CONSTRAINT attendance_tag_serial_number_check CHECK ((char_length(tag_serial_number) <= 100))
);


ALTER TABLE vibetype.attendance OWNER TO ci;

--
-- Name: TABLE attendance; Type: COMMENT; Schema: vibetype; Owner: ci
--

COMMENT ON TABLE vibetype.attendance IS '@behavior -delete
Keeps track of when someone arrives and leaves an event. Each person can only be checked in once.';


--
-- Name: COLUMN attendance.id; Type: COMMENT; Schema: vibetype; Owner: ci
--

COMMENT ON COLUMN vibetype.attendance.id IS '@behavior -insert -update
A unique reference for this entry.';


--
-- Name: COLUMN attendance.checked_out; Type: COMMENT; Schema: vibetype; Owner: ci
--

COMMENT ON COLUMN vibetype.attendance.checked_out IS '@behavior -insert
Shows if the person has left. When this turns on, the time is saved automatically.';


--
-- Name: COLUMN attendance.contact_id; Type: COMMENT; Schema: vibetype; Owner: ci
--

COMMENT ON COLUMN vibetype.attendance.contact_id IS '@behavior -update
The contact information available to anyone with access to this attendance entry. This may differ from the guest information if the guest provided different details at check-in.';


--
-- Name: COLUMN attendance.guest_id; Type: COMMENT; Schema: vibetype; Owner: ci
--

COMMENT ON COLUMN vibetype.attendance.guest_id IS '@behavior -update
Who this entry is for.';


--
-- Name: COLUMN attendance.tag_serial_number; Type: COMMENT; Schema: vibetype; Owner: ci
--

COMMENT ON COLUMN vibetype.attendance.tag_serial_number IS 'The serial number of the physical tag written for this entry, which tells a tag apart from a copy that carries the same link.';


--
-- Name: COLUMN attendance.created_at; Type: COMMENT; Schema: vibetype; Owner: ci
--

COMMENT ON COLUMN vibetype.attendance.created_at IS '@behavior -insert -update
When the entry was created (the check-in time).';


--
-- Name: COLUMN attendance.updated_at; Type: COMMENT; Schema: vibetype; Owner: ci
--

COMMENT ON COLUMN vibetype.attendance.updated_at IS '@behavior -insert -update
When this entry was last changed. If someone checks out, this shows the checkout time.';


--
-- Name: COLUMN attendance.updated_by; Type: COMMENT; Schema: vibetype; Owner: ci
--

COMMENT ON COLUMN vibetype.attendance.updated_by IS '@behavior -insert -update
Who last changed this entry. This may be empty if done without signing in.';


--
-- Name: device; Type: TABLE; Schema: vibetype; Owner: ci
--

CREATE TABLE vibetype.device (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    fcm_token text NOT NULL,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    created_by uuid NOT NULL,
    updated_at timestamp with time zone,
    updated_by uuid,
    CONSTRAINT device_fcm_token_check CHECK (((char_length(fcm_token) > 0) AND (char_length(fcm_token) <= 300)))
);


ALTER TABLE vibetype.device OWNER TO ci;

--
-- Name: TABLE device; Type: COMMENT; Schema: vibetype; Owner: ci
--

COMMENT ON TABLE vibetype.device IS 'A device that''s assigned to an account.';


--
-- Name: COLUMN device.id; Type: COMMENT; Schema: vibetype; Owner: ci
--

COMMENT ON COLUMN vibetype.device.id IS '@behavior -insert -update
The internal id of the device.';


--
-- Name: COLUMN device.fcm_token; Type: COMMENT; Schema: vibetype; Owner: ci
--

COMMENT ON COLUMN vibetype.device.fcm_token IS 'The Firebase Cloud Messaging token of the device that''s used to deliver notifications. Must be non-empty and not exceed 300 characters.';


--
-- Name: COLUMN device.created_at; Type: COMMENT; Schema: vibetype; Owner: ci
--

COMMENT ON COLUMN vibetype.device.created_at IS '@behavior -insert -update
Timestamp when the device was created. Defaults to the current timestamp.';


--
-- Name: COLUMN device.created_by; Type: COMMENT; Schema: vibetype; Owner: ci
--

COMMENT ON COLUMN vibetype.device.created_by IS '@behavior -update
Reference to the account that created the device.';


--
-- Name: COLUMN device.updated_at; Type: COMMENT; Schema: vibetype; Owner: ci
--

COMMENT ON COLUMN vibetype.device.updated_at IS '@behavior -insert -update
Timestamp when the device was last updated.';


--
-- Name: COLUMN device.updated_by; Type: COMMENT; Schema: vibetype; Owner: ci
--

COMMENT ON COLUMN vibetype.device.updated_by IS '@behavior -insert -update
Reference to the account that last updated the device.';


--
-- Name: event_app; Type: TABLE; Schema: vibetype; Owner: ci
--

CREATE TABLE vibetype.event_app (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    app_id uuid NOT NULL,
    event_id uuid NOT NULL,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    created_by uuid NOT NULL
);


ALTER TABLE vibetype.event_app OWNER TO ci;

--
-- Name: TABLE event_app; Type: COMMENT; Schema: vibetype; Owner: ci
--

COMMENT ON TABLE vibetype.event_app IS '@behavior -insert -update -delete
Records which apps are installed on which events.';


--
-- Name: COLUMN event_app.id; Type: COMMENT; Schema: vibetype; Owner: ci
--

COMMENT ON COLUMN vibetype.event_app.id IS '@behavior -insert -update
A unique reference for this installation.';


--
-- Name: COLUMN event_app.app_id; Type: COMMENT; Schema: vibetype; Owner: ci
--

COMMENT ON COLUMN vibetype.event_app.app_id IS '@behavior -update
The app that is installed.';


--
-- Name: COLUMN event_app.event_id; Type: COMMENT; Schema: vibetype; Owner: ci
--

COMMENT ON COLUMN vibetype.event_app.event_id IS '@behavior -update
The event the app is installed on.';


--
-- Name: COLUMN event_app.created_at; Type: COMMENT; Schema: vibetype; Owner: ci
--

COMMENT ON COLUMN vibetype.event_app.created_at IS '@behavior -insert -update
When the app was installed.';


--
-- Name: COLUMN event_app.created_by; Type: COMMENT; Schema: vibetype; Owner: ci
--

COMMENT ON COLUMN vibetype.event_app.created_by IS '@behavior -update
Who installed this app.';


--
-- Name: event_category; Type: TABLE; Schema: vibetype; Owner: ci
--

CREATE TABLE vibetype.event_category (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    name text NOT NULL
);


ALTER TABLE vibetype.event_category OWNER TO ci;

--
-- Name: TABLE event_category; Type: COMMENT; Schema: vibetype; Owner: ci
--

COMMENT ON TABLE vibetype.event_category IS '@behavior -insert -update -delete
Event categories.';


--
-- Name: COLUMN event_category.id; Type: COMMENT; Schema: vibetype; Owner: ci
--

COMMENT ON COLUMN vibetype.event_category.id IS 'The id of the event category.';


--
-- Name: COLUMN event_category.name; Type: COMMENT; Schema: vibetype; Owner: ci
--

COMMENT ON COLUMN vibetype.event_category.name IS 'A category name.';


--
-- Name: event_category_mapping; Type: TABLE; Schema: vibetype; Owner: ci
--

CREATE TABLE vibetype.event_category_mapping (
    event_id uuid NOT NULL,
    category_id uuid NOT NULL
);


ALTER TABLE vibetype.event_category_mapping OWNER TO ci;

--
-- Name: TABLE event_category_mapping; Type: COMMENT; Schema: vibetype; Owner: ci
--

COMMENT ON TABLE vibetype.event_category_mapping IS 'Mapping events to categories (M:N relationship).';


--
-- Name: COLUMN event_category_mapping.event_id; Type: COMMENT; Schema: vibetype; Owner: ci
--

COMMENT ON COLUMN vibetype.event_category_mapping.event_id IS 'An event id.';


--
-- Name: COLUMN event_category_mapping.category_id; Type: COMMENT; Schema: vibetype; Owner: ci
--

COMMENT ON COLUMN vibetype.event_category_mapping.category_id IS 'A category id.';


--
-- Name: event_favorite; Type: TABLE; Schema: vibetype; Owner: ci
--

CREATE TABLE vibetype.event_favorite (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    event_id uuid NOT NULL,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    created_by uuid NOT NULL
);


ALTER TABLE vibetype.event_favorite OWNER TO ci;

--
-- Name: TABLE event_favorite; Type: COMMENT; Schema: vibetype; Owner: ci
--

COMMENT ON TABLE vibetype.event_favorite IS '@behavior -update
Stores user-specific event favorites, linking an event to the account that marked it as a favorite.';


--
-- Name: COLUMN event_favorite.id; Type: COMMENT; Schema: vibetype; Owner: ci
--

COMMENT ON COLUMN vibetype.event_favorite.id IS '@behavior -insert
Primary key, uniquely identifies each favorite entry.';


--
-- Name: COLUMN event_favorite.event_id; Type: COMMENT; Schema: vibetype; Owner: ci
--

COMMENT ON COLUMN vibetype.event_favorite.event_id IS 'Reference to the event that is marked as a favorite.';


--
-- Name: COLUMN event_favorite.created_at; Type: COMMENT; Schema: vibetype; Owner: ci
--

COMMENT ON COLUMN vibetype.event_favorite.created_at IS '@behavior -insert
Timestamp when the favorite was created. Defaults to the current timestamp.';


--
-- Name: COLUMN event_favorite.created_by; Type: COMMENT; Schema: vibetype; Owner: ci
--

COMMENT ON COLUMN vibetype.event_favorite.created_by IS 'Reference to the account that created the event favorite.';


--
-- Name: event_format; Type: TABLE; Schema: vibetype; Owner: ci
--

CREATE TABLE vibetype.event_format (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    name text NOT NULL
);


ALTER TABLE vibetype.event_format OWNER TO ci;

--
-- Name: TABLE event_format; Type: COMMENT; Schema: vibetype; Owner: ci
--

COMMENT ON TABLE vibetype.event_format IS '@behavior -insert -update -delete
Event formats.';


--
-- Name: COLUMN event_format.id; Type: COMMENT; Schema: vibetype; Owner: ci
--

COMMENT ON COLUMN vibetype.event_format.id IS 'The id of the event format.';


--
-- Name: COLUMN event_format.name; Type: COMMENT; Schema: vibetype; Owner: ci
--

COMMENT ON COLUMN vibetype.event_format.name IS 'The name of the event format.';


--
-- Name: event_format_mapping; Type: TABLE; Schema: vibetype; Owner: ci
--

CREATE TABLE vibetype.event_format_mapping (
    event_id uuid NOT NULL,
    format_id uuid NOT NULL
);


ALTER TABLE vibetype.event_format_mapping OWNER TO ci;

--
-- Name: TABLE event_format_mapping; Type: COMMENT; Schema: vibetype; Owner: ci
--

COMMENT ON TABLE vibetype.event_format_mapping IS 'Mapping events to formats (M:N relationship).';


--
-- Name: COLUMN event_format_mapping.event_id; Type: COMMENT; Schema: vibetype; Owner: ci
--

COMMENT ON COLUMN vibetype.event_format_mapping.event_id IS 'An event id.';


--
-- Name: COLUMN event_format_mapping.format_id; Type: COMMENT; Schema: vibetype; Owner: ci
--

COMMENT ON COLUMN vibetype.event_format_mapping.format_id IS 'A format id.';


--
-- Name: event_invitation_link; Type: TABLE; Schema: vibetype; Owner: ci
--

CREATE TABLE vibetype.event_invitation_link (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    event_id uuid NOT NULL,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL
);


ALTER TABLE vibetype.event_invitation_link OWNER TO ci;

--
-- Name: TABLE event_invitation_link; Type: COMMENT; Schema: vibetype; Owner: ci
--

COMMENT ON TABLE vibetype.event_invitation_link IS '@behavior -update
A general invitation link that lets anyone holding it join an event as a guest. Deleting it pauses the link, and creating a new one resets it.';


--
-- Name: COLUMN event_invitation_link.id; Type: COMMENT; Schema: vibetype; Owner: ci
--

COMMENT ON COLUMN vibetype.event_invitation_link.id IS '@behavior -insert
The link''s secret code and primary key.';


--
-- Name: COLUMN event_invitation_link.event_id; Type: COMMENT; Schema: vibetype; Owner: ci
--

COMMENT ON COLUMN vibetype.event_invitation_link.event_id IS 'Reference to the event the link invites to.';


--
-- Name: COLUMN event_invitation_link.created_at; Type: COMMENT; Schema: vibetype; Owner: ci
--

COMMENT ON COLUMN vibetype.event_invitation_link.created_at IS '@behavior -insert
Timestamp when the link was created. Defaults to the current timestamp.';


--
-- Name: event_recommendation; Type: TABLE; Schema: vibetype; Owner: ci
--

CREATE TABLE vibetype.event_recommendation (
    account_id uuid NOT NULL,
    event_id uuid NOT NULL,
    score real,
    predicted_score real
);


ALTER TABLE vibetype.event_recommendation OWNER TO ci;

--
-- Name: TABLE event_recommendation; Type: COMMENT; Schema: vibetype; Owner: ci
--

COMMENT ON TABLE vibetype.event_recommendation IS 'Events recommended to a user account (M:N relationship).';


--
-- Name: COLUMN event_recommendation.account_id; Type: COMMENT; Schema: vibetype; Owner: ci
--

COMMENT ON COLUMN vibetype.event_recommendation.account_id IS 'A user account id.';


--
-- Name: COLUMN event_recommendation.event_id; Type: COMMENT; Schema: vibetype; Owner: ci
--

COMMENT ON COLUMN vibetype.event_recommendation.event_id IS 'The predicted score of the recommendation.';


--
-- Name: COLUMN event_recommendation.score; Type: COMMENT; Schema: vibetype; Owner: ci
--

COMMENT ON COLUMN vibetype.event_recommendation.score IS 'An event id.';


--
-- Name: COLUMN event_recommendation.predicted_score; Type: COMMENT; Schema: vibetype; Owner: ci
--

COMMENT ON COLUMN vibetype.event_recommendation.predicted_score IS 'The score of the recommendation.';


--
-- Name: event_upload; Type: TABLE; Schema: vibetype; Owner: ci
--

CREATE TABLE vibetype.event_upload (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    event_id uuid NOT NULL,
    is_header_image boolean,
    upload_id uuid NOT NULL
);


ALTER TABLE vibetype.event_upload OWNER TO ci;

--
-- Name: TABLE event_upload; Type: COMMENT; Schema: vibetype; Owner: ci
--

COMMENT ON TABLE vibetype.event_upload IS 'Associates uploaded files with events.';


--
-- Name: COLUMN event_upload.id; Type: COMMENT; Schema: vibetype; Owner: ci
--

COMMENT ON COLUMN vibetype.event_upload.id IS '@behavior -insert -update
Primary key, uniquely identifies each event-upload association.';


--
-- Name: COLUMN event_upload.event_id; Type: COMMENT; Schema: vibetype; Owner: ci
--

COMMENT ON COLUMN vibetype.event_upload.event_id IS '@behavior -update
Reference to the event associated with the upload.';


--
-- Name: COLUMN event_upload.is_header_image; Type: COMMENT; Schema: vibetype; Owner: ci
--

COMMENT ON COLUMN vibetype.event_upload.is_header_image IS 'Optional boolean flag indicating if the upload is the header image for the event.';


--
-- Name: COLUMN event_upload.upload_id; Type: COMMENT; Schema: vibetype; Owner: ci
--

COMMENT ON COLUMN vibetype.event_upload.upload_id IS '@behavior -update
Reference to the uploaded file.';


--
-- Name: friendship; Type: TABLE; Schema: vibetype; Owner: ci
--

CREATE TABLE vibetype.friendship (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    a_account_id uuid NOT NULL,
    b_account_id uuid NOT NULL,
    status vibetype.friendship_status DEFAULT 'requested'::vibetype.friendship_status NOT NULL,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    created_by uuid NOT NULL,
    updated_at timestamp with time zone,
    updated_by uuid,
    CONSTRAINT friendship_creator_participant CHECK (((created_by = a_account_id) OR (created_by = b_account_id))),
    CONSTRAINT friendship_creator_updater_difference CHECK ((created_by <> updated_by)),
    CONSTRAINT friendship_ordering CHECK ((a_account_id < b_account_id)),
    CONSTRAINT friendship_updater_participant CHECK (((updated_by IS NULL) OR (updated_by = a_account_id) OR (updated_by = b_account_id)))
);


ALTER TABLE vibetype.friendship OWNER TO ci;

--
-- Name: TABLE friendship; Type: COMMENT; Schema: vibetype; Owner: ci
--

COMMENT ON TABLE vibetype.friendship IS 'A friend relation together with its status.';


--
-- Name: COLUMN friendship.id; Type: COMMENT; Schema: vibetype; Owner: ci
--

COMMENT ON COLUMN vibetype.friendship.id IS '@behavior -insert -update
The friend relation''s internal id.';


--
-- Name: COLUMN friendship.a_account_id; Type: COMMENT; Schema: vibetype; Owner: ci
--

COMMENT ON COLUMN vibetype.friendship.a_account_id IS '@behavior -update
The ''left'' side of the friend relation. It must be lexically less than the ''right'' side.';


--
-- Name: COLUMN friendship.b_account_id; Type: COMMENT; Schema: vibetype; Owner: ci
--

COMMENT ON COLUMN vibetype.friendship.b_account_id IS '@behavior -update
The ''right'' side of the friend relation. It must be lexically greater than the ''left'' side.';


--
-- Name: COLUMN friendship.status; Type: COMMENT; Schema: vibetype; Owner: ci
--

COMMENT ON COLUMN vibetype.friendship.status IS '@behavior -insert
The status of the friend relation.';


--
-- Name: COLUMN friendship.created_at; Type: COMMENT; Schema: vibetype; Owner: ci
--

COMMENT ON COLUMN vibetype.friendship.created_at IS '@behavior -insert -update
The timestamp when the friend relation was created.';


--
-- Name: COLUMN friendship.created_by; Type: COMMENT; Schema: vibetype; Owner: ci
--

COMMENT ON COLUMN vibetype.friendship.created_by IS '@behavior -update
The account that created the friend relation.';


--
-- Name: COLUMN friendship.updated_at; Type: COMMENT; Schema: vibetype; Owner: ci
--

COMMENT ON COLUMN vibetype.friendship.updated_at IS '@behavior -insert -update
The timestamp when the friend relation''s status was updated.';


--
-- Name: COLUMN friendship.updated_by; Type: COMMENT; Schema: vibetype; Owner: ci
--

COMMENT ON COLUMN vibetype.friendship.updated_by IS '@behavior -insert -update
The account that updated the friend relation''s status.';


--
-- Name: legal_term; Type: TABLE; Schema: vibetype; Owner: ci
--

CREATE TABLE vibetype.legal_term (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    language character varying(5) DEFAULT 'en'::character varying NOT NULL,
    term text NOT NULL,
    version character varying(20) NOT NULL,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT legal_term_language_check CHECK (((language)::text ~ '^[a-z]{2}(_[A-Z]{2})?$'::text)),
    CONSTRAINT legal_term_term_check CHECK (((char_length(term) > 0) AND (char_length(term) <= 500000))),
    CONSTRAINT legal_term_version_check CHECK (((version)::text ~ '^(0|[1-9]\d*)\.(0|[1-9]\d*)\.(0|[1-9]\d*)$'::text))
);


ALTER TABLE vibetype.legal_term OWNER TO ci;

--
-- Name: TABLE legal_term; Type: COMMENT; Schema: vibetype; Owner: ci
--

COMMENT ON TABLE vibetype.legal_term IS '@behavior -insert -update -delete
Legal terms like privacy policies or terms of service.';


--
-- Name: COLUMN legal_term.id; Type: COMMENT; Schema: vibetype; Owner: ci
--

COMMENT ON COLUMN vibetype.legal_term.id IS 'Unique identifier for each legal term.';


--
-- Name: COLUMN legal_term.language; Type: COMMENT; Schema: vibetype; Owner: ci
--

COMMENT ON COLUMN vibetype.legal_term.language IS 'Language code in ISO 639-1 format with optional region (e.g., `en` for English, `en_GB` for British English)';


--
-- Name: COLUMN legal_term.term; Type: COMMENT; Schema: vibetype; Owner: ci
--

COMMENT ON COLUMN vibetype.legal_term.term IS 'Text of the legal term. Markdown is expected to be used. It must be non-empty and cannot exceed 500,000 characters.';


--
-- Name: COLUMN legal_term.version; Type: COMMENT; Schema: vibetype; Owner: ci
--

COMMENT ON COLUMN vibetype.legal_term.version IS 'Semantic versioning string to track changes to the legal terms (format: `X.Y.Z`).';


--
-- Name: COLUMN legal_term.created_at; Type: COMMENT; Schema: vibetype; Owner: ci
--

COMMENT ON COLUMN vibetype.legal_term.created_at IS 'Timestamp when the term was created. Set to the current time by default.';


--
-- Name: legal_term_acceptance; Type: TABLE; Schema: vibetype; Owner: ci
--

CREATE TABLE vibetype.legal_term_acceptance (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    account_id uuid NOT NULL,
    legal_term_id uuid NOT NULL,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL
);


ALTER TABLE vibetype.legal_term_acceptance OWNER TO ci;

--
-- Name: TABLE legal_term_acceptance; Type: COMMENT; Schema: vibetype; Owner: ci
--

COMMENT ON TABLE vibetype.legal_term_acceptance IS '@behavior -update -delete
Tracks each user account''s acceptance of legal terms and conditions.';


--
-- Name: COLUMN legal_term_acceptance.id; Type: COMMENT; Schema: vibetype; Owner: ci
--

COMMENT ON COLUMN vibetype.legal_term_acceptance.id IS '@behavior -insert
Unique identifier for this legal term acceptance record. Automatically generated for each new acceptance.';


--
-- Name: COLUMN legal_term_acceptance.account_id; Type: COMMENT; Schema: vibetype; Owner: ci
--

COMMENT ON COLUMN vibetype.legal_term_acceptance.account_id IS 'The user account ID that accepted the legal terms. If the account is deleted, this acceptance record will also be deleted.';


--
-- Name: COLUMN legal_term_acceptance.legal_term_id; Type: COMMENT; Schema: vibetype; Owner: ci
--

COMMENT ON COLUMN vibetype.legal_term_acceptance.legal_term_id IS 'The ID of the legal terms that were accepted. Deletion of these legal terms is restricted while they are still referenced in this table.';


--
-- Name: COLUMN legal_term_acceptance.created_at; Type: COMMENT; Schema: vibetype; Owner: ci
--

COMMENT ON COLUMN vibetype.legal_term_acceptance.created_at IS '@behavior -insert
Timestamp showing when the legal terms were accepted, set automatically at the time of acceptance.';


--
-- Name: preference_event_category; Type: TABLE; Schema: vibetype; Owner: ci
--

CREATE TABLE vibetype.preference_event_category (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    account_id uuid NOT NULL,
    category_id uuid NOT NULL,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL
);


ALTER TABLE vibetype.preference_event_category OWNER TO ci;

--
-- Name: TABLE preference_event_category; Type: COMMENT; Schema: vibetype; Owner: ci
--

COMMENT ON TABLE vibetype.preference_event_category IS 'Event categories a user account is interested in (M:N relationship).';


--
-- Name: COLUMN preference_event_category.account_id; Type: COMMENT; Schema: vibetype; Owner: ci
--

COMMENT ON COLUMN vibetype.preference_event_category.account_id IS 'A user account id.';


--
-- Name: COLUMN preference_event_category.category_id; Type: COMMENT; Schema: vibetype; Owner: ci
--

COMMENT ON COLUMN vibetype.preference_event_category.category_id IS 'An event category id.';


--
-- Name: preference_event_format; Type: TABLE; Schema: vibetype; Owner: ci
--

CREATE TABLE vibetype.preference_event_format (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    account_id uuid NOT NULL,
    format_id uuid NOT NULL,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL
);


ALTER TABLE vibetype.preference_event_format OWNER TO ci;

--
-- Name: TABLE preference_event_format; Type: COMMENT; Schema: vibetype; Owner: ci
--

COMMENT ON TABLE vibetype.preference_event_format IS 'Event formats a user account is interested in (M:N relationship).';


--
-- Name: COLUMN preference_event_format.account_id; Type: COMMENT; Schema: vibetype; Owner: ci
--

COMMENT ON COLUMN vibetype.preference_event_format.account_id IS 'A user account id.';


--
-- Name: COLUMN preference_event_format.format_id; Type: COMMENT; Schema: vibetype; Owner: ci
--

COMMENT ON COLUMN vibetype.preference_event_format.format_id IS 'The id of an event format.';


--
-- Name: COLUMN preference_event_format.created_at; Type: COMMENT; Schema: vibetype; Owner: ci
--

COMMENT ON COLUMN vibetype.preference_event_format.created_at IS 'The timestammp when the record was created..';


--
-- Name: preference_event_location; Type: TABLE; Schema: vibetype; Owner: ci
--

CREATE TABLE vibetype.preference_event_location (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    location public.geography(Point,4326) NOT NULL,
    radius double precision NOT NULL,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    created_by uuid NOT NULL,
    CONSTRAINT preference_event_location_radius_check CHECK ((radius > (0)::double precision))
);


ALTER TABLE vibetype.preference_event_location OWNER TO ci;

--
-- Name: TABLE preference_event_location; Type: COMMENT; Schema: vibetype; Owner: ci
--

COMMENT ON TABLE vibetype.preference_event_location IS 'Stores preferred event locations for user accounts, including coordinates and search radius.';


--
-- Name: COLUMN preference_event_location.id; Type: COMMENT; Schema: vibetype; Owner: ci
--

COMMENT ON COLUMN vibetype.preference_event_location.id IS '@behavior -insert
Unique identifier for the preference record.';


--
-- Name: COLUMN preference_event_location.location; Type: COMMENT; Schema: vibetype; Owner: ci
--

COMMENT ON COLUMN vibetype.preference_event_location.location IS 'Geographical point representing the preferred location, derived from latitude and longitude.';


--
-- Name: COLUMN preference_event_location.radius; Type: COMMENT; Schema: vibetype; Owner: ci
--

COMMENT ON COLUMN vibetype.preference_event_location.radius IS 'Search radius in meters around the location where events are preferred. Must be positive.';


--
-- Name: COLUMN preference_event_location.created_at; Type: COMMENT; Schema: vibetype; Owner: ci
--

COMMENT ON COLUMN vibetype.preference_event_location.created_at IS '@behavior -insert
Timestamp of when the event location preference was created, defaults to the current timestamp.';


--
-- Name: COLUMN preference_event_location.created_by; Type: COMMENT; Schema: vibetype; Owner: ci
--

COMMENT ON COLUMN vibetype.preference_event_location.created_by IS 'Reference to the account that created the location preference.';


--
-- Name: preference_event_size; Type: TABLE; Schema: vibetype; Owner: ci
--

CREATE TABLE vibetype.preference_event_size (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    account_id uuid NOT NULL,
    event_size vibetype.event_size NOT NULL,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL
);


ALTER TABLE vibetype.preference_event_size OWNER TO ci;

--
-- Name: TABLE preference_event_size; Type: COMMENT; Schema: vibetype; Owner: ci
--

COMMENT ON TABLE vibetype.preference_event_size IS 'Table for the user accounts'' preferred event sizes (M:N relationship).';


--
-- Name: COLUMN preference_event_size.account_id; Type: COMMENT; Schema: vibetype; Owner: ci
--

COMMENT ON COLUMN vibetype.preference_event_size.account_id IS 'The account''s internal id.';


--
-- Name: COLUMN preference_event_size.event_size; Type: COMMENT; Schema: vibetype; Owner: ci
--

COMMENT ON COLUMN vibetype.preference_event_size.event_size IS 'A preferred event size.';


--
-- Name: COLUMN preference_event_size.created_at; Type: COMMENT; Schema: vibetype; Owner: ci
--

COMMENT ON COLUMN vibetype.preference_event_size.created_at IS '@behavior -insert -update
Timestamp of when the event size preference was created, defaults to the current timestamp.';


--
-- Name: profile_picture; Type: TABLE; Schema: vibetype; Owner: ci
--

CREATE TABLE vibetype.profile_picture (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    account_id uuid NOT NULL,
    upload_id uuid NOT NULL
);


ALTER TABLE vibetype.profile_picture OWNER TO ci;

--
-- Name: TABLE profile_picture; Type: COMMENT; Schema: vibetype; Owner: ci
--

COMMENT ON TABLE vibetype.profile_picture IS 'Mapping of account ids to upload ids.';


--
-- Name: COLUMN profile_picture.id; Type: COMMENT; Schema: vibetype; Owner: ci
--

COMMENT ON COLUMN vibetype.profile_picture.id IS '@behavior -insert -update
The profile picture''s internal id.';


--
-- Name: COLUMN profile_picture.account_id; Type: COMMENT; Schema: vibetype; Owner: ci
--

COMMENT ON COLUMN vibetype.profile_picture.account_id IS 'The account''s id.';


--
-- Name: COLUMN profile_picture.upload_id; Type: COMMENT; Schema: vibetype; Owner: ci
--

COMMENT ON COLUMN vibetype.profile_picture.upload_id IS 'The upload''s id.';


--
-- Name: report; Type: TABLE; Schema: vibetype; Owner: ci
--

CREATE TABLE vibetype.report (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    reason text NOT NULL,
    target_account_id uuid,
    target_event_id uuid,
    target_upload_id uuid,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    created_by uuid NOT NULL,
    CONSTRAINT report_check CHECK ((num_nonnulls(target_account_id, target_event_id, target_upload_id) = 1)),
    CONSTRAINT report_reason_check CHECK (((char_length(reason) > 0) AND (char_length(reason) <= 2000)))
);


ALTER TABLE vibetype.report OWNER TO ci;

--
-- Name: TABLE report; Type: COMMENT; Schema: vibetype; Owner: ci
--

COMMENT ON TABLE vibetype.report IS '@behavior -update -delete
Stores reports made by users on other users, events, or uploads for moderation purposes.';


--
-- Name: COLUMN report.id; Type: COMMENT; Schema: vibetype; Owner: ci
--

COMMENT ON COLUMN vibetype.report.id IS '@behavior -insert
Unique identifier for the report, generated randomly using UUIDs.';


--
-- Name: COLUMN report.reason; Type: COMMENT; Schema: vibetype; Owner: ci
--

COMMENT ON COLUMN vibetype.report.reason IS 'The reason for the report, provided by the reporting user. Must be non-empty and not exceed 2,000 characters.';


--
-- Name: COLUMN report.target_account_id; Type: COMMENT; Schema: vibetype; Owner: ci
--

COMMENT ON COLUMN vibetype.report.target_account_id IS 'The ID of the account being reported, if applicable.';


--
-- Name: COLUMN report.target_event_id; Type: COMMENT; Schema: vibetype; Owner: ci
--

COMMENT ON COLUMN vibetype.report.target_event_id IS 'The ID of the event being reported, if applicable.';


--
-- Name: COLUMN report.target_upload_id; Type: COMMENT; Schema: vibetype; Owner: ci
--

COMMENT ON COLUMN vibetype.report.target_upload_id IS 'The ID of the upload being reported, if applicable.';


--
-- Name: COLUMN report.created_at; Type: COMMENT; Schema: vibetype; Owner: ci
--

COMMENT ON COLUMN vibetype.report.created_at IS '@behavior -insert
Timestamp of when the report was created, defaults to the current timestamp.';


--
-- Name: COLUMN report.created_by; Type: COMMENT; Schema: vibetype; Owner: ci
--

COMMENT ON COLUMN vibetype.report.created_by IS 'The ID of the user who created the report.';


--
-- Name: CONSTRAINT report_check ON report; Type: COMMENT; Schema: vibetype; Owner: ci
--

COMMENT ON CONSTRAINT report_check ON vibetype.report IS 'Ensures that the report targets exactly one element (account, event, or upload).';


--
-- Name: CONSTRAINT report_reason_check ON report; Type: COMMENT; Schema: vibetype; Owner: ci
--

COMMENT ON CONSTRAINT report_reason_check ON vibetype.report IS 'Ensures the reason field contains between 1 and 2000 characters.';


--
-- Name: upload; Type: TABLE; Schema: vibetype; Owner: ci
--

CREATE TABLE vibetype.upload (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    name text,
    size_byte bigint NOT NULL,
    storage_key text,
    type text DEFAULT 'image'::text NOT NULL,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    created_by uuid NOT NULL,
    CONSTRAINT upload_name_check CHECK (((char_length(name) > 0) AND (char_length(name) <= 300))),
    CONSTRAINT upload_size_byte_check CHECK ((size_byte > 0))
);

ALTER TABLE ONLY vibetype.upload REPLICA IDENTITY FULL;


ALTER TABLE vibetype.upload OWNER TO ci;

--
-- Name: TABLE upload; Type: COMMENT; Schema: vibetype; Owner: ci
--

COMMENT ON TABLE vibetype.upload IS 'An upload.';


--
-- Name: COLUMN upload.id; Type: COMMENT; Schema: vibetype; Owner: ci
--

COMMENT ON COLUMN vibetype.upload.id IS '@behavior -insert -update
The upload''s internal id.';


--
-- Name: COLUMN upload.name; Type: COMMENT; Schema: vibetype; Owner: ci
--

COMMENT ON COLUMN vibetype.upload.name IS 'The name of the uploaded file. Must be non-empty and not exceed 300 characters.';


--
-- Name: COLUMN upload.size_byte; Type: COMMENT; Schema: vibetype; Owner: ci
--

COMMENT ON COLUMN vibetype.upload.size_byte IS '@behavior -update
The upload''s size in bytes.';


--
-- Name: COLUMN upload.storage_key; Type: COMMENT; Schema: vibetype; Owner: ci
--

COMMENT ON COLUMN vibetype.upload.storage_key IS '@behavior -insert -update
The upload''s storage key.';


--
-- Name: COLUMN upload.type; Type: COMMENT; Schema: vibetype; Owner: ci
--

COMMENT ON COLUMN vibetype.upload.type IS '@behavior -insert -update
The type of the uploaded file, default is ''image''.';


--
-- Name: COLUMN upload.created_at; Type: COMMENT; Schema: vibetype; Owner: ci
--

COMMENT ON COLUMN vibetype.upload.created_at IS '@behavior -insert -update
Timestamp of when the upload was created, defaults to the current timestamp.';


--
-- Name: COLUMN upload.created_by; Type: COMMENT; Schema: vibetype; Owner: ci
--

COMMENT ON COLUMN vibetype.upload.created_by IS 'The uploader''s account id.';


--
-- Name: account; Type: TABLE; Schema: vibetype_private; Owner: ci
--

CREATE TABLE vibetype_private.account (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    birth_date date,
    email_address text NOT NULL,
    email_address_verification uuid DEFAULT gen_random_uuid(),
    email_address_verification_valid_until timestamp with time zone,
    password_hash text NOT NULL,
    password_reset_verification uuid,
    password_reset_verification_valid_until timestamp with time zone,
    upload_quota_bytes bigint DEFAULT 1073741824 NOT NULL,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    last_activity timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    guest_claims uuid[],
    CONSTRAINT account_email_address_check CHECK ((char_length(email_address) <= 254))
);


ALTER TABLE vibetype_private.account OWNER TO ci;

--
-- Name: TABLE account; Type: COMMENT; Schema: vibetype_private; Owner: ci
--

COMMENT ON TABLE vibetype_private.account IS 'Private account data.';


--
-- Name: COLUMN account.id; Type: COMMENT; Schema: vibetype_private; Owner: ci
--

COMMENT ON COLUMN vibetype_private.account.id IS 'The account''s internal id.';


--
-- Name: COLUMN account.birth_date; Type: COMMENT; Schema: vibetype_private; Owner: ci
--

COMMENT ON COLUMN vibetype_private.account.birth_date IS 'The account owner''s date of birth.';


--
-- Name: COLUMN account.email_address; Type: COMMENT; Schema: vibetype_private; Owner: ci
--

COMMENT ON COLUMN vibetype_private.account.email_address IS 'The account''s email address for account related information. Must not exceed 254 characters (RFC 5321).';


--
-- Name: COLUMN account.email_address_verification; Type: COMMENT; Schema: vibetype_private; Owner: ci
--

COMMENT ON COLUMN vibetype_private.account.email_address_verification IS 'The UUID used to verify an email address, or null if already verified.';


--
-- Name: COLUMN account.email_address_verification_valid_until; Type: COMMENT; Schema: vibetype_private; Owner: ci
--

COMMENT ON COLUMN vibetype_private.account.email_address_verification_valid_until IS 'The timestamp until which an email address verification is valid.';


--
-- Name: COLUMN account.password_hash; Type: COMMENT; Schema: vibetype_private; Owner: ci
--

COMMENT ON COLUMN vibetype_private.account.password_hash IS 'The account''s password, hashed and salted.';


--
-- Name: COLUMN account.password_reset_verification; Type: COMMENT; Schema: vibetype_private; Owner: ci
--

COMMENT ON COLUMN vibetype_private.account.password_reset_verification IS 'The UUID used to reset a password, or null if there is no pending reset request.';


--
-- Name: COLUMN account.password_reset_verification_valid_until; Type: COMMENT; Schema: vibetype_private; Owner: ci
--

COMMENT ON COLUMN vibetype_private.account.password_reset_verification_valid_until IS 'The timestamp until which a password reset is valid.';


--
-- Name: COLUMN account.upload_quota_bytes; Type: COMMENT; Schema: vibetype_private; Owner: ci
--

COMMENT ON COLUMN vibetype_private.account.upload_quota_bytes IS 'The account''s upload quota in bytes.';


--
-- Name: COLUMN account.created_at; Type: COMMENT; Schema: vibetype_private; Owner: ci
--

COMMENT ON COLUMN vibetype_private.account.created_at IS 'Timestamp at which the account was created.';


--
-- Name: COLUMN account.last_activity; Type: COMMENT; Schema: vibetype_private; Owner: ci
--

COMMENT ON COLUMN vibetype_private.account.last_activity IS 'Timestamp at which the account last requested an access token.';


--
-- Name: COLUMN account.guest_claims; Type: COMMENT; Schema: vibetype_private; Owner: ci
--

COMMENT ON COLUMN vibetype_private.account.guest_claims IS 'The guests claimed by the session that registered the account, linked to it once its email address is verified.';


--
-- Name: achievement_code; Type: TABLE; Schema: vibetype_private; Owner: ci
--

CREATE TABLE vibetype_private.achievement_code (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    alias text NOT NULL,
    achievement vibetype.achievement_type NOT NULL,
    CONSTRAINT achievement_code_alias_check CHECK ((char_length(alias) <= 1000))
);


ALTER TABLE vibetype_private.achievement_code OWNER TO ci;

--
-- Name: TABLE achievement_code; Type: COMMENT; Schema: vibetype_private; Owner: ci
--

COMMENT ON TABLE vibetype_private.achievement_code IS 'Codes that unlock achievements.';


--
-- Name: COLUMN achievement_code.id; Type: COMMENT; Schema: vibetype_private; Owner: ci
--

COMMENT ON COLUMN vibetype_private.achievement_code.id IS 'The code that unlocks an achievement.';


--
-- Name: COLUMN achievement_code.alias; Type: COMMENT; Schema: vibetype_private; Owner: ci
--

COMMENT ON COLUMN vibetype_private.achievement_code.alias IS 'An alternative code, e.g. human readable, that unlocks an achievement. Must not exceed 1,000 characters.';


--
-- Name: COLUMN achievement_code.achievement; Type: COMMENT; Schema: vibetype_private; Owner: ci
--

COMMENT ON COLUMN vibetype_private.achievement_code.achievement IS 'The achievement that is unlocked by the code.';


--
-- Name: audit_log; Type: TABLE; Schema: vibetype_private; Owner: ci
--

CREATE TABLE vibetype_private.audit_log (
    id bigint NOT NULL,
    operation_type text NOT NULL,
    record_id text NOT NULL,
    schema_name text NOT NULL,
    table_name text NOT NULL,
    values_new jsonb,
    values_old jsonb,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    created_by text NOT NULL
);


ALTER TABLE vibetype_private.audit_log OWNER TO ci;

--
-- Name: TABLE audit_log; Type: COMMENT; Schema: vibetype_private; Owner: ci
--

COMMENT ON TABLE vibetype_private.audit_log IS 'Table for storing audit log records.';


--
-- Name: COLUMN audit_log.id; Type: COMMENT; Schema: vibetype_private; Owner: ci
--

COMMENT ON COLUMN vibetype_private.audit_log.id IS 'The audit log record''s internal id.';


--
-- Name: COLUMN audit_log.operation_type; Type: COMMENT; Schema: vibetype_private; Owner: ci
--

COMMENT ON COLUMN vibetype_private.audit_log.operation_type IS 'The operation which triggered the audit log record. Can be `INSERT`, `UPDATE`, or `DELETE`.';


--
-- Name: COLUMN audit_log.record_id; Type: COMMENT; Schema: vibetype_private; Owner: ci
--

COMMENT ON COLUMN vibetype_private.audit_log.record_id IS 'The primary key of the table record which triggered the audit log record.';


--
-- Name: COLUMN audit_log.schema_name; Type: COMMENT; Schema: vibetype_private; Owner: ci
--

COMMENT ON COLUMN vibetype_private.audit_log.schema_name IS 'The schema of the table which triggered this audit log record.';


--
-- Name: COLUMN audit_log.table_name; Type: COMMENT; Schema: vibetype_private; Owner: ci
--

COMMENT ON COLUMN vibetype_private.audit_log.table_name IS 'The operation on a table that triggered the audit log record.';


--
-- Name: COLUMN audit_log.values_new; Type: COMMENT; Schema: vibetype_private; Owner: ci
--

COMMENT ON COLUMN vibetype_private.audit_log.values_new IS 'The original values of the table record after the operation, `NULL` if operation is `DELETE`.';


--
-- Name: COLUMN audit_log.values_old; Type: COMMENT; Schema: vibetype_private; Owner: ci
--

COMMENT ON COLUMN vibetype_private.audit_log.values_old IS 'The original values of the table record before the operation, `NULL` if operation is `INSERT`.';


--
-- Name: COLUMN audit_log.created_at; Type: COMMENT; Schema: vibetype_private; Owner: ci
--

COMMENT ON COLUMN vibetype_private.audit_log.created_at IS 'The timestamp of when the audit log record was created.';


--
-- Name: COLUMN audit_log.created_by; Type: COMMENT; Schema: vibetype_private; Owner: ci
--

COMMENT ON COLUMN vibetype_private.audit_log.created_by IS 'The user that executed the operation on the table referred to by this audit log record.';


--
-- Name: audit_log_id_seq; Type: SEQUENCE; Schema: vibetype_private; Owner: ci
--

CREATE SEQUENCE vibetype_private.audit_log_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE vibetype_private.audit_log_id_seq OWNER TO ci;

--
-- Name: audit_log_id_seq; Type: SEQUENCE OWNED BY; Schema: vibetype_private; Owner: ci
--

ALTER SEQUENCE vibetype_private.audit_log_id_seq OWNED BY vibetype_private.audit_log.id;


--
-- Name: audit_log_trigger; Type: VIEW; Schema: vibetype_private; Owner: ci
--

CREATE VIEW vibetype_private.audit_log_trigger AS
 SELECT t.tgname AS trigger_name,
    n.nspname AS schema_name,
    c.relname AS table_name,
    t.tgenabled AS trigger_enabled,
    p.proname AS trigger_function
   FROM (((pg_trigger t
     JOIN pg_class c ON ((t.tgrelid = c.oid)))
     JOIN pg_namespace n ON ((c.relnamespace = n.oid)))
     JOIN pg_proc p ON ((t.tgfoid = p.oid)))
  WHERE ((t.tgname = 'z_indexed_audit_log_trigger'::name) AND (n.nspname = ANY (ARRAY['vibetype'::name, 'vibetype_private'::name])));


ALTER VIEW vibetype_private.audit_log_trigger OWNER TO ci;

--
-- Name: VIEW audit_log_trigger; Type: COMMENT; Schema: vibetype_private; Owner: ci
--

COMMENT ON VIEW vibetype_private.audit_log_trigger IS 'View showing all triggers named `z_indexed_audit_log_trigger` on tables in the `vibetype` or `vibetype_private` schema.';


--
-- Name: COLUMN audit_log_trigger.trigger_name; Type: COMMENT; Schema: vibetype_private; Owner: ci
--

COMMENT ON COLUMN vibetype_private.audit_log_trigger.trigger_name IS 'The name of the trigger, should be `z_indexed_audit_log_trigger`';


--
-- Name: COLUMN audit_log_trigger.schema_name; Type: COMMENT; Schema: vibetype_private; Owner: ci
--

COMMENT ON COLUMN vibetype_private.audit_log_trigger.schema_name IS 'The schema of the table for which this trigger was created.';


--
-- Name: COLUMN audit_log_trigger.table_name; Type: COMMENT; Schema: vibetype_private; Owner: ci
--

COMMENT ON COLUMN vibetype_private.audit_log_trigger.table_name IS 'The table for which this trigger was created.';


--
-- Name: COLUMN audit_log_trigger.trigger_enabled; Type: COMMENT; Schema: vibetype_private; Owner: ci
--

COMMENT ON COLUMN vibetype_private.audit_log_trigger.trigger_enabled IS 'A character indicating whether the trigger is enabled (`trigger_enabled != ''D''`) or disabled (`trigger_enabled = ''D''`).';


--
-- Name: COLUMN audit_log_trigger.trigger_function; Type: COMMENT; Schema: vibetype_private; Owner: ci
--

COMMENT ON COLUMN vibetype_private.audit_log_trigger.trigger_function IS 'The name of the function associated with the trigger.';


--
-- Name: email; Type: TABLE; Schema: vibetype_private; Owner: ci
--

CREATE TABLE vibetype_private.email (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    address text NOT NULL,
    address_hash text GENERATED ALWAYS AS (lower(address)) STORED,
    status vibetype_private.email_status NOT NULL,
    reason text,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    updated_at timestamp with time zone,
    updated_by uuid,
    CONSTRAINT email_address_check CHECK ((char_length(address) <= 254)),
    CONSTRAINT email_reason_check CHECK (((reason IS NULL) OR (char_length(reason) <= 512)))
);


ALTER TABLE vibetype_private.email OWNER TO ci;

--
-- Name: TABLE email; Type: COMMENT; Schema: vibetype_private; Owner: ci
--

COMMENT ON TABLE vibetype_private.email IS 'Tracks email addresses with a deliverability issue: hard bounces, spam complaints, or explicit unsubscribes.';


--
-- Name: COLUMN email.id; Type: COMMENT; Schema: vibetype_private; Owner: ci
--

COMMENT ON COLUMN vibetype_private.email.id IS 'Unique row identifier.';


--
-- Name: COLUMN email.address; Type: COMMENT; Schema: vibetype_private; Owner: ci
--

COMMENT ON COLUMN vibetype_private.email.address IS 'The affected email address. At most 254 characters (RFC 5321).';


--
-- Name: COLUMN email.address_hash; Type: COMMENT; Schema: vibetype_private; Owner: ci
--

COMMENT ON COLUMN vibetype_private.email.address_hash IS 'Lowercased version of the address, generated for case-insensitive lookups.';


--
-- Name: COLUMN email.status; Type: COMMENT; Schema: vibetype_private; Owner: ci
--

COMMENT ON COLUMN vibetype_private.email.status IS 'The deliverability status: active (no issue), bounced (hard/permanent bounce reported by SES), complained (spam complaint reported by SES), or unsubscribed (explicit user opt-out).';


--
-- Name: COLUMN email.reason; Type: COMMENT; Schema: vibetype_private; Owner: ci
--

COMMENT ON COLUMN vibetype_private.email.reason IS 'Optional human-readable reason (e.g. bounce subtype or complaint feedback type). At most 512 characters.';


--
-- Name: COLUMN email.created_at; Type: COMMENT; Schema: vibetype_private; Owner: ci
--

COMMENT ON COLUMN vibetype_private.email.created_at IS 'Timestamp when this status was first recorded.';


--
-- Name: COLUMN email.updated_at; Type: COMMENT; Schema: vibetype_private; Owner: ci
--

COMMENT ON COLUMN vibetype_private.email.updated_at IS 'Timestamp when this status was last updated.';


--
-- Name: COLUMN email.updated_by; Type: COMMENT; Schema: vibetype_private; Owner: ci
--

COMMENT ON COLUMN vibetype_private.email.updated_by IS 'Account that last updated this row, or NULL for service-triggered updates.';


--
-- Name: event_search_vector; Type: TABLE; Schema: vibetype_private; Owner: ci
--

CREATE TABLE vibetype_private.event_search_vector (
    event_id uuid NOT NULL,
    ts_config regconfig NOT NULL,
    search_vector tsvector NOT NULL
);


ALTER TABLE vibetype_private.event_search_vector OWNER TO ci;

--
-- Name: TABLE event_search_vector; Type: COMMENT; Schema: vibetype_private; Owner: ci
--

COMMENT ON TABLE vibetype_private.event_search_vector IS 'A per-text-search-configuration search vector for an event: one row per configuration `vibetype.language_iso_full_text_search()` currently maps a supported language to (deduplicated), plus a ''simple'' fallback row. Populated by `vibetype.event`''s search_vector trigger; not directly accessible to application roles, only through `vibetype.event_search_rank()`.';


--
-- Name: COLUMN event_search_vector.event_id; Type: COMMENT; Schema: vibetype_private; Owner: ci
--

COMMENT ON COLUMN vibetype_private.event_search_vector.event_id IS 'The event this search vector belongs to.';


--
-- Name: COLUMN event_search_vector.ts_config; Type: COMMENT; Schema: vibetype_private; Owner: ci
--

COMMENT ON COLUMN vibetype_private.event_search_vector.ts_config IS 'The text search configuration this vector was built with.';


--
-- Name: COLUMN event_search_vector.search_vector; Type: COMMENT; Schema: vibetype_private; Owner: ci
--

COMMENT ON COLUMN vibetype_private.event_search_vector.search_vector IS 'A vector used for full-text search on the event, built with ts_config.';


--
-- Name: friendship_pending; Type: TABLE; Schema: vibetype_private; Owner: ci
--

CREATE TABLE vibetype_private.friendship_pending (
    account_id uuid NOT NULL,
    contact_id uuid NOT NULL,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL
);


ALTER TABLE vibetype_private.friendship_pending OWNER TO ci;

--
-- Name: TABLE friendship_pending; Type: COMMENT; Schema: vibetype_private; Owner: ci
--

COMMENT ON TABLE vibetype_private.friendship_pending IS 'Friendship requests from an account to a contact that has no account yet.';


--
-- Name: COLUMN friendship_pending.account_id; Type: COMMENT; Schema: vibetype_private; Owner: ci
--

COMMENT ON COLUMN vibetype_private.friendship_pending.account_id IS 'The requesting account.';


--
-- Name: COLUMN friendship_pending.contact_id; Type: COMMENT; Schema: vibetype_private; Owner: ci
--

COMMENT ON COLUMN vibetype_private.friendship_pending.contact_id IS 'The contact that is requested.';


--
-- Name: COLUMN friendship_pending.created_at; Type: COMMENT; Schema: vibetype_private; Owner: ci
--

COMMENT ON COLUMN vibetype_private.friendship_pending.created_at IS 'The timestamp of the request.';


--
-- Name: jwt; Type: TABLE; Schema: vibetype_private; Owner: ci
--

CREATE TABLE vibetype_private.jwt (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    expiry timestamp with time zone GENERATED ALWAYS AS (to_timestamp(((token).exp)::double precision)) STORED NOT NULL,
    subject uuid GENERATED ALWAYS AS ((token).sub) STORED,
    token vibetype.jwt NOT NULL,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    updated_at timestamp with time zone,
    updated_by uuid
);


ALTER TABLE vibetype_private.jwt OWNER TO ci;

--
-- Name: TABLE jwt; Type: COMMENT; Schema: vibetype_private; Owner: ci
--

COMMENT ON TABLE vibetype_private.jwt IS 'Stored JWT and related metadata used for authentication and sessions.';


--
-- Name: COLUMN jwt.id; Type: COMMENT; Schema: vibetype_private; Owner: ci
--

COMMENT ON COLUMN vibetype_private.jwt.id IS 'Unique token identifier (jti) used to reference this JWT.';


--
-- Name: COLUMN jwt.expiry; Type: COMMENT; Schema: vibetype_private; Owner: ci
--

COMMENT ON COLUMN vibetype_private.jwt.expiry IS 'When this token expires (UTC).';


--
-- Name: COLUMN jwt.subject; Type: COMMENT; Schema: vibetype_private; Owner: ci
--

COMMENT ON COLUMN vibetype_private.jwt.subject IS 'Account ID (UUID) this token belongs to.';


--
-- Name: COLUMN jwt.token; Type: COMMENT; Schema: vibetype_private; Owner: ci
--

COMMENT ON COLUMN vibetype_private.jwt.token IS 'The full JWT payload (claims such as attendances, jti, sub, username, exp, guests, role).';


--
-- Name: COLUMN jwt.created_at; Type: COMMENT; Schema: vibetype_private; Owner: ci
--

COMMENT ON COLUMN vibetype_private.jwt.created_at IS 'Timestamp when this token record was created.';


--
-- Name: COLUMN jwt.updated_at; Type: COMMENT; Schema: vibetype_private; Owner: ci
--

COMMENT ON COLUMN vibetype_private.jwt.updated_at IS 'Timestamp when this token record was last updated.';


--
-- Name: COLUMN jwt.updated_by; Type: COMMENT; Schema: vibetype_private; Owner: ci
--

COMMENT ON COLUMN vibetype_private.jwt.updated_by IS 'Account ID of the user who last updated this token.';


--
-- Name: notification; Type: TABLE; Schema: vibetype_private; Owner: ci
--

CREATE TABLE vibetype_private.notification (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    channel text NOT NULL,
    is_acknowledged boolean,
    payload text NOT NULL,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT notification_payload_check CHECK ((octet_length(payload) <= 8000))
);


ALTER TABLE vibetype_private.notification OWNER TO ci;

--
-- Name: TABLE notification; Type: COMMENT; Schema: vibetype_private; Owner: ci
--

COMMENT ON TABLE vibetype_private.notification IS 'A notification.';


--
-- Name: COLUMN notification.id; Type: COMMENT; Schema: vibetype_private; Owner: ci
--

COMMENT ON COLUMN vibetype_private.notification.id IS 'The notification''s internal id.';


--
-- Name: COLUMN notification.channel; Type: COMMENT; Schema: vibetype_private; Owner: ci
--

COMMENT ON COLUMN vibetype_private.notification.channel IS 'The notification''s channel.';


--
-- Name: COLUMN notification.is_acknowledged; Type: COMMENT; Schema: vibetype_private; Owner: ci
--

COMMENT ON COLUMN vibetype_private.notification.is_acknowledged IS 'Whether the notification was acknowledged.';


--
-- Name: COLUMN notification.payload; Type: COMMENT; Schema: vibetype_private; Owner: ci
--

COMMENT ON COLUMN vibetype_private.notification.payload IS 'The notification''s payload.';


--
-- Name: COLUMN notification.created_at; Type: COMMENT; Schema: vibetype_private; Owner: ci
--

COMMENT ON COLUMN vibetype_private.notification.created_at IS 'The timestamp of the notification''s creation.';


--
-- Name: rate_limit; Type: TABLE; Schema: vibetype_private; Owner: ci
--

CREATE TABLE vibetype_private.rate_limit (
    action text NOT NULL,
    key text NOT NULL,
    count integer DEFAULT 1 NOT NULL,
    last_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL
);


ALTER TABLE vibetype_private.rate_limit OWNER TO ci;

--
-- Name: TABLE rate_limit; Type: COMMENT; Schema: vibetype_private; Owner: ci
--

COMMENT ON TABLE vibetype_private.rate_limit IS 'Attempts per action and key, e.g. failed sign-ins per account or password reset requests per email address, that rate limit further attempts.';


--
-- Name: COLUMN rate_limit.action; Type: COMMENT; Schema: vibetype_private; Owner: ci
--

COMMENT ON COLUMN vibetype_private.rate_limit.action IS 'The rate limited action, e.g. `jwt_create`.';


--
-- Name: COLUMN rate_limit.key; Type: COMMENT; Schema: vibetype_private; Owner: ci
--

COMMENT ON COLUMN vibetype_private.rate_limit.key IS 'The subject of the limit, e.g. an account''s id, or for an identifier the hex-encoded SHA-256 hash of its lowercased form.';


--
-- Name: COLUMN rate_limit.count; Type: COMMENT; Schema: vibetype_private; Owner: ci
--

COMMENT ON COLUMN vibetype_private.rate_limit.count IS 'The number of counted attempts since the counter was last cleared.';


--
-- Name: COLUMN rate_limit.last_at; Type: COMMENT; Schema: vibetype_private; Owner: ci
--

COMMENT ON COLUMN vibetype_private.rate_limit.last_at IS 'The timestamp of the latest counted attempt.';


--
-- Name: audit_log id; Type: DEFAULT; Schema: vibetype_private; Owner: ci
--

ALTER TABLE ONLY vibetype_private.audit_log ALTER COLUMN id SET DEFAULT nextval('vibetype_private.audit_log_id_seq'::regclass);


--
-- Name: account_block account_block_created_by_blocked_account_id_key; Type: CONSTRAINT; Schema: vibetype; Owner: ci
--

ALTER TABLE ONLY vibetype.account_block
    ADD CONSTRAINT account_block_created_by_blocked_account_id_key UNIQUE (created_by, blocked_account_id);


--
-- Name: account_block account_block_pkey; Type: CONSTRAINT; Schema: vibetype; Owner: ci
--

ALTER TABLE ONLY vibetype.account_block
    ADD CONSTRAINT account_block_pkey PRIMARY KEY (id);


--
-- Name: account account_pkey; Type: CONSTRAINT; Schema: vibetype; Owner: ci
--

ALTER TABLE ONLY vibetype.account
    ADD CONSTRAINT account_pkey PRIMARY KEY (id);


--
-- Name: account_social_network account_social_network_pkey; Type: CONSTRAINT; Schema: vibetype; Owner: ci
--

ALTER TABLE ONLY vibetype.account_social_network
    ADD CONSTRAINT account_social_network_pkey PRIMARY KEY (account_id, social_network);


--
-- Name: CONSTRAINT account_social_network_pkey ON account_social_network; Type: COMMENT; Schema: vibetype; Owner: ci
--

COMMENT ON CONSTRAINT account_social_network_pkey ON vibetype.account_social_network IS 'Ensures uniqueness by combining the account ID and social network, allowing each account to have a single entry per social network.';


--
-- Name: account account_username_key; Type: CONSTRAINT; Schema: vibetype; Owner: ci
--

ALTER TABLE ONLY vibetype.account
    ADD CONSTRAINT account_username_key UNIQUE (username);


--
-- Name: achievement achievement_account_id_achievement_key; Type: CONSTRAINT; Schema: vibetype; Owner: ci
--

ALTER TABLE ONLY vibetype.achievement
    ADD CONSTRAINT achievement_account_id_achievement_key UNIQUE (account_id, achievement);


--
-- Name: achievement achievement_pkey; Type: CONSTRAINT; Schema: vibetype; Owner: ci
--

ALTER TABLE ONLY vibetype.achievement
    ADD CONSTRAINT achievement_pkey PRIMARY KEY (id);


--
-- Name: address address_pkey; Type: CONSTRAINT; Schema: vibetype; Owner: ci
--

ALTER TABLE ONLY vibetype.address
    ADD CONSTRAINT address_pkey PRIMARY KEY (id);


--
-- Name: app app_name_key; Type: CONSTRAINT; Schema: vibetype; Owner: ci
--

ALTER TABLE ONLY vibetype.app
    ADD CONSTRAINT app_name_key UNIQUE (name);


--
-- Name: app app_pkey; Type: CONSTRAINT; Schema: vibetype; Owner: ci
--

ALTER TABLE ONLY vibetype.app
    ADD CONSTRAINT app_pkey PRIMARY KEY (id);


--
-- Name: attendance attendance_guest_id_key; Type: CONSTRAINT; Schema: vibetype; Owner: ci
--

ALTER TABLE ONLY vibetype.attendance
    ADD CONSTRAINT attendance_guest_id_key UNIQUE (guest_id);


--
-- Name: attendance attendance_pkey; Type: CONSTRAINT; Schema: vibetype; Owner: ci
--

ALTER TABLE ONLY vibetype.attendance
    ADD CONSTRAINT attendance_pkey PRIMARY KEY (id);


--
-- Name: contact contact_created_by_account_id_key; Type: CONSTRAINT; Schema: vibetype; Owner: ci
--

ALTER TABLE ONLY vibetype.contact
    ADD CONSTRAINT contact_created_by_account_id_key UNIQUE (created_by, account_id);


--
-- Name: CONSTRAINT contact_created_by_account_id_key ON contact; Type: COMMENT; Schema: vibetype; Owner: ci
--

COMMENT ON CONSTRAINT contact_created_by_account_id_key ON vibetype.contact IS 'Ensures the uniqueness of the combination of `created_by` and `account_id` for a contact.';


--
-- Name: contact_group_member contact_group_member_pkey; Type: CONSTRAINT; Schema: vibetype; Owner: ci
--

ALTER TABLE ONLY vibetype.contact_group_member
    ADD CONSTRAINT contact_group_member_pkey PRIMARY KEY (contact_group_id, contact_id);


--
-- Name: contact_group contact_group_pkey; Type: CONSTRAINT; Schema: vibetype; Owner: ci
--

ALTER TABLE ONLY vibetype.contact_group
    ADD CONSTRAINT contact_group_pkey PRIMARY KEY (id);


--
-- Name: contact contact_pkey; Type: CONSTRAINT; Schema: vibetype; Owner: ci
--

ALTER TABLE ONLY vibetype.contact
    ADD CONSTRAINT contact_pkey PRIMARY KEY (id);


--
-- Name: device device_created_by_fcm_token_key; Type: CONSTRAINT; Schema: vibetype; Owner: ci
--

ALTER TABLE ONLY vibetype.device
    ADD CONSTRAINT device_created_by_fcm_token_key UNIQUE (created_by, fcm_token);


--
-- Name: device device_pkey; Type: CONSTRAINT; Schema: vibetype; Owner: ci
--

ALTER TABLE ONLY vibetype.device
    ADD CONSTRAINT device_pkey PRIMARY KEY (id);


--
-- Name: event_app event_app_event_id_app_id_key; Type: CONSTRAINT; Schema: vibetype; Owner: ci
--

ALTER TABLE ONLY vibetype.event_app
    ADD CONSTRAINT event_app_event_id_app_id_key UNIQUE (event_id, app_id);


--
-- Name: event_app event_app_pkey; Type: CONSTRAINT; Schema: vibetype; Owner: ci
--

ALTER TABLE ONLY vibetype.event_app
    ADD CONSTRAINT event_app_pkey PRIMARY KEY (id);


--
-- Name: event_category_mapping event_category_mapping_pkey; Type: CONSTRAINT; Schema: vibetype; Owner: ci
--

ALTER TABLE ONLY vibetype.event_category_mapping
    ADD CONSTRAINT event_category_mapping_pkey PRIMARY KEY (event_id, category_id);


--
-- Name: event_category event_category_pkey; Type: CONSTRAINT; Schema: vibetype; Owner: ci
--

ALTER TABLE ONLY vibetype.event_category
    ADD CONSTRAINT event_category_pkey PRIMARY KEY (id);


--
-- Name: event event_created_by_slug_key; Type: CONSTRAINT; Schema: vibetype; Owner: ci
--

ALTER TABLE ONLY vibetype.event
    ADD CONSTRAINT event_created_by_slug_key UNIQUE (created_by, slug);


--
-- Name: event_favorite event_favorite_created_by_event_id_key; Type: CONSTRAINT; Schema: vibetype; Owner: ci
--

ALTER TABLE ONLY vibetype.event_favorite
    ADD CONSTRAINT event_favorite_created_by_event_id_key UNIQUE (created_by, event_id);


--
-- Name: CONSTRAINT event_favorite_created_by_event_id_key ON event_favorite; Type: COMMENT; Schema: vibetype; Owner: ci
--

COMMENT ON CONSTRAINT event_favorite_created_by_event_id_key ON vibetype.event_favorite IS 'Ensures that each user can mark an event as a favorite only once.';


--
-- Name: event_favorite event_favorite_pkey; Type: CONSTRAINT; Schema: vibetype; Owner: ci
--

ALTER TABLE ONLY vibetype.event_favorite
    ADD CONSTRAINT event_favorite_pkey PRIMARY KEY (id);


--
-- Name: event_format_mapping event_format_mapping_pkey; Type: CONSTRAINT; Schema: vibetype; Owner: ci
--

ALTER TABLE ONLY vibetype.event_format_mapping
    ADD CONSTRAINT event_format_mapping_pkey PRIMARY KEY (event_id, format_id);


--
-- Name: event_format event_format_name_unique; Type: CONSTRAINT; Schema: vibetype; Owner: ci
--

ALTER TABLE ONLY vibetype.event_format
    ADD CONSTRAINT event_format_name_unique UNIQUE (name);


--
-- Name: event_format event_format_pkey; Type: CONSTRAINT; Schema: vibetype; Owner: ci
--

ALTER TABLE ONLY vibetype.event_format
    ADD CONSTRAINT event_format_pkey PRIMARY KEY (id);


--
-- Name: event_invitation_link event_invitation_link_event_id_key; Type: CONSTRAINT; Schema: vibetype; Owner: ci
--

ALTER TABLE ONLY vibetype.event_invitation_link
    ADD CONSTRAINT event_invitation_link_event_id_key UNIQUE (event_id);


--
-- Name: CONSTRAINT event_invitation_link_event_id_key ON event_invitation_link; Type: COMMENT; Schema: vibetype; Owner: ci
--

COMMENT ON CONSTRAINT event_invitation_link_event_id_key ON vibetype.event_invitation_link IS 'Ensures that an event has at most one invitation link, which also indexes the reference to the event.';


--
-- Name: event_invitation_link event_invitation_link_pkey; Type: CONSTRAINT; Schema: vibetype; Owner: ci
--

ALTER TABLE ONLY vibetype.event_invitation_link
    ADD CONSTRAINT event_invitation_link_pkey PRIMARY KEY (id);


--
-- Name: event event_pkey; Type: CONSTRAINT; Schema: vibetype; Owner: ci
--

ALTER TABLE ONLY vibetype.event
    ADD CONSTRAINT event_pkey PRIMARY KEY (id);


--
-- Name: event_recommendation event_recommendation_pkey; Type: CONSTRAINT; Schema: vibetype; Owner: ci
--

ALTER TABLE ONLY vibetype.event_recommendation
    ADD CONSTRAINT event_recommendation_pkey PRIMARY KEY (account_id, event_id);


--
-- Name: event_upload event_upload_event_id_upload_id_key; Type: CONSTRAINT; Schema: vibetype; Owner: ci
--

ALTER TABLE ONLY vibetype.event_upload
    ADD CONSTRAINT event_upload_event_id_upload_id_key UNIQUE (event_id, upload_id);


--
-- Name: CONSTRAINT event_upload_event_id_upload_id_key ON event_upload; Type: COMMENT; Schema: vibetype; Owner: ci
--

COMMENT ON CONSTRAINT event_upload_event_id_upload_id_key ON vibetype.event_upload IS 'Ensures that each upload is associated with a unique event, preventing duplicate uploads for the same event.';


--
-- Name: event_upload event_upload_pkey; Type: CONSTRAINT; Schema: vibetype; Owner: ci
--

ALTER TABLE ONLY vibetype.event_upload
    ADD CONSTRAINT event_upload_pkey PRIMARY KEY (id);


--
-- Name: friendship friendship_a_account_id_b_account_id_key; Type: CONSTRAINT; Schema: vibetype; Owner: ci
--

ALTER TABLE ONLY vibetype.friendship
    ADD CONSTRAINT friendship_a_account_id_b_account_id_key UNIQUE (a_account_id, b_account_id);


--
-- Name: friendship friendship_pkey; Type: CONSTRAINT; Schema: vibetype; Owner: ci
--

ALTER TABLE ONLY vibetype.friendship
    ADD CONSTRAINT friendship_pkey PRIMARY KEY (id);


--
-- Name: guest guest_event_id_contact_id_key; Type: CONSTRAINT; Schema: vibetype; Owner: ci
--

ALTER TABLE ONLY vibetype.guest
    ADD CONSTRAINT guest_event_id_contact_id_key UNIQUE (event_id, contact_id);


--
-- Name: guest guest_pkey; Type: CONSTRAINT; Schema: vibetype; Owner: ci
--

ALTER TABLE ONLY vibetype.guest
    ADD CONSTRAINT guest_pkey PRIMARY KEY (id);


--
-- Name: legal_term_acceptance legal_term_acceptance_pkey; Type: CONSTRAINT; Schema: vibetype; Owner: ci
--

ALTER TABLE ONLY vibetype.legal_term_acceptance
    ADD CONSTRAINT legal_term_acceptance_pkey PRIMARY KEY (id);


--
-- Name: legal_term legal_term_language_version_key; Type: CONSTRAINT; Schema: vibetype; Owner: ci
--

ALTER TABLE ONLY vibetype.legal_term
    ADD CONSTRAINT legal_term_language_version_key UNIQUE (language, version);


--
-- Name: legal_term legal_term_pkey; Type: CONSTRAINT; Schema: vibetype; Owner: ci
--

ALTER TABLE ONLY vibetype.legal_term
    ADD CONSTRAINT legal_term_pkey PRIMARY KEY (id);


--
-- Name: preference_event_category preference_event_category_account_id_category_id_key; Type: CONSTRAINT; Schema: vibetype; Owner: ci
--

ALTER TABLE ONLY vibetype.preference_event_category
    ADD CONSTRAINT preference_event_category_account_id_category_id_key UNIQUE (account_id, category_id);


--
-- Name: preference_event_category preference_event_category_pkey; Type: CONSTRAINT; Schema: vibetype; Owner: ci
--

ALTER TABLE ONLY vibetype.preference_event_category
    ADD CONSTRAINT preference_event_category_pkey PRIMARY KEY (id);


--
-- Name: preference_event_format preference_event_format_account_id_format_id_key; Type: CONSTRAINT; Schema: vibetype; Owner: ci
--

ALTER TABLE ONLY vibetype.preference_event_format
    ADD CONSTRAINT preference_event_format_account_id_format_id_key UNIQUE (account_id, format_id);


--
-- Name: preference_event_format preference_event_format_pkey; Type: CONSTRAINT; Schema: vibetype; Owner: ci
--

ALTER TABLE ONLY vibetype.preference_event_format
    ADD CONSTRAINT preference_event_format_pkey PRIMARY KEY (id);


--
-- Name: preference_event_location preference_event_location_created_by_location_radius_key; Type: CONSTRAINT; Schema: vibetype; Owner: ci
--

ALTER TABLE ONLY vibetype.preference_event_location
    ADD CONSTRAINT preference_event_location_created_by_location_radius_key UNIQUE (created_by, location, radius);


--
-- Name: preference_event_location preference_event_location_pkey; Type: CONSTRAINT; Schema: vibetype; Owner: ci
--

ALTER TABLE ONLY vibetype.preference_event_location
    ADD CONSTRAINT preference_event_location_pkey PRIMARY KEY (id);


--
-- Name: preference_event_size preference_event_size_account_id_event_size_key; Type: CONSTRAINT; Schema: vibetype; Owner: ci
--

ALTER TABLE ONLY vibetype.preference_event_size
    ADD CONSTRAINT preference_event_size_account_id_event_size_key UNIQUE (account_id, event_size);


--
-- Name: preference_event_size preference_event_size_pkey; Type: CONSTRAINT; Schema: vibetype; Owner: ci
--

ALTER TABLE ONLY vibetype.preference_event_size
    ADD CONSTRAINT preference_event_size_pkey PRIMARY KEY (id);


--
-- Name: profile_picture profile_picture_pkey; Type: CONSTRAINT; Schema: vibetype; Owner: ci
--

ALTER TABLE ONLY vibetype.profile_picture
    ADD CONSTRAINT profile_picture_pkey PRIMARY KEY (id);


--
-- Name: profile_picture profile_picture_unique; Type: CONSTRAINT; Schema: vibetype; Owner: ci
--

ALTER TABLE ONLY vibetype.profile_picture
    ADD CONSTRAINT profile_picture_unique UNIQUE (account_id);


--
-- Name: report report_created_by_target_account_id_target_event_id_target__key; Type: CONSTRAINT; Schema: vibetype; Owner: ci
--

ALTER TABLE ONLY vibetype.report
    ADD CONSTRAINT report_created_by_target_account_id_target_event_id_target__key UNIQUE NULLS NOT DISTINCT (created_by, target_account_id, target_event_id, target_upload_id);


--
-- Name: CONSTRAINT report_created_by_target_account_id_target_event_id_target__key ON report; Type: COMMENT; Schema: vibetype; Owner: ci
--

COMMENT ON CONSTRAINT report_created_by_target_account_id_target_event_id_target__key ON vibetype.report IS 'Ensures that the same user cannot submit multiple reports on the same element (account, event, or upload).';


--
-- Name: report report_pkey; Type: CONSTRAINT; Schema: vibetype; Owner: ci
--

ALTER TABLE ONLY vibetype.report
    ADD CONSTRAINT report_pkey PRIMARY KEY (id);


--
-- Name: event_category unique_event_category_name; Type: CONSTRAINT; Schema: vibetype; Owner: ci
--

ALTER TABLE ONLY vibetype.event_category
    ADD CONSTRAINT unique_event_category_name UNIQUE (name);


--
-- Name: upload upload_pkey; Type: CONSTRAINT; Schema: vibetype; Owner: ci
--

ALTER TABLE ONLY vibetype.upload
    ADD CONSTRAINT upload_pkey PRIMARY KEY (id);


--
-- Name: upload upload_storage_key_key; Type: CONSTRAINT; Schema: vibetype; Owner: ci
--

ALTER TABLE ONLY vibetype.upload
    ADD CONSTRAINT upload_storage_key_key UNIQUE (storage_key);


--
-- Name: account account_email_address_key; Type: CONSTRAINT; Schema: vibetype_private; Owner: ci
--

ALTER TABLE ONLY vibetype_private.account
    ADD CONSTRAINT account_email_address_key UNIQUE (email_address);


--
-- Name: account account_pkey; Type: CONSTRAINT; Schema: vibetype_private; Owner: ci
--

ALTER TABLE ONLY vibetype_private.account
    ADD CONSTRAINT account_pkey PRIMARY KEY (id);


--
-- Name: achievement_code achievement_code_alias_key; Type: CONSTRAINT; Schema: vibetype_private; Owner: ci
--

ALTER TABLE ONLY vibetype_private.achievement_code
    ADD CONSTRAINT achievement_code_alias_key UNIQUE (alias);


--
-- Name: achievement_code achievement_code_pkey; Type: CONSTRAINT; Schema: vibetype_private; Owner: ci
--

ALTER TABLE ONLY vibetype_private.achievement_code
    ADD CONSTRAINT achievement_code_pkey PRIMARY KEY (id);


--
-- Name: audit_log audit_log_pkey; Type: CONSTRAINT; Schema: vibetype_private; Owner: ci
--

ALTER TABLE ONLY vibetype_private.audit_log
    ADD CONSTRAINT audit_log_pkey PRIMARY KEY (id);


--
-- Name: email email_pkey; Type: CONSTRAINT; Schema: vibetype_private; Owner: ci
--

ALTER TABLE ONLY vibetype_private.email
    ADD CONSTRAINT email_pkey PRIMARY KEY (id);


--
-- Name: event_search_vector event_search_vector_pkey; Type: CONSTRAINT; Schema: vibetype_private; Owner: ci
--

ALTER TABLE ONLY vibetype_private.event_search_vector
    ADD CONSTRAINT event_search_vector_pkey PRIMARY KEY (event_id, ts_config);


--
-- Name: friendship_pending friendship_pending_pkey; Type: CONSTRAINT; Schema: vibetype_private; Owner: ci
--

ALTER TABLE ONLY vibetype_private.friendship_pending
    ADD CONSTRAINT friendship_pending_pkey PRIMARY KEY (account_id, contact_id);


--
-- Name: jwt jwt_pkey; Type: CONSTRAINT; Schema: vibetype_private; Owner: ci
--

ALTER TABLE ONLY vibetype_private.jwt
    ADD CONSTRAINT jwt_pkey PRIMARY KEY (id);


--
-- Name: jwt jwt_token_key; Type: CONSTRAINT; Schema: vibetype_private; Owner: ci
--

ALTER TABLE ONLY vibetype_private.jwt
    ADD CONSTRAINT jwt_token_key UNIQUE (token);


--
-- Name: notification notification_pkey; Type: CONSTRAINT; Schema: vibetype_private; Owner: ci
--

ALTER TABLE ONLY vibetype_private.notification
    ADD CONSTRAINT notification_pkey PRIMARY KEY (id);


--
-- Name: rate_limit rate_limit_pkey; Type: CONSTRAINT; Schema: vibetype_private; Owner: ci
--

ALTER TABLE ONLY vibetype_private.rate_limit
    ADD CONSTRAINT rate_limit_pkey PRIMARY KEY (action, key);


--
-- Name: idx_account_block_blocked_account_id; Type: INDEX; Schema: vibetype; Owner: ci
--

CREATE INDEX idx_account_block_blocked_account_id ON vibetype.account_block USING btree (blocked_account_id);


--
-- Name: idx_account_username_like; Type: INDEX; Schema: vibetype; Owner: ci
--

CREATE INDEX idx_account_username_like ON vibetype.account USING gin (username public.gin_trgm_ops);


--
-- Name: INDEX idx_account_username_like; Type: COMMENT; Schema: vibetype; Owner: ci
--

COMMENT ON INDEX vibetype.idx_account_username_like IS 'Index useful for trigram matching as in LIKE/ILIKE conditions on username.';


--
-- Name: idx_account_username_lower; Type: INDEX; Schema: vibetype; Owner: ci
--

CREATE UNIQUE INDEX idx_account_username_lower ON vibetype.account USING btree (lower(username));


--
-- Name: INDEX idx_account_username_lower; Type: COMMENT; Schema: vibetype; Owner: ci
--

COMMENT ON INDEX vibetype.idx_account_username_lower IS 'Unique index rejecting usernames that differ only in capitalization and serving the case-insensitive username lookup.';


--
-- Name: idx_address_created_by; Type: INDEX; Schema: vibetype; Owner: ci
--

CREATE INDEX idx_address_created_by ON vibetype.address USING btree (created_by);


--
-- Name: INDEX idx_address_created_by; Type: COMMENT; Schema: vibetype; Owner: ci
--

COMMENT ON INDEX vibetype.idx_address_created_by IS 'B-Tree index to optimize lookups by creator.';


--
-- Name: idx_address_location; Type: INDEX; Schema: vibetype; Owner: ci
--

CREATE INDEX idx_address_location ON vibetype.address USING gist (location);


--
-- Name: INDEX idx_address_location; Type: COMMENT; Schema: vibetype; Owner: ci
--

COMMENT ON INDEX vibetype.idx_address_location IS 'GIST index on the location for efficient spatial queries.';


--
-- Name: idx_address_updated_by; Type: INDEX; Schema: vibetype; Owner: ci
--

CREATE INDEX idx_address_updated_by ON vibetype.address USING btree (updated_by);


--
-- Name: INDEX idx_address_updated_by; Type: COMMENT; Schema: vibetype; Owner: ci
--

COMMENT ON INDEX vibetype.idx_address_updated_by IS 'B-Tree index to optimize lookups by updater.';


--
-- Name: idx_app_created_by; Type: INDEX; Schema: vibetype; Owner: ci
--

CREATE INDEX idx_app_created_by ON vibetype.app USING btree (created_by);


--
-- Name: INDEX idx_app_created_by; Type: COMMENT; Schema: vibetype; Owner: ci
--

COMMENT ON INDEX vibetype.idx_app_created_by IS 'B-Tree index to optimize lookups by creator.';


--
-- Name: idx_attendance_contact_id; Type: INDEX; Schema: vibetype; Owner: ci
--

CREATE INDEX idx_attendance_contact_id ON vibetype.attendance USING btree (contact_id);


--
-- Name: INDEX idx_attendance_contact_id; Type: COMMENT; Schema: vibetype; Owner: ci
--

COMMENT ON INDEX vibetype.idx_attendance_contact_id IS 'Speeds up searching by contact.';


--
-- Name: idx_attendance_updated_by; Type: INDEX; Schema: vibetype; Owner: ci
--

CREATE INDEX idx_attendance_updated_by ON vibetype.attendance USING btree (updated_by);


--
-- Name: INDEX idx_attendance_updated_by; Type: COMMENT; Schema: vibetype; Owner: ci
--

COMMENT ON INDEX vibetype.idx_attendance_updated_by IS 'Speeds up searching by who changed an entry.';


--
-- Name: idx_contact_account_id; Type: INDEX; Schema: vibetype; Owner: ci
--

CREATE INDEX idx_contact_account_id ON vibetype.contact USING btree (account_id);


--
-- Name: idx_contact_address_id; Type: INDEX; Schema: vibetype; Owner: ci
--

CREATE INDEX idx_contact_address_id ON vibetype.contact USING btree (address_id);


--
-- Name: idx_contact_group_created_by_name; Type: INDEX; Schema: vibetype; Owner: ci
--

CREATE UNIQUE INDEX idx_contact_group_created_by_name ON vibetype.contact_group USING btree (created_by, lower(name));


--
-- Name: INDEX idx_contact_group_created_by_name; Type: COMMENT; Schema: vibetype; Owner: ci
--

COMMENT ON INDEX vibetype.idx_contact_group_created_by_name IS 'Ensures that an account has each group name only once, ignoring case, which also indexes the reference to the account.';


--
-- Name: idx_contact_group_member_contact_id; Type: INDEX; Schema: vibetype; Owner: ci
--

CREATE INDEX idx_contact_group_member_contact_id ON vibetype.contact_group_member USING btree (contact_id);


--
-- Name: idx_contact_name_first; Type: INDEX; Schema: vibetype; Owner: ci
--

CREATE INDEX idx_contact_name_first ON vibetype.contact USING btree (first_name);


--
-- Name: idx_contact_name_last; Type: INDEX; Schema: vibetype; Owner: ci
--

CREATE INDEX idx_contact_name_last ON vibetype.contact USING btree (last_name);


--
-- Name: idx_device_updated_by; Type: INDEX; Schema: vibetype; Owner: ci
--

CREATE INDEX idx_device_updated_by ON vibetype.device USING btree (updated_by);


--
-- Name: INDEX idx_device_updated_by; Type: COMMENT; Schema: vibetype; Owner: ci
--

COMMENT ON INDEX vibetype.idx_device_updated_by IS 'B-Tree index to optimize lookups by updater.';


--
-- Name: idx_event_address_id; Type: INDEX; Schema: vibetype; Owner: ci
--

CREATE INDEX idx_event_address_id ON vibetype.event USING btree (address_id);


--
-- Name: idx_event_app_app_id; Type: INDEX; Schema: vibetype; Owner: ci
--

CREATE INDEX idx_event_app_app_id ON vibetype.event_app USING btree (app_id);


--
-- Name: idx_event_app_created_by; Type: INDEX; Schema: vibetype; Owner: ci
--

CREATE INDEX idx_event_app_created_by ON vibetype.event_app USING btree (created_by);


--
-- Name: INDEX idx_event_app_created_by; Type: COMMENT; Schema: vibetype; Owner: ci
--

COMMENT ON INDEX vibetype.idx_event_app_created_by IS 'B-Tree index to optimize lookups by creator.';


--
-- Name: idx_event_category_mapping_category_id; Type: INDEX; Schema: vibetype; Owner: ci
--

CREATE INDEX idx_event_category_mapping_category_id ON vibetype.event_category_mapping USING btree (category_id);


--
-- Name: idx_event_created_by_start; Type: INDEX; Schema: vibetype; Owner: ci
--

CREATE INDEX idx_event_created_by_start ON vibetype.event USING btree (created_by, start);


--
-- Name: INDEX idx_event_created_by_start; Type: COMMENT; Schema: vibetype; Owner: ci
--

COMMENT ON INDEX vibetype.idx_event_created_by_start IS 'B-Tree index serving the events of a creator ordered by start.';


--
-- Name: idx_event_end; Type: INDEX; Schema: vibetype; Owner: ci
--

CREATE INDEX idx_event_end ON vibetype.event USING btree ("end") WHERE ("end" IS NOT NULL);


--
-- Name: idx_event_favorite_event_id; Type: INDEX; Schema: vibetype; Owner: ci
--

CREATE INDEX idx_event_favorite_event_id ON vibetype.event_favorite USING btree (event_id);


--
-- Name: idx_event_format_mapping_format_id; Type: INDEX; Schema: vibetype; Owner: ci
--

CREATE INDEX idx_event_format_mapping_format_id ON vibetype.event_format_mapping USING btree (format_id);


--
-- Name: idx_event_name_trgm; Type: INDEX; Schema: vibetype; Owner: ci
--

CREATE INDEX idx_event_name_trgm ON vibetype.event USING gin (name public.gin_trgm_ops);


--
-- Name: INDEX idx_event_name_trgm; Type: COMMENT; Schema: vibetype; Owner: ci
--

COMMENT ON INDEX vibetype.idx_event_name_trgm IS 'GIN trigram index on the name, used for prefix and typo-tolerant search fallback.';


--
-- Name: idx_event_recommendation_event_id; Type: INDEX; Schema: vibetype; Owner: ci
--

CREATE INDEX idx_event_recommendation_event_id ON vibetype.event_recommendation USING btree (event_id);


--
-- Name: idx_event_start; Type: INDEX; Schema: vibetype; Owner: ci
--

CREATE INDEX idx_event_start ON vibetype.event USING btree (start);


--
-- Name: idx_event_start_effective_end; Type: INDEX; Schema: vibetype; Owner: ci
--

CREATE INDEX idx_event_start_effective_end ON vibetype.event USING btree (start, effective_end);


--
-- Name: INDEX idx_event_start_effective_end; Type: COMMENT; Schema: vibetype; Owner: ci
--

COMMENT ON INDEX vibetype.idx_event_start_effective_end IS 'B-Tree index serving the upcoming events list, which reads events in start order and skips ended ones inside the index.';


--
-- Name: idx_event_upload_is_header_image_unique; Type: INDEX; Schema: vibetype; Owner: ci
--

CREATE UNIQUE INDEX idx_event_upload_is_header_image_unique ON vibetype.event_upload USING btree (event_id) WHERE (is_header_image = true);


--
-- Name: INDEX idx_event_upload_is_header_image_unique; Type: COMMENT; Schema: vibetype; Owner: ci
--

COMMENT ON INDEX vibetype.idx_event_upload_is_header_image_unique IS 'Ensures that at most one header image exists per event.';


--
-- Name: idx_event_upload_upload_id; Type: INDEX; Schema: vibetype; Owner: ci
--

CREATE INDEX idx_event_upload_upload_id ON vibetype.event_upload USING btree (upload_id);


--
-- Name: idx_friendship_b_account_id; Type: INDEX; Schema: vibetype; Owner: ci
--

CREATE INDEX idx_friendship_b_account_id ON vibetype.friendship USING btree (b_account_id);


--
-- Name: idx_friendship_created_by; Type: INDEX; Schema: vibetype; Owner: ci
--

CREATE INDEX idx_friendship_created_by ON vibetype.friendship USING btree (created_by);


--
-- Name: INDEX idx_friendship_created_by; Type: COMMENT; Schema: vibetype; Owner: ci
--

COMMENT ON INDEX vibetype.idx_friendship_created_by IS 'B-Tree index to optimize lookups by creator.';


--
-- Name: idx_friendship_updated_by; Type: INDEX; Schema: vibetype; Owner: ci
--

CREATE INDEX idx_friendship_updated_by ON vibetype.friendship USING btree (updated_by);


--
-- Name: INDEX idx_friendship_updated_by; Type: COMMENT; Schema: vibetype; Owner: ci
--

COMMENT ON INDEX vibetype.idx_friendship_updated_by IS 'B-Tree index to optimize lookups by updater.';


--
-- Name: idx_guest_contact_id; Type: INDEX; Schema: vibetype; Owner: ci
--

CREATE INDEX idx_guest_contact_id ON vibetype.guest USING btree (contact_id);


--
-- Name: idx_guest_updated_by; Type: INDEX; Schema: vibetype; Owner: ci
--

CREATE INDEX idx_guest_updated_by ON vibetype.guest USING btree (updated_by);


--
-- Name: INDEX idx_guest_updated_by; Type: COMMENT; Schema: vibetype; Owner: ci
--

COMMENT ON INDEX vibetype.idx_guest_updated_by IS 'B-Tree index to optimize lookups by updater.';


--
-- Name: idx_legal_term_acceptance_account_id; Type: INDEX; Schema: vibetype; Owner: ci
--

CREATE INDEX idx_legal_term_acceptance_account_id ON vibetype.legal_term_acceptance USING btree (account_id);


--
-- Name: idx_legal_term_acceptance_legal_term_id; Type: INDEX; Schema: vibetype; Owner: ci
--

CREATE INDEX idx_legal_term_acceptance_legal_term_id ON vibetype.legal_term_acceptance USING btree (legal_term_id);


--
-- Name: idx_preference_event_category_category_id; Type: INDEX; Schema: vibetype; Owner: ci
--

CREATE INDEX idx_preference_event_category_category_id ON vibetype.preference_event_category USING btree (category_id);


--
-- Name: idx_preference_event_format_format_id; Type: INDEX; Schema: vibetype; Owner: ci
--

CREATE INDEX idx_preference_event_format_format_id ON vibetype.preference_event_format USING btree (format_id);


--
-- Name: idx_profile_picture_upload_id; Type: INDEX; Schema: vibetype; Owner: ci
--

CREATE INDEX idx_profile_picture_upload_id ON vibetype.profile_picture USING btree (upload_id);


--
-- Name: idx_report_target_account_id; Type: INDEX; Schema: vibetype; Owner: ci
--

CREATE INDEX idx_report_target_account_id ON vibetype.report USING btree (target_account_id);


--
-- Name: idx_report_target_event_id; Type: INDEX; Schema: vibetype; Owner: ci
--

CREATE INDEX idx_report_target_event_id ON vibetype.report USING btree (target_event_id);


--
-- Name: idx_report_target_upload_id; Type: INDEX; Schema: vibetype; Owner: ci
--

CREATE INDEX idx_report_target_upload_id ON vibetype.report USING btree (target_upload_id);


--
-- Name: idx_upload_created_by; Type: INDEX; Schema: vibetype; Owner: ci
--

CREATE INDEX idx_upload_created_by ON vibetype.upload USING btree (created_by);


--
-- Name: idx_account_email_address_lower; Type: INDEX; Schema: vibetype_private; Owner: ci
--

CREATE UNIQUE INDEX idx_account_email_address_lower ON vibetype_private.account USING btree (lower(email_address));


--
-- Name: INDEX idx_account_email_address_lower; Type: COMMENT; Schema: vibetype_private; Owner: ci
--

COMMENT ON INDEX vibetype_private.idx_account_email_address_lower IS 'Ensures that email addresses are unique regardless of case and serves their case-insensitive lookup.';


--
-- Name: idx_account_email_address_verification; Type: INDEX; Schema: vibetype_private; Owner: ci
--

CREATE UNIQUE INDEX idx_account_email_address_verification ON vibetype_private.account USING btree (email_address_verification) WHERE (email_address_verification IS NOT NULL);


--
-- Name: INDEX idx_account_email_address_verification; Type: COMMENT; Schema: vibetype_private; Owner: ci
--

COMMENT ON INDEX vibetype_private.idx_account_email_address_verification IS 'Unique partial index serving the lookup by email address verification code.';


--
-- Name: idx_account_password_reset_verification; Type: INDEX; Schema: vibetype_private; Owner: ci
--

CREATE UNIQUE INDEX idx_account_password_reset_verification ON vibetype_private.account USING btree (password_reset_verification) WHERE (password_reset_verification IS NOT NULL);


--
-- Name: INDEX idx_account_password_reset_verification; Type: COMMENT; Schema: vibetype_private; Owner: ci
--

COMMENT ON INDEX vibetype_private.idx_account_password_reset_verification IS 'Unique partial index serving the lookup by password reset code.';


--
-- Name: idx_email_address_hash; Type: INDEX; Schema: vibetype_private; Owner: ci
--

CREATE UNIQUE INDEX idx_email_address_hash ON vibetype_private.email USING btree (address_hash);


--
-- Name: INDEX idx_email_address_hash; Type: COMMENT; Schema: vibetype_private; Owner: ci
--

COMMENT ON INDEX vibetype_private.idx_email_address_hash IS 'Ensures one row per address regardless of case, so a status report can upsert on the lowercased address.';


--
-- Name: idx_email_updated_by; Type: INDEX; Schema: vibetype_private; Owner: ci
--

CREATE INDEX idx_email_updated_by ON vibetype_private.email USING btree (updated_by);


--
-- Name: INDEX idx_email_updated_by; Type: COMMENT; Schema: vibetype_private; Owner: ci
--

COMMENT ON INDEX vibetype_private.idx_email_updated_by IS 'Index on the updated_by column to optimize queries filtering by the account that last updated the email address status.';


--
-- Name: idx_event_search_vector; Type: INDEX; Schema: vibetype_private; Owner: ci
--

CREATE INDEX idx_event_search_vector ON vibetype_private.event_search_vector USING gin (search_vector);


--
-- Name: INDEX idx_event_search_vector; Type: COMMENT; Schema: vibetype_private; Owner: ci
--

COMMENT ON INDEX vibetype_private.idx_event_search_vector IS 'GIN index on the search vector to improve full-text search performance.';


--
-- Name: idx_friendship_pending_contact_id; Type: INDEX; Schema: vibetype_private; Owner: ci
--

CREATE INDEX idx_friendship_pending_contact_id ON vibetype_private.friendship_pending USING btree (contact_id);


--
-- Name: INDEX idx_friendship_pending_contact_id; Type: COMMENT; Schema: vibetype_private; Owner: ci
--

COMMENT ON INDEX vibetype_private.idx_friendship_pending_contact_id IS 'B-Tree index to optimize lookups by contact.';


--
-- Name: idx_jwt_subject; Type: INDEX; Schema: vibetype_private; Owner: ci
--

CREATE INDEX idx_jwt_subject ON vibetype_private.jwt USING btree (subject);


--
-- Name: INDEX idx_jwt_subject; Type: COMMENT; Schema: vibetype_private; Owner: ci
--

COMMENT ON INDEX vibetype_private.idx_jwt_subject IS 'B-Tree index to optimize lookups by subject (account ID).';


--
-- Name: idx_jwt_updated_by; Type: INDEX; Schema: vibetype_private; Owner: ci
--

CREATE INDEX idx_jwt_updated_by ON vibetype_private.jwt USING btree (updated_by);


--
-- Name: INDEX idx_jwt_updated_by; Type: COMMENT; Schema: vibetype_private; Owner: ci
--

COMMENT ON INDEX vibetype_private.idx_jwt_updated_by IS 'B-Tree index to optimize lookups by updater (account ID of last updater).';


--
-- Name: idx_rate_limit_last_at; Type: INDEX; Schema: vibetype_private; Owner: ci
--

CREATE INDEX idx_rate_limit_last_at ON vibetype_private.rate_limit USING btree (last_at);


--
-- Name: INDEX idx_rate_limit_last_at; Type: COMMENT; Schema: vibetype_private; Owner: ci
--

COMMENT ON INDEX vibetype_private.idx_rate_limit_last_at IS 'Speeds up deleting expired rows.';


--
-- Name: legal_term delete; Type: TRIGGER; Schema: vibetype; Owner: ci
--

CREATE TRIGGER delete BEFORE DELETE ON vibetype.legal_term FOR EACH ROW EXECUTE FUNCTION vibetype.legal_term_change();


--
-- Name: guest feedback_deadline_insert; Type: TRIGGER; Schema: vibetype; Owner: ci
--

CREATE TRIGGER feedback_deadline_insert BEFORE INSERT ON vibetype.guest FOR EACH ROW WHEN ((new.feedback IS NOT NULL)) EXECUTE FUNCTION vibetype_private.trigger_guest_feedback_deadline();


--
-- Name: guest feedback_deadline_update; Type: TRIGGER; Schema: vibetype; Owner: ci
--

CREATE TRIGGER feedback_deadline_update BEFORE UPDATE OF feedback ON vibetype.guest FOR EACH ROW WHEN ((new.feedback IS DISTINCT FROM old.feedback)) EXECUTE FUNCTION vibetype_private.trigger_guest_feedback_deadline();


--
-- Name: contact friendship_pending_promote; Type: TRIGGER; Schema: vibetype; Owner: ci
--

CREATE TRIGGER friendship_pending_promote AFTER UPDATE OF account_id ON vibetype.contact FOR EACH ROW WHEN (((old.account_id IS NULL) AND (new.account_id IS NOT NULL))) EXECUTE FUNCTION vibetype_private.trigger_contact_friendship_pending_promote();


--
-- Name: guest guest_count_delete; Type: TRIGGER; Schema: vibetype; Owner: ci
--

CREATE TRIGGER guest_count_delete AFTER DELETE ON vibetype.guest REFERENCING OLD TABLE AS guest_deleted FOR EACH STATEMENT EXECUTE FUNCTION vibetype_private.trigger_guest_count_delete();


--
-- Name: guest guest_count_insert; Type: TRIGGER; Schema: vibetype; Owner: ci
--

CREATE TRIGGER guest_count_insert AFTER INSERT ON vibetype.guest REFERENCING NEW TABLE AS guest_inserted FOR EACH STATEMENT EXECUTE FUNCTION vibetype_private.trigger_guest_count_insert();


--
-- Name: guest guest_count_update; Type: TRIGGER; Schema: vibetype; Owner: ci
--

CREATE TRIGGER guest_count_update AFTER UPDATE ON vibetype.guest REFERENCING OLD TABLE AS guest_updated_old NEW TABLE AS guest_updated_new FOR EACH STATEMENT EXECUTE FUNCTION vibetype_private.trigger_guest_count_update();


--
-- Name: upload insert; Type: TRIGGER; Schema: vibetype; Owner: ci
--

CREATE TRIGGER insert BEFORE INSERT ON vibetype.upload FOR EACH ROW EXECUTE FUNCTION vibetype.trigger_upload_insert();


--
-- Name: friendship notification_accepted; Type: TRIGGER; Schema: vibetype; Owner: ci
--

CREATE TRIGGER notification_accepted AFTER UPDATE OF status ON vibetype.friendship FOR EACH ROW WHEN (((old.status IS DISTINCT FROM new.status) AND (new.status = 'accepted'::vibetype.friendship_status))) EXECUTE FUNCTION vibetype_private.trigger_friendship_notification();


--
-- Name: friendship notification_requested; Type: TRIGGER; Schema: vibetype; Owner: ci
--

CREATE TRIGGER notification_requested AFTER INSERT ON vibetype.friendship FOR EACH ROW EXECUTE FUNCTION vibetype_private.trigger_friendship_notification();


--
-- Name: event published_at; Type: TRIGGER; Schema: vibetype; Owner: ci
--

CREATE TRIGGER published_at BEFORE INSERT OR UPDATE OF published_at ON vibetype.event FOR EACH ROW EXECUTE FUNCTION vibetype.trigger_event_published_at();


--
-- Name: event search_vector; Type: TRIGGER; Schema: vibetype; Owner: ci
--

CREATE TRIGGER search_vector AFTER INSERT OR UPDATE OF name, description ON vibetype.event FOR EACH ROW EXECUTE FUNCTION vibetype.trigger_event_search_vector();


--
-- Name: contact time_zone; Type: TRIGGER; Schema: vibetype; Owner: ci
--

CREATE TRIGGER time_zone BEFORE INSERT OR UPDATE OF time_zone ON vibetype.contact FOR EACH ROW EXECUTE FUNCTION vibetype.trigger_contact_check_time_zone();


--
-- Name: event time_zone; Type: TRIGGER; Schema: vibetype; Owner: ci
--

CREATE TRIGGER time_zone BEFORE INSERT OR UPDATE OF time_zone ON vibetype.event FOR EACH ROW EXECUTE FUNCTION vibetype.trigger_event_check_time_zone();


--
-- Name: address update; Type: TRIGGER; Schema: vibetype; Owner: ci
--

CREATE TRIGGER update BEFORE UPDATE ON vibetype.address FOR EACH ROW EXECUTE FUNCTION vibetype.trigger_metadata_update();


--
-- Name: device update; Type: TRIGGER; Schema: vibetype; Owner: ci
--

CREATE TRIGGER update BEFORE UPDATE ON vibetype.device FOR EACH ROW EXECUTE FUNCTION vibetype.trigger_metadata_update();


--
-- Name: friendship update; Type: TRIGGER; Schema: vibetype; Owner: ci
--

CREATE TRIGGER update BEFORE UPDATE ON vibetype.friendship FOR EACH ROW EXECUTE FUNCTION vibetype.trigger_metadata_update();


--
-- Name: guest update; Type: TRIGGER; Schema: vibetype; Owner: ci
--

CREATE TRIGGER update BEFORE UPDATE ON vibetype.guest FOR EACH ROW EXECUTE FUNCTION vibetype.trigger_guest_update();


--
-- Name: legal_term update; Type: TRIGGER; Schema: vibetype; Owner: ci
--

CREATE TRIGGER update BEFORE UPDATE ON vibetype.legal_term FOR EACH ROW EXECUTE FUNCTION vibetype.legal_term_change();


--
-- Name: contact update_account_id; Type: TRIGGER; Schema: vibetype; Owner: ci
--

CREATE TRIGGER update_account_id BEFORE UPDATE OF account_id, created_by ON vibetype.contact FOR EACH ROW EXECUTE FUNCTION vibetype.trigger_contact_update_account_id();


--
-- Name: device update_fcm; Type: TRIGGER; Schema: vibetype; Owner: ci
--

CREATE TRIGGER update_fcm BEFORE UPDATE ON vibetype.device FOR EACH ROW EXECUTE FUNCTION vibetype.trigger_device_update_fcm_token();


--
-- Name: attendance vibetype_trigger_attendance_guard; Type: TRIGGER; Schema: vibetype; Owner: ci
--

CREATE TRIGGER vibetype_trigger_attendance_guard BEFORE UPDATE ON vibetype.attendance FOR EACH ROW EXECUTE FUNCTION vibetype.attendance_guard();


--
-- Name: attendance vibetype_trigger_attendance_metadata_update; Type: TRIGGER; Schema: vibetype; Owner: ci
--

CREATE TRIGGER vibetype_trigger_attendance_metadata_update BEFORE UPDATE ON vibetype.attendance FOR EACH ROW EXECUTE FUNCTION vibetype.trigger_metadata_update();


--
-- Name: account email_address_verification; Type: TRIGGER; Schema: vibetype_private; Owner: ci
--

CREATE TRIGGER email_address_verification BEFORE INSERT OR UPDATE OF email_address_verification ON vibetype_private.account FOR EACH ROW EXECUTE FUNCTION vibetype_private.trigger_account_email_address_verification_valid_until();


--
-- Name: account email_address_verified; Type: TRIGGER; Schema: vibetype_private; Owner: ci
--

CREATE TRIGGER email_address_verified AFTER UPDATE OF email_address_verification ON vibetype_private.account FOR EACH ROW WHEN ((old.email_address_verification IS DISTINCT FROM new.email_address_verification)) EXECUTE FUNCTION vibetype_private.trigger_account_email_address_verified();


--
-- Name: account password_reset_verification; Type: TRIGGER; Schema: vibetype_private; Owner: ci
--

CREATE TRIGGER password_reset_verification BEFORE INSERT OR UPDATE OF password_reset_verification ON vibetype_private.account FOR EACH ROW EXECUTE FUNCTION vibetype_private.trigger_account_password_reset_verification_valid_until();


--
-- Name: email update; Type: TRIGGER; Schema: vibetype_private; Owner: ci
--

CREATE TRIGGER update BEFORE UPDATE ON vibetype_private.email FOR EACH ROW EXECUTE FUNCTION vibetype.trigger_metadata_update();


--
-- Name: jwt update; Type: TRIGGER; Schema: vibetype_private; Owner: ci
--

CREATE TRIGGER update BEFORE UPDATE ON vibetype_private.jwt FOR EACH ROW EXECUTE FUNCTION vibetype.trigger_metadata_update();


--
-- Name: account_block account_block_blocked_account_id_fkey; Type: FK CONSTRAINT; Schema: vibetype; Owner: ci
--

ALTER TABLE ONLY vibetype.account_block
    ADD CONSTRAINT account_block_blocked_account_id_fkey FOREIGN KEY (blocked_account_id) REFERENCES vibetype.account(id) ON DELETE CASCADE;


--
-- Name: account_block account_block_created_by_fkey; Type: FK CONSTRAINT; Schema: vibetype; Owner: ci
--

ALTER TABLE ONLY vibetype.account_block
    ADD CONSTRAINT account_block_created_by_fkey FOREIGN KEY (created_by) REFERENCES vibetype.account(id) ON DELETE CASCADE;


--
-- Name: account account_id_fkey; Type: FK CONSTRAINT; Schema: vibetype; Owner: ci
--

ALTER TABLE ONLY vibetype.account
    ADD CONSTRAINT account_id_fkey FOREIGN KEY (id) REFERENCES vibetype_private.account(id) ON DELETE CASCADE;


--
-- Name: account_social_network account_social_network_account_id_fkey; Type: FK CONSTRAINT; Schema: vibetype; Owner: ci
--

ALTER TABLE ONLY vibetype.account_social_network
    ADD CONSTRAINT account_social_network_account_id_fkey FOREIGN KEY (account_id) REFERENCES vibetype.account(id) ON DELETE CASCADE;


--
-- Name: achievement achievement_account_id_fkey; Type: FK CONSTRAINT; Schema: vibetype; Owner: ci
--

ALTER TABLE ONLY vibetype.achievement
    ADD CONSTRAINT achievement_account_id_fkey FOREIGN KEY (account_id) REFERENCES vibetype.account(id) ON DELETE CASCADE;


--
-- Name: address address_created_by_fkey; Type: FK CONSTRAINT; Schema: vibetype; Owner: ci
--

ALTER TABLE ONLY vibetype.address
    ADD CONSTRAINT address_created_by_fkey FOREIGN KEY (created_by) REFERENCES vibetype.account(id) ON DELETE CASCADE;


--
-- Name: address address_updated_by_fkey; Type: FK CONSTRAINT; Schema: vibetype; Owner: ci
--

ALTER TABLE ONLY vibetype.address
    ADD CONSTRAINT address_updated_by_fkey FOREIGN KEY (updated_by) REFERENCES vibetype.account(id) ON DELETE SET NULL;


--
-- Name: app app_created_by_fkey; Type: FK CONSTRAINT; Schema: vibetype; Owner: ci
--

ALTER TABLE ONLY vibetype.app
    ADD CONSTRAINT app_created_by_fkey FOREIGN KEY (created_by) REFERENCES vibetype.account(id) ON DELETE CASCADE;


--
-- Name: attendance attendance_contact_id_fkey; Type: FK CONSTRAINT; Schema: vibetype; Owner: ci
--

ALTER TABLE ONLY vibetype.attendance
    ADD CONSTRAINT attendance_contact_id_fkey FOREIGN KEY (contact_id) REFERENCES vibetype.contact(id) ON DELETE SET NULL;


--
-- Name: attendance attendance_guest_id_fkey; Type: FK CONSTRAINT; Schema: vibetype; Owner: ci
--

ALTER TABLE ONLY vibetype.attendance
    ADD CONSTRAINT attendance_guest_id_fkey FOREIGN KEY (guest_id) REFERENCES vibetype.guest(id) ON DELETE CASCADE;


--
-- Name: attendance attendance_updated_by_fkey; Type: FK CONSTRAINT; Schema: vibetype; Owner: ci
--

ALTER TABLE ONLY vibetype.attendance
    ADD CONSTRAINT attendance_updated_by_fkey FOREIGN KEY (updated_by) REFERENCES vibetype.account(id) ON DELETE SET NULL;


--
-- Name: contact contact_account_id_fkey; Type: FK CONSTRAINT; Schema: vibetype; Owner: ci
--

ALTER TABLE ONLY vibetype.contact
    ADD CONSTRAINT contact_account_id_fkey FOREIGN KEY (account_id) REFERENCES vibetype.account(id) ON DELETE SET NULL;


--
-- Name: contact contact_address_id_fkey; Type: FK CONSTRAINT; Schema: vibetype; Owner: ci
--

ALTER TABLE ONLY vibetype.contact
    ADD CONSTRAINT contact_address_id_fkey FOREIGN KEY (address_id) REFERENCES vibetype.address(id) ON DELETE SET NULL;


--
-- Name: contact contact_created_by_fkey; Type: FK CONSTRAINT; Schema: vibetype; Owner: ci
--

ALTER TABLE ONLY vibetype.contact
    ADD CONSTRAINT contact_created_by_fkey FOREIGN KEY (created_by) REFERENCES vibetype.account(id) ON DELETE CASCADE;


--
-- Name: contact_group contact_group_created_by_fkey; Type: FK CONSTRAINT; Schema: vibetype; Owner: ci
--

ALTER TABLE ONLY vibetype.contact_group
    ADD CONSTRAINT contact_group_created_by_fkey FOREIGN KEY (created_by) REFERENCES vibetype.account(id) ON DELETE CASCADE;


--
-- Name: contact_group_member contact_group_member_contact_group_id_fkey; Type: FK CONSTRAINT; Schema: vibetype; Owner: ci
--

ALTER TABLE ONLY vibetype.contact_group_member
    ADD CONSTRAINT contact_group_member_contact_group_id_fkey FOREIGN KEY (contact_group_id) REFERENCES vibetype.contact_group(id) ON DELETE CASCADE;


--
-- Name: contact_group_member contact_group_member_contact_id_fkey; Type: FK CONSTRAINT; Schema: vibetype; Owner: ci
--

ALTER TABLE ONLY vibetype.contact_group_member
    ADD CONSTRAINT contact_group_member_contact_id_fkey FOREIGN KEY (contact_id) REFERENCES vibetype.contact(id) ON DELETE CASCADE;


--
-- Name: device device_created_by_fkey; Type: FK CONSTRAINT; Schema: vibetype; Owner: ci
--

ALTER TABLE ONLY vibetype.device
    ADD CONSTRAINT device_created_by_fkey FOREIGN KEY (created_by) REFERENCES vibetype.account(id) ON DELETE CASCADE;


--
-- Name: device device_updated_by_fkey; Type: FK CONSTRAINT; Schema: vibetype; Owner: ci
--

ALTER TABLE ONLY vibetype.device
    ADD CONSTRAINT device_updated_by_fkey FOREIGN KEY (updated_by) REFERENCES vibetype.account(id) ON DELETE SET NULL;


--
-- Name: event event_address_id_fkey; Type: FK CONSTRAINT; Schema: vibetype; Owner: ci
--

ALTER TABLE ONLY vibetype.event
    ADD CONSTRAINT event_address_id_fkey FOREIGN KEY (address_id) REFERENCES vibetype.address(id) ON DELETE SET NULL;


--
-- Name: event_app event_app_app_id_fkey; Type: FK CONSTRAINT; Schema: vibetype; Owner: ci
--

ALTER TABLE ONLY vibetype.event_app
    ADD CONSTRAINT event_app_app_id_fkey FOREIGN KEY (app_id) REFERENCES vibetype.app(id) ON DELETE CASCADE;


--
-- Name: event_app event_app_created_by_fkey; Type: FK CONSTRAINT; Schema: vibetype; Owner: ci
--

ALTER TABLE ONLY vibetype.event_app
    ADD CONSTRAINT event_app_created_by_fkey FOREIGN KEY (created_by) REFERENCES vibetype.account(id) ON DELETE CASCADE;


--
-- Name: event_app event_app_event_id_fkey; Type: FK CONSTRAINT; Schema: vibetype; Owner: ci
--

ALTER TABLE ONLY vibetype.event_app
    ADD CONSTRAINT event_app_event_id_fkey FOREIGN KEY (event_id) REFERENCES vibetype.event(id) ON DELETE CASCADE;


--
-- Name: event_category_mapping event_category_mapping_category_id_fkey; Type: FK CONSTRAINT; Schema: vibetype; Owner: ci
--

ALTER TABLE ONLY vibetype.event_category_mapping
    ADD CONSTRAINT event_category_mapping_category_id_fkey FOREIGN KEY (category_id) REFERENCES vibetype.event_category(id) ON DELETE CASCADE;


--
-- Name: event_category_mapping event_category_mapping_event_id_fkey; Type: FK CONSTRAINT; Schema: vibetype; Owner: ci
--

ALTER TABLE ONLY vibetype.event_category_mapping
    ADD CONSTRAINT event_category_mapping_event_id_fkey FOREIGN KEY (event_id) REFERENCES vibetype.event(id) ON DELETE CASCADE;


--
-- Name: event event_created_by_fkey; Type: FK CONSTRAINT; Schema: vibetype; Owner: ci
--

ALTER TABLE ONLY vibetype.event
    ADD CONSTRAINT event_created_by_fkey FOREIGN KEY (created_by) REFERENCES vibetype.account(id) ON DELETE CASCADE;


--
-- Name: event_favorite event_favorite_created_by_fkey; Type: FK CONSTRAINT; Schema: vibetype; Owner: ci
--

ALTER TABLE ONLY vibetype.event_favorite
    ADD CONSTRAINT event_favorite_created_by_fkey FOREIGN KEY (created_by) REFERENCES vibetype.account(id) ON DELETE CASCADE;


--
-- Name: event_favorite event_favorite_event_id_fkey; Type: FK CONSTRAINT; Schema: vibetype; Owner: ci
--

ALTER TABLE ONLY vibetype.event_favorite
    ADD CONSTRAINT event_favorite_event_id_fkey FOREIGN KEY (event_id) REFERENCES vibetype.event(id) ON DELETE CASCADE;


--
-- Name: event_format_mapping event_format_mapping_event_id_fkey; Type: FK CONSTRAINT; Schema: vibetype; Owner: ci
--

ALTER TABLE ONLY vibetype.event_format_mapping
    ADD CONSTRAINT event_format_mapping_event_id_fkey FOREIGN KEY (event_id) REFERENCES vibetype.event(id) ON DELETE CASCADE;


--
-- Name: event_format_mapping event_format_mapping_format_id_fkey; Type: FK CONSTRAINT; Schema: vibetype; Owner: ci
--

ALTER TABLE ONLY vibetype.event_format_mapping
    ADD CONSTRAINT event_format_mapping_format_id_fkey FOREIGN KEY (format_id) REFERENCES vibetype.event_format(id) ON DELETE CASCADE;


--
-- Name: event_invitation_link event_invitation_link_event_id_fkey; Type: FK CONSTRAINT; Schema: vibetype; Owner: ci
--

ALTER TABLE ONLY vibetype.event_invitation_link
    ADD CONSTRAINT event_invitation_link_event_id_fkey FOREIGN KEY (event_id) REFERENCES vibetype.event(id) ON DELETE CASCADE;


--
-- Name: event_recommendation event_recommendation_account_id_fkey; Type: FK CONSTRAINT; Schema: vibetype; Owner: ci
--

ALTER TABLE ONLY vibetype.event_recommendation
    ADD CONSTRAINT event_recommendation_account_id_fkey FOREIGN KEY (account_id) REFERENCES vibetype.account(id) ON DELETE CASCADE;


--
-- Name: event_recommendation event_recommendation_event_id_fkey; Type: FK CONSTRAINT; Schema: vibetype; Owner: ci
--

ALTER TABLE ONLY vibetype.event_recommendation
    ADD CONSTRAINT event_recommendation_event_id_fkey FOREIGN KEY (event_id) REFERENCES vibetype.event(id) ON DELETE CASCADE;


--
-- Name: event_upload event_upload_event_id_fkey; Type: FK CONSTRAINT; Schema: vibetype; Owner: ci
--

ALTER TABLE ONLY vibetype.event_upload
    ADD CONSTRAINT event_upload_event_id_fkey FOREIGN KEY (event_id) REFERENCES vibetype.event(id) ON DELETE CASCADE;


--
-- Name: event_upload event_upload_upload_id_fkey; Type: FK CONSTRAINT; Schema: vibetype; Owner: ci
--

ALTER TABLE ONLY vibetype.event_upload
    ADD CONSTRAINT event_upload_upload_id_fkey FOREIGN KEY (upload_id) REFERENCES vibetype.upload(id) ON DELETE CASCADE;


--
-- Name: friendship friendship_a_account_id_fkey; Type: FK CONSTRAINT; Schema: vibetype; Owner: ci
--

ALTER TABLE ONLY vibetype.friendship
    ADD CONSTRAINT friendship_a_account_id_fkey FOREIGN KEY (a_account_id) REFERENCES vibetype.account(id) ON DELETE CASCADE;


--
-- Name: friendship friendship_b_account_id_fkey; Type: FK CONSTRAINT; Schema: vibetype; Owner: ci
--

ALTER TABLE ONLY vibetype.friendship
    ADD CONSTRAINT friendship_b_account_id_fkey FOREIGN KEY (b_account_id) REFERENCES vibetype.account(id) ON DELETE CASCADE;


--
-- Name: friendship friendship_created_by_fkey; Type: FK CONSTRAINT; Schema: vibetype; Owner: ci
--

ALTER TABLE ONLY vibetype.friendship
    ADD CONSTRAINT friendship_created_by_fkey FOREIGN KEY (created_by) REFERENCES vibetype.account(id) ON DELETE CASCADE;


--
-- Name: friendship friendship_updated_by_fkey; Type: FK CONSTRAINT; Schema: vibetype; Owner: ci
--

ALTER TABLE ONLY vibetype.friendship
    ADD CONSTRAINT friendship_updated_by_fkey FOREIGN KEY (updated_by) REFERENCES vibetype.account(id) ON DELETE SET NULL;


--
-- Name: guest guest_contact_id_fkey; Type: FK CONSTRAINT; Schema: vibetype; Owner: ci
--

ALTER TABLE ONLY vibetype.guest
    ADD CONSTRAINT guest_contact_id_fkey FOREIGN KEY (contact_id) REFERENCES vibetype.contact(id) ON DELETE CASCADE;


--
-- Name: guest guest_event_id_fkey; Type: FK CONSTRAINT; Schema: vibetype; Owner: ci
--

ALTER TABLE ONLY vibetype.guest
    ADD CONSTRAINT guest_event_id_fkey FOREIGN KEY (event_id) REFERENCES vibetype.event(id) ON DELETE CASCADE;


--
-- Name: guest guest_updated_by_fkey; Type: FK CONSTRAINT; Schema: vibetype; Owner: ci
--

ALTER TABLE ONLY vibetype.guest
    ADD CONSTRAINT guest_updated_by_fkey FOREIGN KEY (updated_by) REFERENCES vibetype.account(id) ON DELETE SET NULL;


--
-- Name: legal_term_acceptance legal_term_acceptance_account_id_fkey; Type: FK CONSTRAINT; Schema: vibetype; Owner: ci
--

ALTER TABLE ONLY vibetype.legal_term_acceptance
    ADD CONSTRAINT legal_term_acceptance_account_id_fkey FOREIGN KEY (account_id) REFERENCES vibetype.account(id) ON DELETE CASCADE;


--
-- Name: legal_term_acceptance legal_term_acceptance_legal_term_id_fkey; Type: FK CONSTRAINT; Schema: vibetype; Owner: ci
--

ALTER TABLE ONLY vibetype.legal_term_acceptance
    ADD CONSTRAINT legal_term_acceptance_legal_term_id_fkey FOREIGN KEY (legal_term_id) REFERENCES vibetype.legal_term(id) ON DELETE RESTRICT;


--
-- Name: preference_event_category preference_event_category_account_id_fkey; Type: FK CONSTRAINT; Schema: vibetype; Owner: ci
--

ALTER TABLE ONLY vibetype.preference_event_category
    ADD CONSTRAINT preference_event_category_account_id_fkey FOREIGN KEY (account_id) REFERENCES vibetype.account(id) ON DELETE CASCADE;


--
-- Name: preference_event_category preference_event_category_category_id_fkey; Type: FK CONSTRAINT; Schema: vibetype; Owner: ci
--

ALTER TABLE ONLY vibetype.preference_event_category
    ADD CONSTRAINT preference_event_category_category_id_fkey FOREIGN KEY (category_id) REFERENCES vibetype.event_category(id) ON DELETE CASCADE;


--
-- Name: preference_event_format preference_event_format_account_id_fkey; Type: FK CONSTRAINT; Schema: vibetype; Owner: ci
--

ALTER TABLE ONLY vibetype.preference_event_format
    ADD CONSTRAINT preference_event_format_account_id_fkey FOREIGN KEY (account_id) REFERENCES vibetype.account(id) ON DELETE CASCADE;


--
-- Name: preference_event_format preference_event_format_format_id_fkey; Type: FK CONSTRAINT; Schema: vibetype; Owner: ci
--

ALTER TABLE ONLY vibetype.preference_event_format
    ADD CONSTRAINT preference_event_format_format_id_fkey FOREIGN KEY (format_id) REFERENCES vibetype.event_format(id) ON DELETE CASCADE;


--
-- Name: preference_event_location preference_event_location_created_by_fkey; Type: FK CONSTRAINT; Schema: vibetype; Owner: ci
--

ALTER TABLE ONLY vibetype.preference_event_location
    ADD CONSTRAINT preference_event_location_created_by_fkey FOREIGN KEY (created_by) REFERENCES vibetype.account(id) ON DELETE CASCADE;


--
-- Name: preference_event_size preference_event_size_account_id_fkey; Type: FK CONSTRAINT; Schema: vibetype; Owner: ci
--

ALTER TABLE ONLY vibetype.preference_event_size
    ADD CONSTRAINT preference_event_size_account_id_fkey FOREIGN KEY (account_id) REFERENCES vibetype.account(id) ON DELETE CASCADE;


--
-- Name: profile_picture profile_picture_account_id_fkey; Type: FK CONSTRAINT; Schema: vibetype; Owner: ci
--

ALTER TABLE ONLY vibetype.profile_picture
    ADD CONSTRAINT profile_picture_account_id_fkey FOREIGN KEY (account_id) REFERENCES vibetype.account(id) ON DELETE CASCADE;


--
-- Name: profile_picture profile_picture_upload_id_fkey; Type: FK CONSTRAINT; Schema: vibetype; Owner: ci
--

ALTER TABLE ONLY vibetype.profile_picture
    ADD CONSTRAINT profile_picture_upload_id_fkey FOREIGN KEY (upload_id) REFERENCES vibetype.upload(id) ON DELETE CASCADE;


--
-- Name: report report_created_by_fkey; Type: FK CONSTRAINT; Schema: vibetype; Owner: ci
--

ALTER TABLE ONLY vibetype.report
    ADD CONSTRAINT report_created_by_fkey FOREIGN KEY (created_by) REFERENCES vibetype.account(id) ON DELETE CASCADE;


--
-- Name: report report_target_account_id_fkey; Type: FK CONSTRAINT; Schema: vibetype; Owner: ci
--

ALTER TABLE ONLY vibetype.report
    ADD CONSTRAINT report_target_account_id_fkey FOREIGN KEY (target_account_id) REFERENCES vibetype.account(id) ON DELETE CASCADE;


--
-- Name: report report_target_event_id_fkey; Type: FK CONSTRAINT; Schema: vibetype; Owner: ci
--

ALTER TABLE ONLY vibetype.report
    ADD CONSTRAINT report_target_event_id_fkey FOREIGN KEY (target_event_id) REFERENCES vibetype.event(id) ON DELETE CASCADE;


--
-- Name: report report_target_upload_id_fkey; Type: FK CONSTRAINT; Schema: vibetype; Owner: ci
--

ALTER TABLE ONLY vibetype.report
    ADD CONSTRAINT report_target_upload_id_fkey FOREIGN KEY (target_upload_id) REFERENCES vibetype.upload(id) ON DELETE CASCADE;


--
-- Name: upload upload_created_by_fkey; Type: FK CONSTRAINT; Schema: vibetype; Owner: ci
--

ALTER TABLE ONLY vibetype.upload
    ADD CONSTRAINT upload_created_by_fkey FOREIGN KEY (created_by) REFERENCES vibetype.account(id) ON DELETE CASCADE;


--
-- Name: email email_updated_by_fkey; Type: FK CONSTRAINT; Schema: vibetype_private; Owner: ci
--

ALTER TABLE ONLY vibetype_private.email
    ADD CONSTRAINT email_updated_by_fkey FOREIGN KEY (updated_by) REFERENCES vibetype.account(id) ON DELETE SET NULL;


--
-- Name: event_search_vector event_search_vector_event_id_fkey; Type: FK CONSTRAINT; Schema: vibetype_private; Owner: ci
--

ALTER TABLE ONLY vibetype_private.event_search_vector
    ADD CONSTRAINT event_search_vector_event_id_fkey FOREIGN KEY (event_id) REFERENCES vibetype.event(id) ON DELETE CASCADE;


--
-- Name: friendship_pending friendship_pending_account_id_fkey; Type: FK CONSTRAINT; Schema: vibetype_private; Owner: ci
--

ALTER TABLE ONLY vibetype_private.friendship_pending
    ADD CONSTRAINT friendship_pending_account_id_fkey FOREIGN KEY (account_id) REFERENCES vibetype.account(id) ON DELETE CASCADE;


--
-- Name: friendship_pending friendship_pending_contact_id_fkey; Type: FK CONSTRAINT; Schema: vibetype_private; Owner: ci
--

ALTER TABLE ONLY vibetype_private.friendship_pending
    ADD CONSTRAINT friendship_pending_contact_id_fkey FOREIGN KEY (contact_id) REFERENCES vibetype.contact(id) ON DELETE CASCADE;


--
-- Name: jwt jwt_subject_fkey; Type: FK CONSTRAINT; Schema: vibetype_private; Owner: ci
--

ALTER TABLE ONLY vibetype_private.jwt
    ADD CONSTRAINT jwt_subject_fkey FOREIGN KEY (subject) REFERENCES vibetype.account(id) ON DELETE CASCADE;


--
-- Name: jwt jwt_updated_by_fkey; Type: FK CONSTRAINT; Schema: vibetype_private; Owner: ci
--

ALTER TABLE ONLY vibetype_private.jwt
    ADD CONSTRAINT jwt_updated_by_fkey FOREIGN KEY (updated_by) REFERENCES vibetype.account(id) ON DELETE SET NULL;


--
-- Name: account; Type: ROW SECURITY; Schema: vibetype; Owner: ci
--

ALTER TABLE vibetype.account ENABLE ROW LEVEL SECURITY;

--
-- Name: account_block; Type: ROW SECURITY; Schema: vibetype; Owner: ci
--

ALTER TABLE vibetype.account_block ENABLE ROW LEVEL SECURITY;

--
-- Name: account_block account_block_all; Type: POLICY; Schema: vibetype; Owner: ci
--

CREATE POLICY account_block_all ON vibetype.account_block USING ((created_by = vibetype.invoker_account_id()));


--
-- Name: account account_select; Type: POLICY; Schema: vibetype; Owner: ci
--

CREATE POLICY account_select ON vibetype.account FOR SELECT USING (((NOT (EXISTS ( SELECT 1
   FROM unnest(( SELECT vibetype_private.account_block_ids() AS account_block_ids)) b(b)
  WHERE (b.b = account.id)))) AND email_address_verified));


--
-- Name: account_social_network; Type: ROW SECURITY; Schema: vibetype; Owner: ci
--

ALTER TABLE vibetype.account_social_network ENABLE ROW LEVEL SECURITY;

--
-- Name: account_social_network account_social_network_all; Type: POLICY; Schema: vibetype; Owner: ci
--

CREATE POLICY account_social_network_all ON vibetype.account_social_network USING ((account_id = vibetype.invoker_account_id()));


--
-- Name: account_social_network account_social_network_select; Type: POLICY; Schema: vibetype; Owner: ci
--

CREATE POLICY account_social_network_select ON vibetype.account_social_network FOR SELECT USING (true);


--
-- Name: account account_update; Type: POLICY; Schema: vibetype; Owner: ci
--

CREATE POLICY account_update ON vibetype.account FOR UPDATE USING ((id = vibetype.invoker_account_id()));


--
-- Name: achievement; Type: ROW SECURITY; Schema: vibetype; Owner: ci
--

ALTER TABLE vibetype.achievement ENABLE ROW LEVEL SECURITY;

--
-- Name: achievement achievement_early_bird_delete; Type: POLICY; Schema: vibetype; Owner: ci
--

CREATE POLICY achievement_early_bird_delete ON vibetype.achievement FOR DELETE TO vibetype_account USING (((account_id = vibetype.invoker_account_id()) AND (achievement = 'early_bird'::vibetype.achievement_type)));


--
-- Name: achievement achievement_early_bird_insert; Type: POLICY; Schema: vibetype; Owner: ci
--

CREATE POLICY achievement_early_bird_insert ON vibetype.achievement FOR INSERT TO vibetype_account WITH CHECK (((account_id = vibetype.invoker_account_id()) AND (achievement = 'early_bird'::vibetype.achievement_type)));


--
-- Name: achievement achievement_select; Type: POLICY; Schema: vibetype; Owner: ci
--

CREATE POLICY achievement_select ON vibetype.achievement FOR SELECT USING (true);


--
-- Name: address; Type: ROW SECURITY; Schema: vibetype; Owner: ci
--

ALTER TABLE vibetype.address ENABLE ROW LEVEL SECURITY;

--
-- Name: address address_all; Type: POLICY; Schema: vibetype; Owner: ci
--

CREATE POLICY address_all ON vibetype.address USING ((((created_by = vibetype.invoker_account_id()) OR (EXISTS ( SELECT 1
   FROM vibetype.event e
  WHERE (e.address_id = address.id)))) AND (NOT (EXISTS ( SELECT 1
   FROM unnest(( SELECT vibetype_private.account_block_ids() AS account_block_ids)) b(b)
  WHERE (b.b = address.created_by)))))) WITH CHECK ((created_by = vibetype.invoker_account_id()));


--
-- Name: address address_delete_creator; Type: POLICY; Schema: vibetype; Owner: ci
--

CREATE POLICY address_delete_creator ON vibetype.address AS RESTRICTIVE FOR DELETE USING ((created_by = vibetype.invoker_account_id()));


--
-- Name: address address_update_creator; Type: POLICY; Schema: vibetype; Owner: ci
--

CREATE POLICY address_update_creator ON vibetype.address AS RESTRICTIVE FOR UPDATE USING ((created_by = vibetype.invoker_account_id()));


--
-- Name: app; Type: ROW SECURITY; Schema: vibetype; Owner: ci
--

ALTER TABLE vibetype.app ENABLE ROW LEVEL SECURITY;

--
-- Name: app app_select; Type: POLICY; Schema: vibetype; Owner: ci
--

CREATE POLICY app_select ON vibetype.app FOR SELECT USING (true);


--
-- Name: attendance; Type: ROW SECURITY; Schema: vibetype; Owner: ci
--

ALTER TABLE vibetype.attendance ENABLE ROW LEVEL SECURITY;

--
-- Name: attendance attendance_insert; Type: POLICY; Schema: vibetype; Owner: ci
--

CREATE POLICY attendance_insert ON vibetype.attendance FOR INSERT WITH CHECK ((EXISTS ( SELECT 1
   FROM vibetype.guest g
  WHERE ((g.id = attendance.guest_id) AND (g.event_id = ANY (( SELECT vibetype_private.events_organized() AS events_organized)::uuid[])) AND (NOT (EXISTS ( SELECT 1
           FROM unnest(( SELECT vibetype_private.contacts_blocked() AS contacts_blocked)) c(c)
          WHERE (c.c = g.contact_id))))))));


--
-- Name: attendance attendance_select; Type: POLICY; Schema: vibetype; Owner: ci
--

CREATE POLICY attendance_select ON vibetype.attendance FOR SELECT USING (((id = ANY (( SELECT vibetype.attendance_claim_array() AS attendance_claim_array)::uuid[])) OR (EXISTS ( SELECT 1
   FROM vibetype.guest g
  WHERE (g.id = attendance.guest_id)))));


--
-- Name: attendance attendance_update; Type: POLICY; Schema: vibetype; Owner: ci
--

CREATE POLICY attendance_update ON vibetype.attendance FOR UPDATE USING (((guest_id = ANY (( SELECT vibetype.guest_claim_array() AS guest_claim_array)::uuid[])) OR (EXISTS ( SELECT 1
   FROM vibetype.guest g
  WHERE ((g.id = attendance.guest_id) AND (g.event_id = ANY (( SELECT vibetype_private.events_organized() AS events_organized)::uuid[])) AND (NOT (EXISTS ( SELECT 1
           FROM unnest(( SELECT vibetype_private.contacts_blocked() AS contacts_blocked)) c(c)
          WHERE (c.c = g.contact_id)))))))));


--
-- Name: contact; Type: ROW SECURITY; Schema: vibetype; Owner: ci
--

ALTER TABLE vibetype.contact ENABLE ROW LEVEL SECURITY;

--
-- Name: contact contact_delete; Type: POLICY; Schema: vibetype; Owner: ci
--

CREATE POLICY contact_delete ON vibetype.contact FOR DELETE USING (((created_by = vibetype.invoker_account_id()) AND (account_id IS DISTINCT FROM vibetype.invoker_account_id())));


--
-- Name: contact_group; Type: ROW SECURITY; Schema: vibetype; Owner: ci
--

ALTER TABLE vibetype.contact_group ENABLE ROW LEVEL SECURITY;

--
-- Name: contact_group contact_group_all; Type: POLICY; Schema: vibetype; Owner: ci
--

CREATE POLICY contact_group_all ON vibetype.contact_group USING ((created_by = ( SELECT vibetype.invoker_account_id() AS invoker_account_id)));


--
-- Name: contact_group_member; Type: ROW SECURITY; Schema: vibetype; Owner: ci
--

ALTER TABLE vibetype.contact_group_member ENABLE ROW LEVEL SECURITY;

--
-- Name: contact_group_member contact_group_member_delete; Type: POLICY; Schema: vibetype; Owner: ci
--

CREATE POLICY contact_group_member_delete ON vibetype.contact_group_member FOR DELETE USING ((EXISTS ( SELECT 1
   FROM vibetype.contact_group g
  WHERE ((g.id = contact_group_member.contact_group_id) AND (g.created_by = ( SELECT vibetype.invoker_account_id() AS invoker_account_id))))));


--
-- Name: contact_group_member contact_group_member_insert; Type: POLICY; Schema: vibetype; Owner: ci
--

CREATE POLICY contact_group_member_insert ON vibetype.contact_group_member FOR INSERT WITH CHECK (((EXISTS ( SELECT 1
   FROM vibetype.contact_group g
  WHERE ((g.id = contact_group_member.contact_group_id) AND (g.created_by = ( SELECT vibetype.invoker_account_id() AS invoker_account_id))))) AND (EXISTS ( SELECT 1
   FROM vibetype.contact c
  WHERE ((c.id = contact_group_member.contact_id) AND (c.created_by = ( SELECT vibetype.invoker_account_id() AS invoker_account_id)))))));


--
-- Name: contact_group_member contact_group_member_select; Type: POLICY; Schema: vibetype; Owner: ci
--

CREATE POLICY contact_group_member_select ON vibetype.contact_group_member FOR SELECT USING ((EXISTS ( SELECT 1
   FROM vibetype.contact_group g
  WHERE ((g.id = contact_group_member.contact_group_id) AND (g.created_by = ( SELECT vibetype.invoker_account_id() AS invoker_account_id))))));


--
-- Name: contact contact_insert; Type: POLICY; Schema: vibetype; Owner: ci
--

CREATE POLICY contact_insert ON vibetype.contact FOR INSERT WITH CHECK (((created_by = vibetype.invoker_account_id()) AND (NOT (EXISTS ( SELECT 1
   FROM unnest(( SELECT vibetype_private.account_block_ids() AS account_block_ids)) b(b)
  WHERE (b.b = contact.account_id))))));


--
-- Name: contact contact_select; Type: POLICY; Schema: vibetype; Owner: ci
--

CREATE POLICY contact_select ON vibetype.contact FOR SELECT USING ((((account_id = vibetype.invoker_account_id()) AND (NOT (EXISTS ( SELECT 1
   FROM unnest(( SELECT vibetype_private.account_block_ids() AS account_block_ids)) b(b)
  WHERE (b.b = contact.created_by))))) OR ((created_by = vibetype.invoker_account_id()) AND (NOT (EXISTS ( SELECT 1
   FROM unnest(( SELECT vibetype_private.account_block_ids() AS account_block_ids)) b(b)
  WHERE (b.b = contact.account_id))))) OR (id IN ( SELECT gci.contact_id
   FROM vibetype.guest_contact_ids() gci(contact_id)))));


--
-- Name: contact contact_update; Type: POLICY; Schema: vibetype; Owner: ci
--

CREATE POLICY contact_update ON vibetype.contact FOR UPDATE USING (((created_by = vibetype.invoker_account_id()) AND (NOT (EXISTS ( SELECT 1
   FROM unnest(( SELECT vibetype_private.account_block_ids() AS account_block_ids)) b(b)
  WHERE (b.b = contact.account_id))))));


--
-- Name: device; Type: ROW SECURITY; Schema: vibetype; Owner: ci
--

ALTER TABLE vibetype.device ENABLE ROW LEVEL SECURITY;

--
-- Name: device device_all; Type: POLICY; Schema: vibetype; Owner: ci
--

CREATE POLICY device_all ON vibetype.device USING ((created_by = vibetype.invoker_account_id()));


--
-- Name: device device_service_vibetype_select; Type: POLICY; Schema: vibetype; Owner: ci
--

CREATE POLICY device_service_vibetype_select ON vibetype.device FOR SELECT TO vibetype USING (true);


--
-- Name: event; Type: ROW SECURITY; Schema: vibetype; Owner: ci
--

ALTER TABLE vibetype.event ENABLE ROW LEVEL SECURITY;

--
-- Name: event event_all; Type: POLICY; Schema: vibetype; Owner: ci
--

CREATE POLICY event_all ON vibetype.event USING ((created_by = vibetype.invoker_account_id()));


--
-- Name: event_app; Type: ROW SECURITY; Schema: vibetype; Owner: ci
--

ALTER TABLE vibetype.event_app ENABLE ROW LEVEL SECURITY;

--
-- Name: event_app event_app_select; Type: POLICY; Schema: vibetype; Owner: ci
--

CREATE POLICY event_app_select ON vibetype.event_app FOR SELECT USING ((EXISTS ( SELECT 1
   FROM vibetype.event e
  WHERE (e.id = event_app.event_id))));


--
-- Name: event_category_mapping; Type: ROW SECURITY; Schema: vibetype; Owner: ci
--

ALTER TABLE vibetype.event_category_mapping ENABLE ROW LEVEL SECURITY;

--
-- Name: event_category_mapping event_category_mapping_delete; Type: POLICY; Schema: vibetype; Owner: ci
--

CREATE POLICY event_category_mapping_delete ON vibetype.event_category_mapping FOR DELETE USING ((( SELECT event.created_by
   FROM vibetype.event
  WHERE (event.id = event_category_mapping.event_id)) = vibetype.invoker_account_id()));


--
-- Name: event_category_mapping event_category_mapping_insert; Type: POLICY; Schema: vibetype; Owner: ci
--

CREATE POLICY event_category_mapping_insert ON vibetype.event_category_mapping FOR INSERT WITH CHECK ((( SELECT event.created_by
   FROM vibetype.event
  WHERE (event.id = event_category_mapping.event_id)) = vibetype.invoker_account_id()));


--
-- Name: event_category_mapping event_category_mapping_select; Type: POLICY; Schema: vibetype; Owner: ci
--

CREATE POLICY event_category_mapping_select ON vibetype.event_category_mapping FOR SELECT USING ((EXISTS ( SELECT 1
   FROM vibetype.event e
  WHERE (e.id = event_category_mapping.event_id))));


--
-- Name: event_favorite; Type: ROW SECURITY; Schema: vibetype; Owner: ci
--

ALTER TABLE vibetype.event_favorite ENABLE ROW LEVEL SECURITY;

--
-- Name: event_favorite event_favorite_all; Type: POLICY; Schema: vibetype; Owner: ci
--

CREATE POLICY event_favorite_all ON vibetype.event_favorite USING ((created_by = vibetype.invoker_account_id()));


--
-- Name: event_format_mapping; Type: ROW SECURITY; Schema: vibetype; Owner: ci
--

ALTER TABLE vibetype.event_format_mapping ENABLE ROW LEVEL SECURITY;

--
-- Name: event_format_mapping event_format_mapping_delete; Type: POLICY; Schema: vibetype; Owner: ci
--

CREATE POLICY event_format_mapping_delete ON vibetype.event_format_mapping FOR DELETE USING ((( SELECT event.created_by
   FROM vibetype.event
  WHERE (event.id = event_format_mapping.event_id)) = vibetype.invoker_account_id()));


--
-- Name: event_format_mapping event_format_mapping_insert; Type: POLICY; Schema: vibetype; Owner: ci
--

CREATE POLICY event_format_mapping_insert ON vibetype.event_format_mapping FOR INSERT WITH CHECK ((( SELECT event.created_by
   FROM vibetype.event
  WHERE (event.id = event_format_mapping.event_id)) = vibetype.invoker_account_id()));


--
-- Name: event_format_mapping event_format_mapping_select; Type: POLICY; Schema: vibetype; Owner: ci
--

CREATE POLICY event_format_mapping_select ON vibetype.event_format_mapping FOR SELECT USING ((EXISTS ( SELECT 1
   FROM vibetype.event e
  WHERE (e.id = event_format_mapping.event_id))));


--
-- Name: event_invitation_link; Type: ROW SECURITY; Schema: vibetype; Owner: ci
--

ALTER TABLE vibetype.event_invitation_link ENABLE ROW LEVEL SECURITY;

--
-- Name: event_invitation_link event_invitation_link_all; Type: POLICY; Schema: vibetype; Owner: ci
--

CREATE POLICY event_invitation_link_all ON vibetype.event_invitation_link USING ((EXISTS ( SELECT 1
   FROM vibetype.event e
  WHERE ((e.id = event_invitation_link.event_id) AND (e.created_by = ( SELECT vibetype.invoker_account_id() AS invoker_account_id))))));


--
-- Name: event_recommendation; Type: ROW SECURITY; Schema: vibetype; Owner: ci
--

ALTER TABLE vibetype.event_recommendation ENABLE ROW LEVEL SECURITY;

--
-- Name: event_recommendation event_recommendation_select; Type: POLICY; Schema: vibetype; Owner: ci
--

CREATE POLICY event_recommendation_select ON vibetype.event_recommendation FOR SELECT USING ((account_id = vibetype.invoker_account_id()));


--
-- Name: event event_select; Type: POLICY; Schema: vibetype; Owner: ci
--

CREATE POLICY event_select ON vibetype.event FOR SELECT USING (((published_at <= CURRENT_TIMESTAMP) AND (((visibility = 'public'::vibetype.event_visibility) AND ((guest_count_maximum IS NULL) OR (guest_count_maximum > guest_count)) AND (NOT (EXISTS ( SELECT 1
   FROM unnest(( SELECT vibetype_private.account_block_ids() AS account_block_ids)) b(b)
  WHERE (b.b = event.created_by))))) OR (EXISTS ( SELECT 1
   FROM unnest(( SELECT vibetype_private.events_invited() AS events_invited)) inv(inv)
  WHERE (inv.inv = event.id))) OR (EXISTS ( SELECT 1
   FROM unnest(( SELECT vibetype_private.events_with_claimed_attendance() AS events_with_claimed_attendance)) att(att)
  WHERE (att.att = event.id))))));


--
-- Name: event_upload; Type: ROW SECURITY; Schema: vibetype; Owner: ci
--

ALTER TABLE vibetype.event_upload ENABLE ROW LEVEL SECURITY;

--
-- Name: event_upload event_upload_delete; Type: POLICY; Schema: vibetype; Owner: ci
--

CREATE POLICY event_upload_delete ON vibetype.event_upload FOR DELETE USING ((EXISTS ( SELECT 1
   FROM vibetype.event e
  WHERE ((e.id = event_upload.event_id) AND (e.created_by = vibetype.invoker_account_id())))));


--
-- Name: event_upload event_upload_insert; Type: POLICY; Schema: vibetype; Owner: ci
--

CREATE POLICY event_upload_insert ON vibetype.event_upload FOR INSERT WITH CHECK (((EXISTS ( SELECT 1
   FROM vibetype.event e
  WHERE ((e.id = event_upload.event_id) AND (e.created_by = vibetype.invoker_account_id())))) AND vibetype_private.upload_is_own(upload_id)));


--
-- Name: event_upload event_upload_select; Type: POLICY; Schema: vibetype; Owner: ci
--

CREATE POLICY event_upload_select ON vibetype.event_upload FOR SELECT USING ((EXISTS ( SELECT 1
   FROM vibetype.event e
  WHERE (e.id = event_upload.event_id))));


--
-- Name: friendship; Type: ROW SECURITY; Schema: vibetype; Owner: ci
--

ALTER TABLE vibetype.friendship ENABLE ROW LEVEL SECURITY;

--
-- Name: friendship friendship_delete; Type: POLICY; Schema: vibetype; Owner: ci
--

CREATE POLICY friendship_delete ON vibetype.friendship FOR DELETE USING (((vibetype.invoker_account_id() = a_account_id) OR (vibetype.invoker_account_id() = b_account_id)));


--
-- Name: friendship friendship_insert; Type: POLICY; Schema: vibetype; Owner: ci
--

CREATE POLICY friendship_insert ON vibetype.friendship FOR INSERT WITH CHECK (((created_by = vibetype.invoker_account_id()) AND (status = 'requested'::vibetype.friendship_status) AND (((vibetype.invoker_account_id() = a_account_id) AND (NOT (EXISTS ( SELECT 1
   FROM unnest(( SELECT vibetype_private.account_block_ids() AS account_block_ids)) b(b)
  WHERE (b.b = friendship.b_account_id))))) OR ((vibetype.invoker_account_id() = b_account_id) AND (NOT (EXISTS ( SELECT 1
   FROM unnest(( SELECT vibetype_private.account_block_ids() AS account_block_ids)) b(b)
  WHERE (b.b = friendship.a_account_id))))))));


--
-- Name: friendship friendship_select; Type: POLICY; Schema: vibetype; Owner: ci
--

CREATE POLICY friendship_select ON vibetype.friendship FOR SELECT USING ((((vibetype.invoker_account_id() = a_account_id) AND (NOT (EXISTS ( SELECT 1
   FROM unnest(( SELECT vibetype_private.account_block_ids() AS account_block_ids)) b(b)
  WHERE (b.b = friendship.b_account_id))))) OR ((vibetype.invoker_account_id() = b_account_id) AND (NOT (EXISTS ( SELECT 1
   FROM unnest(( SELECT vibetype_private.account_block_ids() AS account_block_ids)) b(b)
  WHERE (b.b = friendship.a_account_id)))))));


--
-- Name: friendship friendship_update; Type: POLICY; Schema: vibetype; Owner: ci
--

CREATE POLICY friendship_update ON vibetype.friendship FOR UPDATE USING (((status = 'requested'::vibetype.friendship_status) AND (created_by <> vibetype.invoker_account_id()) AND (((vibetype.invoker_account_id() = a_account_id) AND (NOT (EXISTS ( SELECT 1
   FROM unnest(( SELECT vibetype_private.account_block_ids() AS account_block_ids)) b(b)
  WHERE (b.b = friendship.b_account_id))))) OR ((vibetype.invoker_account_id() = b_account_id) AND (NOT (EXISTS ( SELECT 1
   FROM unnest(( SELECT vibetype_private.account_block_ids() AS account_block_ids)) b(b)
  WHERE (b.b = friendship.a_account_id)))))))) WITH CHECK (((status = 'accepted'::vibetype.friendship_status) AND (created_by <> vibetype.invoker_account_id()) AND (updated_by = vibetype.invoker_account_id())));


--
-- Name: guest; Type: ROW SECURITY; Schema: vibetype; Owner: ci
--

ALTER TABLE vibetype.guest ENABLE ROW LEVEL SECURITY;

--
-- Name: guest guest_delete; Type: POLICY; Schema: vibetype; Owner: ci
--

CREATE POLICY guest_delete ON vibetype.guest FOR DELETE USING ((event_id = ANY (( SELECT vibetype_private.events_organized() AS events_organized)::uuid[])));


--
-- Name: guest guest_insert; Type: POLICY; Schema: vibetype; Owner: ci
--

CREATE POLICY guest_insert ON vibetype.guest FOR INSERT WITH CHECK (((event_id = ANY (( SELECT vibetype_private.events_organized() AS events_organized)::uuid[])) AND COALESCE((vibetype.event_guest_count_maximum(event_id) > ( SELECT e.guest_count
   FROM vibetype.event e
  WHERE (e.id = guest.event_id))), true) AND (EXISTS ( SELECT 1
   FROM vibetype.contact c
  WHERE ((c.id = guest.contact_id) AND (c.created_by = vibetype.invoker_account_id()) AND (NOT (EXISTS ( SELECT 1
           FROM unnest(( SELECT vibetype_private.account_block_ids() AS account_block_ids)) b(b)
          WHERE (b.b = c.account_id)))))))));


--
-- Name: guest guest_insert_join; Type: POLICY; Schema: vibetype; Owner: ci
--

CREATE POLICY guest_insert_join ON vibetype.guest FOR INSERT WITH CHECK (((EXISTS ( SELECT 1
   FROM vibetype.event e
  WHERE ((e.id = guest.event_id) AND (e.published_at <= CURRENT_TIMESTAMP) AND (e.visibility = 'public'::vibetype.event_visibility) AND ((e.guest_count_maximum IS NULL) OR (e.guest_count_maximum > e.guest_count))))) AND (EXISTS ( SELECT 1
   FROM vibetype.contact c
  WHERE ((c.id = guest.contact_id) AND (c.account_id = ( SELECT vibetype.invoker_account_id() AS invoker_account_id)) AND (c.created_by = ( SELECT vibetype.invoker_account_id() AS invoker_account_id)))))));


--
-- Name: guest guest_select; Type: POLICY; Schema: vibetype; Owner: ci
--

CREATE POLICY guest_select ON vibetype.guest FOR SELECT USING ((((id = ANY (( SELECT vibetype.guest_claim_array() AS guest_claim_array)::uuid[])) OR (contact_id = ANY (( SELECT vibetype_private.contacts_referring_invoker() AS contacts_referring_invoker)::uuid[])) OR (event_id = ANY (( SELECT vibetype_private.events_organized() AS events_organized)::uuid[]))) AND ((NOT (EXISTS ( SELECT 1
   FROM unnest(( SELECT vibetype_private.contacts_blocked() AS contacts_blocked)) c(c)
  WHERE (c.c = guest.contact_id)))) OR (id = ANY (( SELECT vibetype.guest_claim_array() AS guest_claim_array)::uuid[])) OR (contact_id = ANY (( SELECT vibetype_private.contacts_referring_invoker() AS contacts_referring_invoker)::uuid[])))));


--
-- Name: guest guest_update; Type: POLICY; Schema: vibetype; Owner: ci
--

CREATE POLICY guest_update ON vibetype.guest FOR UPDATE USING ((((id = ANY (( SELECT vibetype.guest_claim_array() AS guest_claim_array)::uuid[])) OR (contact_id = ANY (( SELECT vibetype_private.contacts_referring_invoker() AS contacts_referring_invoker)::uuid[])) OR (event_id = ANY (( SELECT vibetype_private.events_organized() AS events_organized)::uuid[]))) AND ((NOT (EXISTS ( SELECT 1
   FROM unnest(( SELECT vibetype_private.contacts_blocked() AS contacts_blocked)) c(c)
  WHERE (c.c = guest.contact_id)))) OR (id = ANY (( SELECT vibetype.guest_claim_array() AS guest_claim_array)::uuid[])) OR (contact_id = ANY (( SELECT vibetype_private.contacts_referring_invoker() AS contacts_referring_invoker)::uuid[])))));


--
-- Name: legal_term; Type: ROW SECURITY; Schema: vibetype; Owner: ci
--

ALTER TABLE vibetype.legal_term ENABLE ROW LEVEL SECURITY;

--
-- Name: legal_term_acceptance; Type: ROW SECURITY; Schema: vibetype; Owner: ci
--

ALTER TABLE vibetype.legal_term_acceptance ENABLE ROW LEVEL SECURITY;

--
-- Name: legal_term_acceptance legal_term_acceptance_all; Type: POLICY; Schema: vibetype; Owner: ci
--

CREATE POLICY legal_term_acceptance_all ON vibetype.legal_term_acceptance USING ((account_id = vibetype.invoker_account_id()));


--
-- Name: legal_term legal_term_select; Type: POLICY; Schema: vibetype; Owner: ci
--

CREATE POLICY legal_term_select ON vibetype.legal_term FOR SELECT USING (true);


--
-- Name: preference_event_category; Type: ROW SECURITY; Schema: vibetype; Owner: ci
--

ALTER TABLE vibetype.preference_event_category ENABLE ROW LEVEL SECURITY;

--
-- Name: preference_event_category preference_event_category_all; Type: POLICY; Schema: vibetype; Owner: ci
--

CREATE POLICY preference_event_category_all ON vibetype.preference_event_category USING ((account_id = vibetype.invoker_account_id()));


--
-- Name: preference_event_format; Type: ROW SECURITY; Schema: vibetype; Owner: ci
--

ALTER TABLE vibetype.preference_event_format ENABLE ROW LEVEL SECURITY;

--
-- Name: preference_event_format preference_event_format_all; Type: POLICY; Schema: vibetype; Owner: ci
--

CREATE POLICY preference_event_format_all ON vibetype.preference_event_format USING ((account_id = vibetype.invoker_account_id()));


--
-- Name: preference_event_location; Type: ROW SECURITY; Schema: vibetype; Owner: ci
--

ALTER TABLE vibetype.preference_event_location ENABLE ROW LEVEL SECURITY;

--
-- Name: preference_event_location preference_event_location_all; Type: POLICY; Schema: vibetype; Owner: ci
--

CREATE POLICY preference_event_location_all ON vibetype.preference_event_location USING ((created_by = vibetype.invoker_account_id()));


--
-- Name: preference_event_size; Type: ROW SECURITY; Schema: vibetype; Owner: ci
--

ALTER TABLE vibetype.preference_event_size ENABLE ROW LEVEL SECURITY;

--
-- Name: preference_event_size preference_event_size_all; Type: POLICY; Schema: vibetype; Owner: ci
--

CREATE POLICY preference_event_size_all ON vibetype.preference_event_size USING ((account_id = vibetype.invoker_account_id()));


--
-- Name: profile_picture; Type: ROW SECURITY; Schema: vibetype; Owner: ci
--

ALTER TABLE vibetype.profile_picture ENABLE ROW LEVEL SECURITY;

--
-- Name: profile_picture profile_picture_all; Type: POLICY; Schema: vibetype; Owner: ci
--

CREATE POLICY profile_picture_all ON vibetype.profile_picture USING ((account_id = vibetype.invoker_account_id()));


--
-- Name: profile_picture profile_picture_delete_service; Type: POLICY; Schema: vibetype; Owner: ci
--

CREATE POLICY profile_picture_delete_service ON vibetype.profile_picture FOR DELETE TO vibetype USING (true);


--
-- Name: profile_picture profile_picture_select; Type: POLICY; Schema: vibetype; Owner: ci
--

CREATE POLICY profile_picture_select ON vibetype.profile_picture FOR SELECT USING (true);


--
-- Name: profile_picture profile_picture_upload_own; Type: POLICY; Schema: vibetype; Owner: ci
--

CREATE POLICY profile_picture_upload_own ON vibetype.profile_picture AS RESTRICTIVE USING (true) WITH CHECK (vibetype_private.upload_is_own(upload_id));


--
-- Name: report; Type: ROW SECURITY; Schema: vibetype; Owner: ci
--

ALTER TABLE vibetype.report ENABLE ROW LEVEL SECURITY;

--
-- Name: report report_all; Type: POLICY; Schema: vibetype; Owner: ci
--

CREATE POLICY report_all ON vibetype.report USING ((created_by = vibetype.invoker_account_id()));


--
-- Name: upload; Type: ROW SECURITY; Schema: vibetype; Owner: ci
--

ALTER TABLE vibetype.upload ENABLE ROW LEVEL SECURITY;

--
-- Name: upload upload_delete; Type: POLICY; Schema: vibetype; Owner: ci
--

CREATE POLICY upload_delete ON vibetype.upload FOR DELETE USING ((created_by = vibetype.invoker_account_id()));


--
-- Name: upload upload_insert; Type: POLICY; Schema: vibetype; Owner: ci
--

CREATE POLICY upload_insert ON vibetype.upload FOR INSERT WITH CHECK ((created_by = vibetype.invoker_account_id()));


--
-- Name: upload upload_select; Type: POLICY; Schema: vibetype; Owner: ci
--

CREATE POLICY upload_select ON vibetype.upload FOR SELECT USING (((created_by = vibetype.invoker_account_id()) OR (EXISTS ( SELECT 1
   FROM vibetype.profile_picture p
  WHERE (p.upload_id = upload.id)))));


--
-- Name: upload upload_select_event; Type: POLICY; Schema: vibetype; Owner: ci
--

CREATE POLICY upload_select_event ON vibetype.upload FOR SELECT USING ((EXISTS ( SELECT 1
   FROM vibetype.event_upload eu
  WHERE (eu.upload_id = upload.id))));


--
-- Name: upload upload_service_vibetype_all; Type: POLICY; Schema: vibetype; Owner: ci
--

CREATE POLICY upload_service_vibetype_all ON vibetype.upload TO vibetype USING (true);


--
-- Name: upload upload_update; Type: POLICY; Schema: vibetype; Owner: ci
--

CREATE POLICY upload_update ON vibetype.upload FOR UPDATE USING ((created_by = vibetype.invoker_account_id()));


--
-- Name: achievement_code; Type: ROW SECURITY; Schema: vibetype_private; Owner: ci
--

ALTER TABLE vibetype_private.achievement_code ENABLE ROW LEVEL SECURITY;

--
-- Name: achievement_code achievement_code_select; Type: POLICY; Schema: vibetype_private; Owner: ci
--

CREATE POLICY achievement_code_select ON vibetype_private.achievement_code FOR SELECT USING (true);


--
-- Name: email; Type: ROW SECURITY; Schema: vibetype_private; Owner: ci
--

ALTER TABLE vibetype_private.email ENABLE ROW LEVEL SECURITY;

--
-- Name: email email_service_vibetype_all; Type: POLICY; Schema: vibetype_private; Owner: ci
--

CREATE POLICY email_service_vibetype_all ON vibetype_private.email TO vibetype USING (true);


--
-- Name: rate_limit; Type: ROW SECURITY; Schema: vibetype_private; Owner: ci
--

ALTER TABLE vibetype_private.rate_limit ENABLE ROW LEVEL SECURITY;

--
-- Name: rate_limit rate_limit_select_grafana; Type: POLICY; Schema: vibetype_private; Owner: ci
--

CREATE POLICY rate_limit_select_grafana ON vibetype_private.rate_limit FOR SELECT TO grafana USING (true);


--
-- Name: SCHEMA vibetype; Type: ACL; Schema: -; Owner: ci
--

GRANT USAGE ON SCHEMA vibetype TO vibetype_anonymous;
GRANT USAGE ON SCHEMA vibetype TO vibetype_account;
GRANT USAGE ON SCHEMA vibetype TO reccoom;
GRANT USAGE ON SCHEMA vibetype TO vibetype;


--
-- Name: SCHEMA vibetype_private; Type: ACL; Schema: -; Owner: ci
--

GRANT USAGE ON SCHEMA vibetype_private TO grafana;
GRANT USAGE ON SCHEMA vibetype_private TO vibetype;


--
-- Name: FUNCTION account_block_accounts(); Type: ACL; Schema: vibetype; Owner: ci
--

REVOKE ALL ON FUNCTION vibetype.account_block_accounts() FROM PUBLIC;
GRANT ALL ON FUNCTION vibetype.account_block_accounts() TO vibetype_account;


--
-- Name: FUNCTION account_delete(password text); Type: ACL; Schema: vibetype; Owner: ci
--

REVOKE ALL ON FUNCTION vibetype.account_delete(password text) FROM PUBLIC;
GRANT ALL ON FUNCTION vibetype.account_delete(password text) TO vibetype_account;


--
-- Name: FUNCTION account_email_address(); Type: ACL; Schema: vibetype; Owner: ci
--

REVOKE ALL ON FUNCTION vibetype.account_email_address() FROM PUBLIC;
GRANT ALL ON FUNCTION vibetype.account_email_address() TO vibetype_account;


--
-- Name: FUNCTION account_email_address_verification(code uuid); Type: ACL; Schema: vibetype; Owner: ci
--

REVOKE ALL ON FUNCTION vibetype.account_email_address_verification(code uuid) FROM PUBLIC;
GRANT ALL ON FUNCTION vibetype.account_email_address_verification(code uuid) TO vibetype_account;
GRANT ALL ON FUNCTION vibetype.account_email_address_verification(code uuid) TO vibetype_anonymous;


--
-- Name: FUNCTION account_password_change(password_current text, password_new text); Type: ACL; Schema: vibetype; Owner: ci
--

REVOKE ALL ON FUNCTION vibetype.account_password_change(password_current text, password_new text) FROM PUBLIC;
GRANT ALL ON FUNCTION vibetype.account_password_change(password_current text, password_new text) TO vibetype_account;


--
-- Name: FUNCTION account_password_reset(code uuid, password text); Type: ACL; Schema: vibetype; Owner: ci
--

REVOKE ALL ON FUNCTION vibetype.account_password_reset(code uuid, password text) FROM PUBLIC;
GRANT ALL ON FUNCTION vibetype.account_password_reset(code uuid, password text) TO vibetype_anonymous;
GRANT ALL ON FUNCTION vibetype.account_password_reset(code uuid, password text) TO vibetype_account;


--
-- Name: FUNCTION account_password_reset_request(email_address text, language text, time_zone text); Type: ACL; Schema: vibetype; Owner: ci
--

REVOKE ALL ON FUNCTION vibetype.account_password_reset_request(email_address text, language text, time_zone text) FROM PUBLIC;
GRANT ALL ON FUNCTION vibetype.account_password_reset_request(email_address text, language text, time_zone text) TO vibetype_anonymous;
GRANT ALL ON FUNCTION vibetype.account_password_reset_request(email_address text, language text, time_zone text) TO vibetype_account;


--
-- Name: FUNCTION account_registration(birth_date date, email_address text, language text, legal_term_id uuid, password text, username text, time_zone text); Type: ACL; Schema: vibetype; Owner: ci
--

REVOKE ALL ON FUNCTION vibetype.account_registration(birth_date date, email_address text, language text, legal_term_id uuid, password text, username text, time_zone text) FROM PUBLIC;
GRANT ALL ON FUNCTION vibetype.account_registration(birth_date date, email_address text, language text, legal_term_id uuid, password text, username text, time_zone text) TO vibetype_anonymous;
GRANT ALL ON FUNCTION vibetype.account_registration(birth_date date, email_address text, language text, legal_term_id uuid, password text, username text, time_zone text) TO vibetype_account;


--
-- Name: FUNCTION account_registration_refresh(account_id uuid, language text); Type: ACL; Schema: vibetype; Owner: ci
--

REVOKE ALL ON FUNCTION vibetype.account_registration_refresh(account_id uuid, language text) FROM PUBLIC;
GRANT ALL ON FUNCTION vibetype.account_registration_refresh(account_id uuid, language text) TO vibetype_anonymous;


--
-- Name: TABLE account; Type: ACL; Schema: vibetype; Owner: ci
--

GRANT SELECT ON TABLE vibetype.account TO vibetype_account;
GRANT SELECT ON TABLE vibetype.account TO vibetype_anonymous;


--
-- Name: COLUMN account.description; Type: ACL; Schema: vibetype; Owner: ci
--

GRANT UPDATE(description) ON TABLE vibetype.account TO vibetype_account;


--
-- Name: COLUMN account.imprint_url; Type: ACL; Schema: vibetype; Owner: ci
--

GRANT UPDATE(imprint_url) ON TABLE vibetype.account TO vibetype_account;


--
-- Name: COLUMN account.display_name; Type: ACL; Schema: vibetype; Owner: ci
--

GRANT UPDATE(display_name) ON TABLE vibetype.account TO vibetype_account;


--
-- Name: COLUMN account.is_discoverable; Type: ACL; Schema: vibetype; Owner: ci
--

GRANT UPDATE(is_discoverable) ON TABLE vibetype.account TO vibetype_account;


--
-- Name: FUNCTION account_search(query text); Type: ACL; Schema: vibetype; Owner: ci
--

REVOKE ALL ON FUNCTION vibetype.account_search(query text) FROM PUBLIC;
GRANT ALL ON FUNCTION vibetype.account_search(query text) TO vibetype_account;
GRANT ALL ON FUNCTION vibetype.account_search(query text) TO vibetype_anonymous;


--
-- Name: FUNCTION account_search_match(query text); Type: ACL; Schema: vibetype; Owner: ci
--

REVOKE ALL ON FUNCTION vibetype.account_search_match(query text) FROM PUBLIC;
GRANT ALL ON FUNCTION vibetype.account_search_match(query text) TO vibetype_account;
GRANT ALL ON FUNCTION vibetype.account_search_match(query text) TO vibetype_anonymous;


--
-- Name: FUNCTION account_upload_quota_bytes(); Type: ACL; Schema: vibetype; Owner: ci
--

REVOKE ALL ON FUNCTION vibetype.account_upload_quota_bytes() FROM PUBLIC;
GRANT ALL ON FUNCTION vibetype.account_upload_quota_bytes() TO vibetype_account;


--
-- Name: FUNCTION account_upload_usage_bytes(); Type: ACL; Schema: vibetype; Owner: ci
--

REVOKE ALL ON FUNCTION vibetype.account_upload_usage_bytes() FROM PUBLIC;
GRANT ALL ON FUNCTION vibetype.account_upload_usage_bytes() TO vibetype_account;


--
-- Name: FUNCTION achievement_unlock(code uuid, alias text); Type: ACL; Schema: vibetype; Owner: ci
--

REVOKE ALL ON FUNCTION vibetype.achievement_unlock(code uuid, alias text) FROM PUBLIC;
GRANT ALL ON FUNCTION vibetype.achievement_unlock(code uuid, alias text) TO vibetype_account;


--
-- Name: FUNCTION attendance_claim_array(); Type: ACL; Schema: vibetype; Owner: ci
--

REVOKE ALL ON FUNCTION vibetype.attendance_claim_array() FROM PUBLIC;
GRANT ALL ON FUNCTION vibetype.attendance_claim_array() TO vibetype_account;
GRANT ALL ON FUNCTION vibetype.attendance_claim_array() TO vibetype_anonymous;


--
-- Name: FUNCTION attendance_guard(); Type: ACL; Schema: vibetype; Owner: ci
--

REVOKE ALL ON FUNCTION vibetype.attendance_guard() FROM PUBLIC;
GRANT ALL ON FUNCTION vibetype.attendance_guard() TO vibetype_anonymous;
GRANT ALL ON FUNCTION vibetype.attendance_guard() TO vibetype_account;


--
-- Name: FUNCTION attendance_guest(attendance_id uuid); Type: ACL; Schema: vibetype; Owner: ci
--

REVOKE ALL ON FUNCTION vibetype.attendance_guest(attendance_id uuid) FROM PUBLIC;
GRANT ALL ON FUNCTION vibetype.attendance_guest(attendance_id uuid) TO vibetype_account;
GRANT ALL ON FUNCTION vibetype.attendance_guest(attendance_id uuid) TO vibetype_anonymous;


--
-- Name: TABLE contact; Type: ACL; Schema: vibetype; Owner: ci
--

GRANT SELECT ON TABLE vibetype.contact TO vibetype_anonymous;
GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE vibetype.contact TO vibetype_account;
GRANT SELECT ON TABLE vibetype.contact TO reccoom;


--
-- Name: FUNCTION contact_merge(contact_id uuid, contact_id_merged uuid, contact vibetype.contact); Type: ACL; Schema: vibetype; Owner: ci
--

REVOKE ALL ON FUNCTION vibetype.contact_merge(contact_id uuid, contact_id_merged uuid, contact vibetype.contact) FROM PUBLIC;
GRANT ALL ON FUNCTION vibetype.contact_merge(contact_id uuid, contact_id_merged uuid, contact vibetype.contact) TO vibetype_account;


--
-- Name: TABLE contact_group_member; Type: ACL; Schema: vibetype; Owner: ci
--

GRANT SELECT,DELETE ON TABLE vibetype.contact_group_member TO vibetype_account;


--
-- Name: COLUMN contact_group_member.contact_group_id; Type: ACL; Schema: vibetype; Owner: ci
--

GRANT INSERT(contact_group_id) ON TABLE vibetype.contact_group_member TO vibetype_account;


--
-- Name: COLUMN contact_group_member.contact_id; Type: ACL; Schema: vibetype; Owner: ci
--

GRANT INSERT(contact_id) ON TABLE vibetype.contact_group_member TO vibetype_account;


--
-- Name: FUNCTION create_contact_group_members(contact_group_ids uuid[], contact_ids uuid[]); Type: ACL; Schema: vibetype; Owner: ci
--

REVOKE ALL ON FUNCTION vibetype.create_contact_group_members(contact_group_ids uuid[], contact_ids uuid[]) FROM PUBLIC;
GRANT ALL ON FUNCTION vibetype.create_contact_group_members(contact_group_ids uuid[], contact_ids uuid[]) TO vibetype_account;


--
-- Name: TABLE contact_group; Type: ACL; Schema: vibetype; Owner: ci
--

GRANT SELECT,DELETE ON TABLE vibetype.contact_group TO vibetype_account;


--
-- Name: COLUMN contact_group.name; Type: ACL; Schema: vibetype; Owner: ci
--

GRANT INSERT(name),UPDATE(name) ON TABLE vibetype.contact_group TO vibetype_account;


--
-- Name: COLUMN contact_group.created_by; Type: ACL; Schema: vibetype; Owner: ci
--

GRANT INSERT(created_by) ON TABLE vibetype.contact_group TO vibetype_account;


--
-- Name: FUNCTION create_contact_groups(names text[]); Type: ACL; Schema: vibetype; Owner: ci
--

REVOKE ALL ON FUNCTION vibetype.create_contact_groups(names text[]) FROM PUBLIC;
GRANT ALL ON FUNCTION vibetype.create_contact_groups(names text[]) TO vibetype_account;


--
-- Name: FUNCTION create_contacts(contacts vibetype.contact[]); Type: ACL; Schema: vibetype; Owner: ci
--

REVOKE ALL ON FUNCTION vibetype.create_contacts(contacts vibetype.contact[]) FROM PUBLIC;
GRANT ALL ON FUNCTION vibetype.create_contacts(contacts vibetype.contact[]) TO vibetype_account;


--
-- Name: TABLE guest; Type: ACL; Schema: vibetype; Owner: ci
--

GRANT SELECT,DELETE ON TABLE vibetype.guest TO vibetype_account;
GRANT SELECT ON TABLE vibetype.guest TO vibetype_anonymous;
GRANT SELECT ON TABLE vibetype.guest TO reccoom;


--
-- Name: COLUMN guest.id; Type: ACL; Schema: vibetype; Owner: ci
--

GRANT INSERT(id) ON TABLE vibetype.guest TO vibetype_account;


--
-- Name: COLUMN guest.contact_id; Type: ACL; Schema: vibetype; Owner: ci
--

GRANT INSERT(contact_id) ON TABLE vibetype.guest TO vibetype_account;


--
-- Name: COLUMN guest.event_id; Type: ACL; Schema: vibetype; Owner: ci
--

GRANT INSERT(event_id) ON TABLE vibetype.guest TO vibetype_account;


--
-- Name: COLUMN guest.feedback; Type: ACL; Schema: vibetype; Owner: ci
--

GRANT INSERT(feedback),UPDATE(feedback) ON TABLE vibetype.guest TO vibetype_account;
GRANT UPDATE(feedback) ON TABLE vibetype.guest TO vibetype_anonymous;


--
-- Name: COLUMN guest.feedback_override; Type: ACL; Schema: vibetype; Owner: ci
--

GRANT INSERT(feedback_override),UPDATE(feedback_override) ON TABLE vibetype.guest TO vibetype_account;


--
-- Name: COLUMN guest.feedback_reason; Type: ACL; Schema: vibetype; Owner: ci
--

GRANT INSERT(feedback_reason),UPDATE(feedback_reason) ON TABLE vibetype.guest TO vibetype_account;
GRANT UPDATE(feedback_reason) ON TABLE vibetype.guest TO vibetype_anonymous;


--
-- Name: COLUMN guest.companion_count; Type: ACL; Schema: vibetype; Owner: ci
--

GRANT UPDATE(companion_count) ON TABLE vibetype.guest TO vibetype_account;
GRANT UPDATE(companion_count) ON TABLE vibetype.guest TO vibetype_anonymous;


--
-- Name: COLUMN guest.companion_count_requested; Type: ACL; Schema: vibetype; Owner: ci
--

GRANT UPDATE(companion_count_requested) ON TABLE vibetype.guest TO vibetype_account;
GRANT UPDATE(companion_count_requested) ON TABLE vibetype.guest TO vibetype_anonymous;


--
-- Name: COLUMN guest.created_at; Type: ACL; Schema: vibetype; Owner: ci
--

GRANT INSERT(created_at) ON TABLE vibetype.guest TO vibetype_account;


--
-- Name: COLUMN guest.updated_at; Type: ACL; Schema: vibetype; Owner: ci
--

GRANT INSERT(updated_at) ON TABLE vibetype.guest TO vibetype_account;


--
-- Name: COLUMN guest.updated_by; Type: ACL; Schema: vibetype; Owner: ci
--

GRANT INSERT(updated_by) ON TABLE vibetype.guest TO vibetype_account;


--
-- Name: COLUMN guest.invited_at; Type: ACL; Schema: vibetype; Owner: ci
--

GRANT UPDATE(invited_at) ON TABLE vibetype.guest TO vibetype_account;


--
-- Name: FUNCTION create_guests(event_id uuid, contact_ids uuid[]); Type: ACL; Schema: vibetype; Owner: ci
--

REVOKE ALL ON FUNCTION vibetype.create_guests(event_id uuid, contact_ids uuid[]) FROM PUBLIC;
GRANT ALL ON FUNCTION vibetype.create_guests(event_id uuid, contact_ids uuid[]) TO vibetype_account;


--
-- Name: TABLE event; Type: ACL; Schema: vibetype; Owner: ci
--

GRANT SELECT ON TABLE vibetype.event TO vibetype_anonymous;
GRANT SELECT,DELETE ON TABLE vibetype.event TO vibetype_account;
GRANT SELECT ON TABLE vibetype.event TO reccoom;


--
-- Name: COLUMN event.id; Type: ACL; Schema: vibetype; Owner: ci
--

GRANT INSERT(id),UPDATE(id) ON TABLE vibetype.event TO vibetype_account;


--
-- Name: COLUMN event.address_id; Type: ACL; Schema: vibetype; Owner: ci
--

GRANT INSERT(address_id),UPDATE(address_id) ON TABLE vibetype.event TO vibetype_account;


--
-- Name: COLUMN event.description; Type: ACL; Schema: vibetype; Owner: ci
--

GRANT INSERT(description),UPDATE(description) ON TABLE vibetype.event TO vibetype_account;


--
-- Name: COLUMN event."end"; Type: ACL; Schema: vibetype; Owner: ci
--

GRANT INSERT("end"),UPDATE("end") ON TABLE vibetype.event TO vibetype_account;


--
-- Name: COLUMN event.feedback_deadline; Type: ACL; Schema: vibetype; Owner: ci
--

GRANT INSERT(feedback_deadline),UPDATE(feedback_deadline) ON TABLE vibetype.event TO vibetype_account;


--
-- Name: COLUMN event.guest_count_maximum; Type: ACL; Schema: vibetype; Owner: ci
--

GRANT INSERT(guest_count_maximum),UPDATE(guest_count_maximum) ON TABLE vibetype.event TO vibetype_account;


--
-- Name: COLUMN event.invitation_text; Type: ACL; Schema: vibetype; Owner: ci
--

GRANT INSERT(invitation_text),UPDATE(invitation_text) ON TABLE vibetype.event TO vibetype_account;


--
-- Name: COLUMN event.is_archived; Type: ACL; Schema: vibetype; Owner: ci
--

GRANT INSERT(is_archived),UPDATE(is_archived) ON TABLE vibetype.event TO vibetype_account;


--
-- Name: COLUMN event.is_in_person; Type: ACL; Schema: vibetype; Owner: ci
--

GRANT INSERT(is_in_person),UPDATE(is_in_person) ON TABLE vibetype.event TO vibetype_account;


--
-- Name: COLUMN event.is_remote; Type: ACL; Schema: vibetype; Owner: ci
--

GRANT INSERT(is_remote),UPDATE(is_remote) ON TABLE vibetype.event TO vibetype_account;


--
-- Name: COLUMN event.language; Type: ACL; Schema: vibetype; Owner: ci
--

GRANT INSERT(language),UPDATE(language) ON TABLE vibetype.event TO vibetype_account;


--
-- Name: COLUMN event.name; Type: ACL; Schema: vibetype; Owner: ci
--

GRANT INSERT(name),UPDATE(name) ON TABLE vibetype.event TO vibetype_account;


--
-- Name: COLUMN event.published_at; Type: ACL; Schema: vibetype; Owner: ci
--

GRANT INSERT(published_at),UPDATE(published_at) ON TABLE vibetype.event TO vibetype_account;


--
-- Name: COLUMN event.slug; Type: ACL; Schema: vibetype; Owner: ci
--

GRANT INSERT(slug),UPDATE(slug) ON TABLE vibetype.event TO vibetype_account;


--
-- Name: COLUMN event.start; Type: ACL; Schema: vibetype; Owner: ci
--

GRANT INSERT(start),UPDATE(start) ON TABLE vibetype.event TO vibetype_account;


--
-- Name: COLUMN event.time_zone; Type: ACL; Schema: vibetype; Owner: ci
--

GRANT INSERT(time_zone),UPDATE(time_zone) ON TABLE vibetype.event TO vibetype_account;


--
-- Name: COLUMN event.url; Type: ACL; Schema: vibetype; Owner: ci
--

GRANT INSERT(url),UPDATE(url) ON TABLE vibetype.event TO vibetype_account;


--
-- Name: COLUMN event.visibility; Type: ACL; Schema: vibetype; Owner: ci
--

GRANT INSERT(visibility),UPDATE(visibility) ON TABLE vibetype.event TO vibetype_account;


--
-- Name: COLUMN event.created_at; Type: ACL; Schema: vibetype; Owner: ci
--

GRANT INSERT(created_at),UPDATE(created_at) ON TABLE vibetype.event TO vibetype_account;


--
-- Name: COLUMN event.created_by; Type: ACL; Schema: vibetype; Owner: ci
--

GRANT INSERT(created_by),UPDATE(created_by) ON TABLE vibetype.event TO vibetype_account;


--
-- Name: FUNCTION event_by_attendance_id(attendance_id uuid); Type: ACL; Schema: vibetype; Owner: ci
--

REVOKE ALL ON FUNCTION vibetype.event_by_attendance_id(attendance_id uuid) FROM PUBLIC;
GRANT ALL ON FUNCTION vibetype.event_by_attendance_id(attendance_id uuid) TO vibetype_account;
GRANT ALL ON FUNCTION vibetype.event_by_attendance_id(attendance_id uuid) TO vibetype_anonymous;


--
-- Name: FUNCTION event_by_invitation_link(invitation_link_id uuid); Type: ACL; Schema: vibetype; Owner: ci
--

REVOKE ALL ON FUNCTION vibetype.event_by_invitation_link(invitation_link_id uuid) FROM PUBLIC;
GRANT ALL ON FUNCTION vibetype.event_by_invitation_link(invitation_link_id uuid) TO vibetype_account;
GRANT ALL ON FUNCTION vibetype.event_by_invitation_link(invitation_link_id uuid) TO vibetype_anonymous;


--
-- Name: FUNCTION event_delete(id uuid, password text); Type: ACL; Schema: vibetype; Owner: ci
--

REVOKE ALL ON FUNCTION vibetype.event_delete(id uuid, password text) FROM PUBLIC;
GRANT ALL ON FUNCTION vibetype.event_delete(id uuid, password text) TO vibetype_account;


--
-- Name: FUNCTION event_guest_count_maximum(event_id uuid); Type: ACL; Schema: vibetype; Owner: ci
--

REVOKE ALL ON FUNCTION vibetype.event_guest_count_maximum(event_id uuid) FROM PUBLIC;
GRANT ALL ON FUNCTION vibetype.event_guest_count_maximum(event_id uuid) TO vibetype_account;
GRANT ALL ON FUNCTION vibetype.event_guest_count_maximum(event_id uuid) TO vibetype_anonymous;


--
-- Name: FUNCTION event_invitation_link_redeem(invitation_link_id uuid, email_address text, first_name text); Type: ACL; Schema: vibetype; Owner: ci
--

REVOKE ALL ON FUNCTION vibetype.event_invitation_link_redeem(invitation_link_id uuid, email_address text, first_name text) FROM PUBLIC;
GRANT ALL ON FUNCTION vibetype.event_invitation_link_redeem(invitation_link_id uuid, email_address text, first_name text) TO vibetype_account;
GRANT ALL ON FUNCTION vibetype.event_invitation_link_redeem(invitation_link_id uuid, email_address text, first_name text) TO vibetype_anonymous;


--
-- Name: FUNCTION event_nearby(latitude double precision, longitude double precision, radius double precision, include_ended boolean); Type: ACL; Schema: vibetype; Owner: ci
--

REVOKE ALL ON FUNCTION vibetype.event_nearby(latitude double precision, longitude double precision, radius double precision, include_ended boolean) FROM PUBLIC;
GRANT ALL ON FUNCTION vibetype.event_nearby(latitude double precision, longitude double precision, radius double precision, include_ended boolean) TO vibetype_account;
GRANT ALL ON FUNCTION vibetype.event_nearby(latitude double precision, longitude double precision, radius double precision, include_ended boolean) TO vibetype_anonymous;


--
-- Name: FUNCTION event_nearby_match(latitude double precision, longitude double precision, radius double precision); Type: ACL; Schema: vibetype; Owner: ci
--

REVOKE ALL ON FUNCTION vibetype.event_nearby_match(latitude double precision, longitude double precision, radius double precision) FROM PUBLIC;
GRANT ALL ON FUNCTION vibetype.event_nearby_match(latitude double precision, longitude double precision, radius double precision) TO vibetype_account;
GRANT ALL ON FUNCTION vibetype.event_nearby_match(latitude double precision, longitude double precision, radius double precision) TO vibetype_anonymous;


--
-- Name: FUNCTION event_search(query text, include_ended boolean); Type: ACL; Schema: vibetype; Owner: ci
--

REVOKE ALL ON FUNCTION vibetype.event_search(query text, include_ended boolean) FROM PUBLIC;
GRANT ALL ON FUNCTION vibetype.event_search(query text, include_ended boolean) TO vibetype_account;
GRANT ALL ON FUNCTION vibetype.event_search(query text, include_ended boolean) TO vibetype_anonymous;


--
-- Name: FUNCTION event_search_match(query text); Type: ACL; Schema: vibetype; Owner: ci
--

REVOKE ALL ON FUNCTION vibetype.event_search_match(query text) FROM PUBLIC;
GRANT ALL ON FUNCTION vibetype.event_search_match(query text) TO vibetype_account;
GRANT ALL ON FUNCTION vibetype.event_search_match(query text) TO vibetype_anonymous;


--
-- Name: FUNCTION event_search_rank(query text); Type: ACL; Schema: vibetype; Owner: ci
--

REVOKE ALL ON FUNCTION vibetype.event_search_rank(query text) FROM PUBLIC;
GRANT ALL ON FUNCTION vibetype.event_search_rank(query text) TO vibetype_account;


--
-- Name: FUNCTION friendship_request(account_id uuid); Type: ACL; Schema: vibetype; Owner: ci
--

REVOKE ALL ON FUNCTION vibetype.friendship_request(account_id uuid) FROM PUBLIC;
GRANT ALL ON FUNCTION vibetype.friendship_request(account_id uuid) TO vibetype_account;


--
-- Name: FUNCTION friendship_request_by_attendance(attendance_id uuid); Type: ACL; Schema: vibetype; Owner: ci
--

REVOKE ALL ON FUNCTION vibetype.friendship_request_by_attendance(attendance_id uuid) FROM PUBLIC;
GRANT ALL ON FUNCTION vibetype.friendship_request_by_attendance(attendance_id uuid) TO vibetype_account;


--
-- Name: FUNCTION friendship_status_by_attendance(attendance_id uuid); Type: ACL; Schema: vibetype; Owner: ci
--

REVOKE ALL ON FUNCTION vibetype.friendship_status_by_attendance(attendance_id uuid) FROM PUBLIC;
GRANT ALL ON FUNCTION vibetype.friendship_status_by_attendance(attendance_id uuid) TO vibetype_account;


--
-- Name: FUNCTION guest_claim_array(); Type: ACL; Schema: vibetype; Owner: ci
--

REVOKE ALL ON FUNCTION vibetype.guest_claim_array() FROM PUBLIC;
GRANT ALL ON FUNCTION vibetype.guest_claim_array() TO vibetype_account;
GRANT ALL ON FUNCTION vibetype.guest_claim_array() TO vibetype_anonymous;


--
-- Name: FUNCTION guest_contact_ids(); Type: ACL; Schema: vibetype; Owner: ci
--

REVOKE ALL ON FUNCTION vibetype.guest_contact_ids() FROM PUBLIC;
GRANT ALL ON FUNCTION vibetype.guest_contact_ids() TO vibetype_account;
GRANT ALL ON FUNCTION vibetype.guest_contact_ids() TO vibetype_anonymous;


--
-- Name: FUNCTION guest_count(event_id uuid); Type: ACL; Schema: vibetype; Owner: ci
--

REVOKE ALL ON FUNCTION vibetype.guest_count(event_id uuid) FROM PUBLIC;
GRANT ALL ON FUNCTION vibetype.guest_count(event_id uuid) TO vibetype_account;
GRANT ALL ON FUNCTION vibetype.guest_count(event_id uuid) TO vibetype_anonymous;


--
-- Name: FUNCTION invite(guest_id uuid, language text); Type: ACL; Schema: vibetype; Owner: ci
--

REVOKE ALL ON FUNCTION vibetype.invite(guest_id uuid, language text) FROM PUBLIC;


--
-- Name: FUNCTION invoker_account_id(); Type: ACL; Schema: vibetype; Owner: ci
--

REVOKE ALL ON FUNCTION vibetype.invoker_account_id() FROM PUBLIC;
GRANT ALL ON FUNCTION vibetype.invoker_account_id() TO vibetype_account;
GRANT ALL ON FUNCTION vibetype.invoker_account_id() TO vibetype_anonymous;
GRANT ALL ON FUNCTION vibetype.invoker_account_id() TO vibetype;


--
-- Name: FUNCTION jwt_create(username text, password text); Type: ACL; Schema: vibetype; Owner: ci
--

REVOKE ALL ON FUNCTION vibetype.jwt_create(username text, password text) FROM PUBLIC;
GRANT ALL ON FUNCTION vibetype.jwt_create(username text, password text) TO vibetype_account;
GRANT ALL ON FUNCTION vibetype.jwt_create(username text, password text) TO vibetype_anonymous;


--
-- Name: FUNCTION jwt_update(jwt_id uuid); Type: ACL; Schema: vibetype; Owner: ci
--

REVOKE ALL ON FUNCTION vibetype.jwt_update(jwt_id uuid) FROM PUBLIC;
GRANT ALL ON FUNCTION vibetype.jwt_update(jwt_id uuid) TO vibetype_account;
GRANT ALL ON FUNCTION vibetype.jwt_update(jwt_id uuid) TO vibetype_anonymous;


--
-- Name: FUNCTION jwt_update_attendance_add(attendance_id uuid); Type: ACL; Schema: vibetype; Owner: ci
--

REVOKE ALL ON FUNCTION vibetype.jwt_update_attendance_add(attendance_id uuid) FROM PUBLIC;
GRANT ALL ON FUNCTION vibetype.jwt_update_attendance_add(attendance_id uuid) TO vibetype_account;
GRANT ALL ON FUNCTION vibetype.jwt_update_attendance_add(attendance_id uuid) TO vibetype_anonymous;


--
-- Name: FUNCTION jwt_update_guest_add(guest_id uuid); Type: ACL; Schema: vibetype; Owner: ci
--

REVOKE ALL ON FUNCTION vibetype.jwt_update_guest_add(guest_id uuid) FROM PUBLIC;
GRANT ALL ON FUNCTION vibetype.jwt_update_guest_add(guest_id uuid) TO vibetype_account;
GRANT ALL ON FUNCTION vibetype.jwt_update_guest_add(guest_id uuid) TO vibetype_anonymous;


--
-- Name: FUNCTION jwt_update_guest_remove(guest_id uuid); Type: ACL; Schema: vibetype; Owner: ci
--

REVOKE ALL ON FUNCTION vibetype.jwt_update_guest_remove(guest_id uuid) FROM PUBLIC;
GRANT ALL ON FUNCTION vibetype.jwt_update_guest_remove(guest_id uuid) TO vibetype_account;
GRANT ALL ON FUNCTION vibetype.jwt_update_guest_remove(guest_id uuid) TO vibetype_anonymous;


--
-- Name: FUNCTION language_iso_full_text_search(language vibetype.language); Type: ACL; Schema: vibetype; Owner: ci
--

REVOKE ALL ON FUNCTION vibetype.language_iso_full_text_search(language vibetype.language) FROM PUBLIC;
GRANT ALL ON FUNCTION vibetype.language_iso_full_text_search(language vibetype.language) TO vibetype_anonymous;
GRANT ALL ON FUNCTION vibetype.language_iso_full_text_search(language vibetype.language) TO vibetype_account;


--
-- Name: FUNCTION legal_term_change(); Type: ACL; Schema: vibetype; Owner: ci
--

REVOKE ALL ON FUNCTION vibetype.legal_term_change() FROM PUBLIC;


--
-- Name: FUNCTION notification_acknowledge(id uuid, is_acknowledged boolean); Type: ACL; Schema: vibetype; Owner: ci
--

REVOKE ALL ON FUNCTION vibetype.notification_acknowledge(id uuid, is_acknowledged boolean) FROM PUBLIC;
GRANT ALL ON FUNCTION vibetype.notification_acknowledge(id uuid, is_acknowledged boolean) TO vibetype_anonymous;
GRANT ALL ON FUNCTION vibetype.notification_acknowledge(id uuid, is_acknowledged boolean) TO vibetype;


--
-- Name: FUNCTION profile_picture_set(upload_id uuid); Type: ACL; Schema: vibetype; Owner: ci
--

REVOKE ALL ON FUNCTION vibetype.profile_picture_set(upload_id uuid) FROM PUBLIC;
GRANT ALL ON FUNCTION vibetype.profile_picture_set(upload_id uuid) TO vibetype_account;


--
-- Name: FUNCTION trigger_contact_check_time_zone(); Type: ACL; Schema: vibetype; Owner: ci
--

REVOKE ALL ON FUNCTION vibetype.trigger_contact_check_time_zone() FROM PUBLIC;
GRANT ALL ON FUNCTION vibetype.trigger_contact_check_time_zone() TO vibetype_account;


--
-- Name: FUNCTION trigger_contact_update_account_id(); Type: ACL; Schema: vibetype; Owner: ci
--

REVOKE ALL ON FUNCTION vibetype.trigger_contact_update_account_id() FROM PUBLIC;
GRANT ALL ON FUNCTION vibetype.trigger_contact_update_account_id() TO vibetype_account;


--
-- Name: FUNCTION trigger_device_update_fcm_token(); Type: ACL; Schema: vibetype; Owner: ci
--

REVOKE ALL ON FUNCTION vibetype.trigger_device_update_fcm_token() FROM PUBLIC;
GRANT ALL ON FUNCTION vibetype.trigger_device_update_fcm_token() TO vibetype_account;


--
-- Name: FUNCTION trigger_event_check_time_zone(); Type: ACL; Schema: vibetype; Owner: ci
--

REVOKE ALL ON FUNCTION vibetype.trigger_event_check_time_zone() FROM PUBLIC;


--
-- Name: FUNCTION trigger_event_published_at(); Type: ACL; Schema: vibetype; Owner: ci
--

REVOKE ALL ON FUNCTION vibetype.trigger_event_published_at() FROM PUBLIC;


--
-- Name: FUNCTION trigger_event_search_vector(); Type: ACL; Schema: vibetype; Owner: ci
--

REVOKE ALL ON FUNCTION vibetype.trigger_event_search_vector() FROM PUBLIC;
GRANT ALL ON FUNCTION vibetype.trigger_event_search_vector() TO vibetype_account;
GRANT ALL ON FUNCTION vibetype.trigger_event_search_vector() TO vibetype_anonymous;


--
-- Name: FUNCTION trigger_guest_update(); Type: ACL; Schema: vibetype; Owner: ci
--

REVOKE ALL ON FUNCTION vibetype.trigger_guest_update() FROM PUBLIC;
GRANT ALL ON FUNCTION vibetype.trigger_guest_update() TO vibetype_account;
GRANT ALL ON FUNCTION vibetype.trigger_guest_update() TO vibetype_anonymous;


--
-- Name: FUNCTION trigger_metadata_update(); Type: ACL; Schema: vibetype; Owner: ci
--

REVOKE ALL ON FUNCTION vibetype.trigger_metadata_update() FROM PUBLIC;
GRANT ALL ON FUNCTION vibetype.trigger_metadata_update() TO vibetype_account;


--
-- Name: FUNCTION trigger_upload_insert(); Type: ACL; Schema: vibetype; Owner: ci
--

REVOKE ALL ON FUNCTION vibetype.trigger_upload_insert() FROM PUBLIC;
GRANT ALL ON FUNCTION vibetype.trigger_upload_insert() TO vibetype_account;


--
-- Name: FUNCTION account_block_ids(); Type: ACL; Schema: vibetype_private; Owner: ci
--

REVOKE ALL ON FUNCTION vibetype_private.account_block_ids() FROM PUBLIC;
GRANT ALL ON FUNCTION vibetype_private.account_block_ids() TO vibetype_account;
GRANT ALL ON FUNCTION vibetype_private.account_block_ids() TO vibetype_anonymous;


--
-- Name: FUNCTION adjust_audit_log_id_seq(); Type: ACL; Schema: vibetype_private; Owner: ci
--

REVOKE ALL ON FUNCTION vibetype_private.adjust_audit_log_id_seq() FROM PUBLIC;


--
-- Name: FUNCTION contacts_blocked(); Type: ACL; Schema: vibetype_private; Owner: ci
--

REVOKE ALL ON FUNCTION vibetype_private.contacts_blocked() FROM PUBLIC;
GRANT ALL ON FUNCTION vibetype_private.contacts_blocked() TO vibetype_account;
GRANT ALL ON FUNCTION vibetype_private.contacts_blocked() TO vibetype_anonymous;


--
-- Name: FUNCTION contacts_referring_invoker(); Type: ACL; Schema: vibetype_private; Owner: ci
--

REVOKE ALL ON FUNCTION vibetype_private.contacts_referring_invoker() FROM PUBLIC;
GRANT ALL ON FUNCTION vibetype_private.contacts_referring_invoker() TO vibetype_account;
GRANT ALL ON FUNCTION vibetype_private.contacts_referring_invoker() TO vibetype_anonymous;


--
-- Name: FUNCTION events_invited(); Type: ACL; Schema: vibetype_private; Owner: ci
--

REVOKE ALL ON FUNCTION vibetype_private.events_invited() FROM PUBLIC;
GRANT ALL ON FUNCTION vibetype_private.events_invited() TO vibetype_account;
GRANT ALL ON FUNCTION vibetype_private.events_invited() TO vibetype_anonymous;


--
-- Name: FUNCTION events_organized(); Type: ACL; Schema: vibetype_private; Owner: ci
--

REVOKE ALL ON FUNCTION vibetype_private.events_organized() FROM PUBLIC;
GRANT ALL ON FUNCTION vibetype_private.events_organized() TO vibetype_account;
GRANT ALL ON FUNCTION vibetype_private.events_organized() TO vibetype_anonymous;


--
-- Name: FUNCTION events_with_claimed_attendance(); Type: ACL; Schema: vibetype_private; Owner: ci
--

REVOKE ALL ON FUNCTION vibetype_private.events_with_claimed_attendance() FROM PUBLIC;
GRANT ALL ON FUNCTION vibetype_private.events_with_claimed_attendance() TO vibetype_account;
GRANT ALL ON FUNCTION vibetype_private.events_with_claimed_attendance() TO vibetype_anonymous;


--
-- Name: FUNCTION guest_claim_contact_link(account_id uuid, guest_ids uuid[]); Type: ACL; Schema: vibetype_private; Owner: ci
--

REVOKE ALL ON FUNCTION vibetype_private.guest_claim_contact_link(account_id uuid, guest_ids uuid[]) FROM PUBLIC;


--
-- Name: FUNCTION rate_limit_assert(action text, key text, threshold integer, wait_base interval, wait_max interval); Type: ACL; Schema: vibetype_private; Owner: ci
--

REVOKE ALL ON FUNCTION vibetype_private.rate_limit_assert(action text, key text, threshold integer, wait_base interval, wait_max interval) FROM PUBLIC;


--
-- Name: FUNCTION rate_limit_clear(action text, key text); Type: ACL; Schema: vibetype_private; Owner: ci
--

REVOKE ALL ON FUNCTION vibetype_private.rate_limit_clear(action text, key text) FROM PUBLIC;


--
-- Name: FUNCTION rate_limit_hit(action text, key text); Type: ACL; Schema: vibetype_private; Owner: ci
--

REVOKE ALL ON FUNCTION vibetype_private.rate_limit_hit(action text, key text) FROM PUBLIC;


--
-- Name: FUNCTION rate_limit_key(identifier text); Type: ACL; Schema: vibetype_private; Owner: ci
--

REVOKE ALL ON FUNCTION vibetype_private.rate_limit_key(identifier text) FROM PUBLIC;


--
-- Name: FUNCTION trigger_account_email_address_verification_valid_until(); Type: ACL; Schema: vibetype_private; Owner: ci
--

REVOKE ALL ON FUNCTION vibetype_private.trigger_account_email_address_verification_valid_until() FROM PUBLIC;
GRANT ALL ON FUNCTION vibetype_private.trigger_account_email_address_verification_valid_until() TO vibetype_account;


--
-- Name: FUNCTION trigger_account_email_address_verified(); Type: ACL; Schema: vibetype_private; Owner: ci
--

REVOKE ALL ON FUNCTION vibetype_private.trigger_account_email_address_verified() FROM PUBLIC;


--
-- Name: FUNCTION trigger_account_password_reset_verification_valid_until(); Type: ACL; Schema: vibetype_private; Owner: ci
--

REVOKE ALL ON FUNCTION vibetype_private.trigger_account_password_reset_verification_valid_until() FROM PUBLIC;
GRANT ALL ON FUNCTION vibetype_private.trigger_account_password_reset_verification_valid_until() TO vibetype_account;


--
-- Name: FUNCTION trigger_audit_log(); Type: ACL; Schema: vibetype_private; Owner: ci
--

REVOKE ALL ON FUNCTION vibetype_private.trigger_audit_log() FROM PUBLIC;


--
-- Name: FUNCTION trigger_audit_log_create(schema_name text, table_name text); Type: ACL; Schema: vibetype_private; Owner: ci
--

REVOKE ALL ON FUNCTION vibetype_private.trigger_audit_log_create(schema_name text, table_name text) FROM PUBLIC;


--
-- Name: FUNCTION trigger_audit_log_create_multiple(); Type: ACL; Schema: vibetype_private; Owner: ci
--

REVOKE ALL ON FUNCTION vibetype_private.trigger_audit_log_create_multiple() FROM PUBLIC;


--
-- Name: FUNCTION trigger_audit_log_disable(schema_name text, table_name text); Type: ACL; Schema: vibetype_private; Owner: ci
--

REVOKE ALL ON FUNCTION vibetype_private.trigger_audit_log_disable(schema_name text, table_name text) FROM PUBLIC;


--
-- Name: FUNCTION trigger_audit_log_disable_multiple(); Type: ACL; Schema: vibetype_private; Owner: ci
--

REVOKE ALL ON FUNCTION vibetype_private.trigger_audit_log_disable_multiple() FROM PUBLIC;


--
-- Name: FUNCTION trigger_audit_log_drop(schema_name text, table_name text); Type: ACL; Schema: vibetype_private; Owner: ci
--

REVOKE ALL ON FUNCTION vibetype_private.trigger_audit_log_drop(schema_name text, table_name text) FROM PUBLIC;


--
-- Name: FUNCTION trigger_audit_log_drop_multiple(); Type: ACL; Schema: vibetype_private; Owner: ci
--

REVOKE ALL ON FUNCTION vibetype_private.trigger_audit_log_drop_multiple() FROM PUBLIC;


--
-- Name: FUNCTION trigger_audit_log_enable(schema_name text, table_name text); Type: ACL; Schema: vibetype_private; Owner: ci
--

REVOKE ALL ON FUNCTION vibetype_private.trigger_audit_log_enable(schema_name text, table_name text) FROM PUBLIC;


--
-- Name: FUNCTION trigger_audit_log_enable_multiple(); Type: ACL; Schema: vibetype_private; Owner: ci
--

REVOKE ALL ON FUNCTION vibetype_private.trigger_audit_log_enable_multiple() FROM PUBLIC;


--
-- Name: FUNCTION trigger_contact_friendship_pending_promote(); Type: ACL; Schema: vibetype_private; Owner: ci
--

REVOKE ALL ON FUNCTION vibetype_private.trigger_contact_friendship_pending_promote() FROM PUBLIC;


--
-- Name: FUNCTION trigger_friendship_notification(); Type: ACL; Schema: vibetype_private; Owner: ci
--

REVOKE ALL ON FUNCTION vibetype_private.trigger_friendship_notification() FROM PUBLIC;


--
-- Name: FUNCTION trigger_guest_count_delete(); Type: ACL; Schema: vibetype_private; Owner: ci
--

REVOKE ALL ON FUNCTION vibetype_private.trigger_guest_count_delete() FROM PUBLIC;


--
-- Name: FUNCTION trigger_guest_count_insert(); Type: ACL; Schema: vibetype_private; Owner: ci
--

REVOKE ALL ON FUNCTION vibetype_private.trigger_guest_count_insert() FROM PUBLIC;


--
-- Name: FUNCTION trigger_guest_count_update(); Type: ACL; Schema: vibetype_private; Owner: ci
--

REVOKE ALL ON FUNCTION vibetype_private.trigger_guest_count_update() FROM PUBLIC;


--
-- Name: FUNCTION trigger_guest_feedback_deadline(); Type: ACL; Schema: vibetype_private; Owner: ci
--

REVOKE ALL ON FUNCTION vibetype_private.trigger_guest_feedback_deadline() FROM PUBLIC;


--
-- Name: FUNCTION tsquery_prefix(ts_config regconfig, search_text text); Type: ACL; Schema: vibetype_private; Owner: ci
--

REVOKE ALL ON FUNCTION vibetype_private.tsquery_prefix(ts_config regconfig, search_text text) FROM PUBLIC;


--
-- Name: FUNCTION upload_is_own(upload_id uuid); Type: ACL; Schema: vibetype_private; Owner: ci
--

REVOKE ALL ON FUNCTION vibetype_private.upload_is_own(upload_id uuid) FROM PUBLIC;
GRANT ALL ON FUNCTION vibetype_private.upload_is_own(upload_id uuid) TO vibetype_account;


--
-- Name: TABLE account_block; Type: ACL; Schema: vibetype; Owner: ci
--

GRANT SELECT,INSERT,DELETE ON TABLE vibetype.account_block TO vibetype_account;
GRANT SELECT ON TABLE vibetype.account_block TO vibetype_anonymous;
GRANT SELECT ON TABLE vibetype.account_block TO reccoom;


--
-- Name: TABLE account_social_network; Type: ACL; Schema: vibetype; Owner: ci
--

GRANT SELECT ON TABLE vibetype.account_social_network TO vibetype_anonymous;
GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE vibetype.account_social_network TO vibetype_account;


--
-- Name: TABLE achievement; Type: ACL; Schema: vibetype; Owner: ci
--

GRANT SELECT,DELETE ON TABLE vibetype.achievement TO vibetype_account;
GRANT SELECT ON TABLE vibetype.achievement TO vibetype_anonymous;


--
-- Name: COLUMN achievement.account_id; Type: ACL; Schema: vibetype; Owner: ci
--

GRANT INSERT(account_id) ON TABLE vibetype.achievement TO vibetype_account;


--
-- Name: COLUMN achievement.achievement; Type: ACL; Schema: vibetype; Owner: ci
--

GRANT INSERT(achievement) ON TABLE vibetype.achievement TO vibetype_account;


--
-- Name: TABLE address; Type: ACL; Schema: vibetype; Owner: ci
--

GRANT SELECT ON TABLE vibetype.address TO vibetype_anonymous;
GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE vibetype.address TO vibetype_account;
GRANT SELECT ON TABLE vibetype.address TO reccoom;


--
-- Name: TABLE app; Type: ACL; Schema: vibetype; Owner: ci
--

GRANT SELECT ON TABLE vibetype.app TO vibetype_account;
GRANT SELECT ON TABLE vibetype.app TO vibetype_anonymous;


--
-- Name: TABLE attendance; Type: ACL; Schema: vibetype; Owner: ci
--

GRANT SELECT,INSERT ON TABLE vibetype.attendance TO vibetype_account;
GRANT SELECT ON TABLE vibetype.attendance TO vibetype_anonymous;


--
-- Name: COLUMN attendance.checked_out; Type: ACL; Schema: vibetype; Owner: ci
--

GRANT UPDATE(checked_out) ON TABLE vibetype.attendance TO vibetype_account;
GRANT UPDATE(checked_out) ON TABLE vibetype.attendance TO vibetype_anonymous;


--
-- Name: COLUMN attendance.tag_serial_number; Type: ACL; Schema: vibetype; Owner: ci
--

GRANT UPDATE(tag_serial_number) ON TABLE vibetype.attendance TO vibetype_account;


--
-- Name: TABLE device; Type: ACL; Schema: vibetype; Owner: ci
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE vibetype.device TO vibetype_account;
GRANT SELECT ON TABLE vibetype.device TO vibetype;


--
-- Name: TABLE event_app; Type: ACL; Schema: vibetype; Owner: ci
--

GRANT SELECT ON TABLE vibetype.event_app TO vibetype_anonymous;
GRANT SELECT ON TABLE vibetype.event_app TO vibetype_account;


--
-- Name: TABLE event_category; Type: ACL; Schema: vibetype; Owner: ci
--

GRANT SELECT ON TABLE vibetype.event_category TO vibetype_anonymous;
GRANT SELECT ON TABLE vibetype.event_category TO vibetype_account;
GRANT SELECT ON TABLE vibetype.event_category TO reccoom;


--
-- Name: TABLE event_category_mapping; Type: ACL; Schema: vibetype; Owner: ci
--

GRANT SELECT ON TABLE vibetype.event_category_mapping TO vibetype_anonymous;
GRANT SELECT,INSERT,DELETE ON TABLE vibetype.event_category_mapping TO vibetype_account;
GRANT SELECT ON TABLE vibetype.event_category_mapping TO reccoom;


--
-- Name: TABLE event_favorite; Type: ACL; Schema: vibetype; Owner: ci
--

GRANT SELECT ON TABLE vibetype.event_favorite TO vibetype_anonymous;
GRANT SELECT,INSERT,DELETE ON TABLE vibetype.event_favorite TO vibetype_account;


--
-- Name: TABLE event_format; Type: ACL; Schema: vibetype; Owner: ci
--

GRANT SELECT ON TABLE vibetype.event_format TO vibetype_anonymous;
GRANT SELECT ON TABLE vibetype.event_format TO vibetype_account;
GRANT SELECT ON TABLE vibetype.event_format TO reccoom;


--
-- Name: TABLE event_format_mapping; Type: ACL; Schema: vibetype; Owner: ci
--

GRANT SELECT ON TABLE vibetype.event_format_mapping TO vibetype_anonymous;
GRANT SELECT,INSERT,DELETE ON TABLE vibetype.event_format_mapping TO vibetype_account;
GRANT SELECT ON TABLE vibetype.event_format_mapping TO reccoom;


--
-- Name: TABLE event_invitation_link; Type: ACL; Schema: vibetype; Owner: ci
--

GRANT SELECT,DELETE ON TABLE vibetype.event_invitation_link TO vibetype_account;


--
-- Name: COLUMN event_invitation_link.event_id; Type: ACL; Schema: vibetype; Owner: ci
--

GRANT INSERT(event_id) ON TABLE vibetype.event_invitation_link TO vibetype_account;


--
-- Name: TABLE event_recommendation; Type: ACL; Schema: vibetype; Owner: ci
--

GRANT SELECT ON TABLE vibetype.event_recommendation TO vibetype_account;


--
-- Name: TABLE event_upload; Type: ACL; Schema: vibetype; Owner: ci
--

GRANT SELECT ON TABLE vibetype.event_upload TO vibetype_anonymous;
GRANT SELECT,INSERT,DELETE ON TABLE vibetype.event_upload TO vibetype_account;


--
-- Name: TABLE friendship; Type: ACL; Schema: vibetype; Owner: ci
--

GRANT SELECT,DELETE ON TABLE vibetype.friendship TO vibetype_account;


--
-- Name: COLUMN friendship.a_account_id; Type: ACL; Schema: vibetype; Owner: ci
--

GRANT INSERT(a_account_id) ON TABLE vibetype.friendship TO vibetype_account;


--
-- Name: COLUMN friendship.b_account_id; Type: ACL; Schema: vibetype; Owner: ci
--

GRANT INSERT(b_account_id) ON TABLE vibetype.friendship TO vibetype_account;


--
-- Name: COLUMN friendship.status; Type: ACL; Schema: vibetype; Owner: ci
--

GRANT UPDATE(status) ON TABLE vibetype.friendship TO vibetype_account;


--
-- Name: COLUMN friendship.created_by; Type: ACL; Schema: vibetype; Owner: ci
--

GRANT INSERT(created_by) ON TABLE vibetype.friendship TO vibetype_account;


--
-- Name: TABLE legal_term; Type: ACL; Schema: vibetype; Owner: ci
--

GRANT SELECT ON TABLE vibetype.legal_term TO vibetype_account;
GRANT SELECT ON TABLE vibetype.legal_term TO vibetype_anonymous;


--
-- Name: TABLE legal_term_acceptance; Type: ACL; Schema: vibetype; Owner: ci
--

GRANT SELECT,INSERT ON TABLE vibetype.legal_term_acceptance TO vibetype_account;


--
-- Name: TABLE preference_event_category; Type: ACL; Schema: vibetype; Owner: ci
--

GRANT SELECT,INSERT,DELETE ON TABLE vibetype.preference_event_category TO vibetype_account;
GRANT SELECT ON TABLE vibetype.preference_event_category TO reccoom;


--
-- Name: TABLE preference_event_format; Type: ACL; Schema: vibetype; Owner: ci
--

GRANT SELECT,INSERT,DELETE ON TABLE vibetype.preference_event_format TO vibetype_account;
GRANT SELECT ON TABLE vibetype.preference_event_format TO reccoom;


--
-- Name: TABLE preference_event_location; Type: ACL; Schema: vibetype; Owner: ci
--

GRANT SELECT,INSERT,DELETE ON TABLE vibetype.preference_event_location TO vibetype_account;
GRANT SELECT ON TABLE vibetype.preference_event_location TO reccoom;


--
-- Name: TABLE preference_event_size; Type: ACL; Schema: vibetype; Owner: ci
--

GRANT SELECT,INSERT,DELETE ON TABLE vibetype.preference_event_size TO vibetype_account;


--
-- Name: TABLE profile_picture; Type: ACL; Schema: vibetype; Owner: ci
--

GRANT SELECT ON TABLE vibetype.profile_picture TO vibetype_anonymous;
GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE vibetype.profile_picture TO vibetype_account;
GRANT SELECT,DELETE ON TABLE vibetype.profile_picture TO vibetype;


--
-- Name: TABLE report; Type: ACL; Schema: vibetype; Owner: ci
--

GRANT SELECT,INSERT ON TABLE vibetype.report TO vibetype_account;


--
-- Name: TABLE upload; Type: ACL; Schema: vibetype; Owner: ci
--

GRANT SELECT ON TABLE vibetype.upload TO vibetype_anonymous;
GRANT SELECT,DELETE ON TABLE vibetype.upload TO vibetype_account;
GRANT SELECT,UPDATE ON TABLE vibetype.upload TO vibetype;


--
-- Name: COLUMN upload.name; Type: ACL; Schema: vibetype; Owner: ci
--

GRANT INSERT(name),UPDATE(name) ON TABLE vibetype.upload TO vibetype_account;


--
-- Name: COLUMN upload.size_byte; Type: ACL; Schema: vibetype; Owner: ci
--

GRANT INSERT(size_byte) ON TABLE vibetype.upload TO vibetype_account;


--
-- Name: COLUMN upload.created_by; Type: ACL; Schema: vibetype; Owner: ci
--

GRANT INSERT(created_by) ON TABLE vibetype.upload TO vibetype_account;


--
-- Name: COLUMN account.id; Type: ACL; Schema: vibetype_private; Owner: ci
--

GRANT SELECT(id) ON TABLE vibetype_private.account TO grafana;


--
-- Name: COLUMN account.birth_date; Type: ACL; Schema: vibetype_private; Owner: ci
--

GRANT SELECT(birth_date) ON TABLE vibetype_private.account TO grafana;


--
-- Name: COLUMN account.email_address; Type: ACL; Schema: vibetype_private; Owner: ci
--

GRANT SELECT(email_address) ON TABLE vibetype_private.account TO grafana;


--
-- Name: COLUMN account.email_address_verification_valid_until; Type: ACL; Schema: vibetype_private; Owner: ci
--

GRANT SELECT(email_address_verification_valid_until) ON TABLE vibetype_private.account TO grafana;


--
-- Name: COLUMN account.password_reset_verification_valid_until; Type: ACL; Schema: vibetype_private; Owner: ci
--

GRANT SELECT(password_reset_verification_valid_until) ON TABLE vibetype_private.account TO grafana;


--
-- Name: COLUMN account.upload_quota_bytes; Type: ACL; Schema: vibetype_private; Owner: ci
--

GRANT SELECT(upload_quota_bytes) ON TABLE vibetype_private.account TO grafana;


--
-- Name: COLUMN account.created_at; Type: ACL; Schema: vibetype_private; Owner: ci
--

GRANT SELECT(created_at) ON TABLE vibetype_private.account TO grafana;


--
-- Name: COLUMN account.last_activity; Type: ACL; Schema: vibetype_private; Owner: ci
--

GRANT SELECT(last_activity) ON TABLE vibetype_private.account TO grafana;


--
-- Name: TABLE achievement_code; Type: ACL; Schema: vibetype_private; Owner: ci
--

GRANT SELECT ON TABLE vibetype_private.achievement_code TO vibetype;


--
-- Name: TABLE email; Type: ACL; Schema: vibetype_private; Owner: ci
--

GRANT SELECT,INSERT,UPDATE ON TABLE vibetype_private.email TO vibetype;


--
-- Name: COLUMN notification.id; Type: ACL; Schema: vibetype_private; Owner: ci
--

GRANT SELECT(id) ON TABLE vibetype_private.notification TO grafana;


--
-- Name: COLUMN notification.channel; Type: ACL; Schema: vibetype_private; Owner: ci
--

GRANT SELECT(channel) ON TABLE vibetype_private.notification TO grafana;


--
-- Name: COLUMN notification.is_acknowledged; Type: ACL; Schema: vibetype_private; Owner: ci
--

GRANT SELECT(is_acknowledged) ON TABLE vibetype_private.notification TO grafana;


--
-- Name: COLUMN notification.created_at; Type: ACL; Schema: vibetype_private; Owner: ci
--

GRANT SELECT(created_at) ON TABLE vibetype_private.notification TO grafana;


--
-- Name: TABLE rate_limit; Type: ACL; Schema: vibetype_private; Owner: ci
--

GRANT SELECT ON TABLE vibetype_private.rate_limit TO grafana;


--
-- PostgreSQL database dump complete
--

\unrestrict restrictkey

