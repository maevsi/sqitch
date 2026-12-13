CREATE OR REPLACE FUNCTION vibetype_test.account_delete (
  _username TEXT
) RETURNS VOID AS $$
DECLARE
  _id UUID;
BEGIN
  SELECT id INTO _id FROM vibetype.account WHERE username = _username;

  IF _id IS NOT NULL THEN

    PERFORM vibetype_test.invoker_set(_id);

    DELETE FROM vibetype.event WHERE created_by = _id;

    PERFORM vibetype.account_delete('password');

    PERFORM vibetype_test.invoker_set_previous();
  END IF;
END $$ LANGUAGE plpgsql;

GRANT EXECUTE ON FUNCTION vibetype_test.account_delete(TEXT) TO vibetype_account;


CREATE OR REPLACE FUNCTION vibetype_test.account_password_reset_verification_get(_email_address TEXT)
RETURNS UUID
    LANGUAGE sql STABLE STRICT SECURITY DEFINER
    AS $$
  SELECT password_reset_verification
  FROM vibetype_private.account
  WHERE email_address = _email_address;
$$;

GRANT EXECUTE ON FUNCTION vibetype_test.account_password_reset_verification_get(TEXT) TO vibetype_account;


CREATE OR REPLACE FUNCTION vibetype_test.account_email_address_set(_username TEXT, _email_address TEXT)
RETURNS VOID
    LANGUAGE sql STRICT SECURITY DEFINER
    SET search_path = pg_catalog, public, pg_temp
    AS $$
  UPDATE vibetype_private.account
  SET email_address = _email_address
  WHERE id = (SELECT id FROM vibetype.account WHERE username = _username);
$$;

GRANT EXECUTE ON FUNCTION vibetype_test.account_email_address_set(TEXT, TEXT) TO vibetype_account;


CREATE OR REPLACE FUNCTION vibetype_test.account_count_by_email_address_lower(_email_address TEXT)
RETURNS BIGINT
    LANGUAGE sql STABLE STRICT SECURITY DEFINER
    SET search_path = pg_catalog, public, pg_temp
    AS $$
  SELECT count(*)
  FROM vibetype_private.account
  WHERE lower(email_address) = lower(_email_address);
$$;

GRANT EXECUTE ON FUNCTION vibetype_test.account_count_by_email_address_lower(TEXT) TO vibetype_account;


CREATE OR REPLACE FUNCTION vibetype_test.notification_payload_latest(_channel TEXT)
RETURNS JSONB
    LANGUAGE sql STABLE STRICT SECURITY DEFINER
    SET search_path = pg_catalog, public, pg_temp
    AS $$
  SELECT payload::JSONB
  FROM vibetype_private.notification
  WHERE channel = _channel
  ORDER BY created_at DESC
  LIMIT 1;
$$;

GRANT EXECUTE ON FUNCTION vibetype_test.notification_payload_latest(TEXT) TO vibetype_account;


CREATE OR REPLACE FUNCTION vibetype_test.account_select_by_email_address(_email_address text)
RETURNS UUID
    LANGUAGE plpgsql STRICT SECURITY DEFINER
    AS $$
DECLARE
  _account_id UUID;
BEGIN
  SELECT id
  INTO _account_id
  FROM vibetype_private.account
  WHERE email_address = _email_address;

  RETURN _account_id;
END;
$$;

GRANT EXECUTE ON FUNCTION vibetype_test.account_select_by_email_address(TEXT) TO vibetype_account;


CREATE OR REPLACE FUNCTION vibetype_test.rate_limit_age(_age INTERVAL)
RETURNS VOID
    LANGUAGE sql STRICT SECURITY DEFINER
    SET search_path = pg_catalog, public, pg_temp
    AS $$
  UPDATE vibetype_private.rate_limit
  SET last_at = last_at - _age;
$$;

GRANT EXECUTE ON FUNCTION vibetype_test.rate_limit_age(INTERVAL) TO vibetype_account;


CREATE OR REPLACE FUNCTION vibetype_test.rate_limit_count(_action TEXT DEFAULT NULL, _key TEXT DEFAULT NULL)
RETURNS BIGINT
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path = pg_catalog, public, pg_temp
    AS $$
  SELECT coalesce(sum(count), 0)::BIGINT
  FROM vibetype_private.rate_limit
  WHERE (_action IS NULL OR action = _action)
    AND (_key IS NULL OR key = _key);
$$;

GRANT EXECUTE ON FUNCTION vibetype_test.rate_limit_count(TEXT, TEXT) TO vibetype_account;


CREATE OR REPLACE FUNCTION vibetype_test.rate_limit_function_executable(_role TEXT, _function TEXT)
RETURNS BOOLEAN
    LANGUAGE sql STABLE STRICT SECURITY DEFINER
    SET search_path = pg_catalog, public, pg_temp
    AS $$
  SELECT pg_catalog.has_function_privilege(_role, _function, 'EXECUTE');
$$;

GRANT EXECUTE ON FUNCTION vibetype_test.rate_limit_function_executable(TEXT, TEXT) TO vibetype_account;


CREATE OR REPLACE FUNCTION vibetype_test.rate_limit_insert(_action TEXT, _key TEXT, _count INTEGER, _last_at TIMESTAMPTZ)
RETURNS VOID
    LANGUAGE sql STRICT SECURITY DEFINER
    SET search_path = pg_catalog, public, pg_temp
    AS $$
  INSERT INTO vibetype_private.rate_limit (action, key, count, last_at) VALUES (_action, _key, _count, _last_at);
$$;

GRANT EXECUTE ON FUNCTION vibetype_test.rate_limit_insert(TEXT, TEXT, INTEGER, TIMESTAMPTZ) TO vibetype_account;


CREATE OR REPLACE FUNCTION vibetype_test.rate_limit_keys(_action TEXT DEFAULT NULL)
RETURNS TEXT[]
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path = pg_catalog, public, pg_temp
    AS $$
  SELECT coalesce(array_agg(key), ARRAY[]::TEXT[]) FROM vibetype_private.rate_limit WHERE _action IS NULL OR action = _action;
$$;

GRANT EXECUTE ON FUNCTION vibetype_test.rate_limit_keys(TEXT) TO vibetype_account;


CREATE OR REPLACE FUNCTION vibetype_test.account_test(
  _test_case TEXT,
  _invoker_account_id UUID,
  _account_id UUID,
  _assert_is_visible BOOLEAN
) RETURNS VOID
    LANGUAGE plpgsql STRICT SECURITY INVOKER
    AS $$
DECLARE
  _result BOOLEAN;
BEGIN
  PERFORM vibetype_test.invoker_set(_invoker_account_id);

  SELECT true INTO _result
  FROM vibetype.account
  WHERE id = _account_id;

  IF _result IS NULL AND _assert_is_visible THEN
    RAISE EXCEPTION '%: account % should be visible but is not.', _test_case, _account_id;
  END IF;

  IF _result AND NOT _assert_is_visible THEN
    RAISE EXCEPTION '%: account % is visible but should not.', _test_case, _account_id;
  END IF;

  PERFORM vibetype_test.invoker_set_previous();
END;
$$;

GRANT EXECUTE ON FUNCTION vibetype_test.account_test(TEXT, UUID, UUID, BOOLEAN) TO vibetype_account;


CREATE OR REPLACE FUNCTION vibetype_test.account_email_address_verification_expire(_account_id UUID)
RETURNS VOID
    LANGUAGE sql STRICT SECURITY DEFINER
    SET search_path = pg_catalog, public, pg_temp
    AS $$
  UPDATE vibetype_private.account
  SET email_address_verification_valid_until = CURRENT_TIMESTAMP - INTERVAL '1 second'
  WHERE id = _account_id;
$$;

GRANT EXECUTE ON FUNCTION vibetype_test.account_email_address_verification_expire(UUID) TO vibetype_account;


-- Reads past the `account_select` policy, which hides accounts with an unverified email address.
CREATE OR REPLACE FUNCTION vibetype_test.account_id_select_by_username(_username TEXT)
RETURNS UUID
    LANGUAGE sql STABLE STRICT SECURITY DEFINER
    SET search_path = pg_catalog, public, pg_temp
    AS $$
  SELECT id FROM vibetype.account WHERE username = _username;
$$;

GRANT EXECUTE ON FUNCTION vibetype_test.account_id_select_by_username(TEXT) TO vibetype_account;
