\echo test_app_access...

BEGIN;

-- An app token reads the guests, attendances and contacts of its installed events and of nothing else.
SAVEPOINT app_access_scope;
DO $$
DECLARE
  _account_id UUID;
  _app_id UUID;
  _app_other_id UUID;
  _app_without_id UUID;
  _attendance_1 UUID;
  _attendance_2 UUID;
  _attendance_3 UUID;
  _contact_1 UUID;
  _contact_2 UUID;
  _contact_3 UUID;
  _event_1 UUID;
  _event_2 UUID;
  _event_3 UUID;
  _guest_1 UUID;
  _guest_2 UUID;
  _guest_3 UUID;
  _jwt vibetype.jwt;
  _secret TEXT;
BEGIN
  _account_id := vibetype_test.account_registration_verified('organizer', 'organizer@example.com');

  -- The installed event is a private draft, so the app's access does not depend on what other roles see.
  _event_1 := vibetype_test.event_create(_account_id, 'Event 1', 'event-1', '2099-01-01 20:00', 'private');
  _event_2 := vibetype_test.event_create(_account_id, 'Event 2', 'event-2', '2099-01-02 20:00', 'public');
  _event_3 := vibetype_test.event_create(_account_id, 'Event 3', 'event-3', '2099-01-03 20:00', 'private');
  PERFORM vibetype_test.invoker_set(_account_id);
  UPDATE vibetype.event SET published_at = CURRENT_TIMESTAMP - INTERVAL '1 day' WHERE id = _event_2;
  PERFORM vibetype_test.invoker_set_previous();

  _contact_1 := vibetype_test.contact_create(_account_id, 'contact1@example.com');
  _contact_2 := vibetype_test.contact_create(_account_id, 'contact2@example.com');
  _contact_3 := vibetype_test.contact_create(_account_id, 'contact3@example.com');
  PERFORM vibetype_test.invoker_set(_account_id);
  UPDATE vibetype.contact SET first_name = 'First 1', last_name = 'Last 1', nickname = 'Nick 1' WHERE id = _contact_1;
  UPDATE vibetype.contact SET first_name = 'First 2', last_name = 'Last 2', nickname = 'Nick 2' WHERE id = _contact_2;
  UPDATE vibetype.contact SET first_name = 'First 3', last_name = 'Last 3', nickname = 'Nick 3' WHERE id = _contact_3;
  PERFORM vibetype_test.invoker_set_previous();

  _guest_1 := vibetype_test.guest_create(_account_id, _event_1, _contact_1);
  _guest_2 := vibetype_test.guest_create(_account_id, _event_2, _contact_2);
  _guest_3 := vibetype_test.guest_create(_account_id, _event_3, _contact_3);
  _attendance_1 := vibetype_test.attendance_create(_account_id, _guest_1);
  _attendance_2 := vibetype_test.attendance_create(_account_id, _guest_2);
  _attendance_3 := vibetype_test.attendance_create(_account_id, _guest_3);

  _app_id := vibetype_test.app_create(_account_id, 'App');
  _app_other_id := vibetype_test.app_create(_account_id, 'App other');
  _app_without_id := vibetype_test.app_create(_account_id, 'App without');
  PERFORM vibetype_test.app_install(_app_id, _event_1, _account_id);
  PERFORM vibetype_test.app_install(_app_other_id, _event_2, _account_id);

  PERFORM vibetype_test.invoker_set(_account_id);
  _secret := vibetype.app_secret_create(_app_id);
  PERFORM vibetype_test.invoker_set_previous();

  _jwt := vibetype.jwt_create_app(_app_id, _secret);

  PERFORM vibetype_test.invoker_set_app(_jwt.sub);

  IF (SELECT array_agg(id) FROM vibetype.event) IS DISTINCT FROM ARRAY[_event_1] THEN
    RAISE EXCEPTION 'Test failed: the app should read exactly its installed event';
  END IF;

  IF (SELECT array_agg(id) FROM vibetype.guest) IS DISTINCT FROM ARRAY[_guest_1] THEN
    RAISE EXCEPTION 'Test failed: the app should read exactly the guests of its installed event';
  END IF;

  IF (SELECT array_agg(id) FROM vibetype.attendance) IS DISTINCT FROM ARRAY[_attendance_1] THEN
    RAISE EXCEPTION 'Test failed: the app should read exactly the attendances of its installed event';
  END IF;

  IF (SELECT array_agg(id) FROM vibetype.contact) IS DISTINCT FROM ARRAY[_contact_1] THEN
    RAISE EXCEPTION 'Test failed: the app should read exactly the contacts of the guests of its installed event';
  END IF;

  IF NOT EXISTS (SELECT 1 FROM vibetype.event WHERE id = _event_1 AND name = 'Event 1' AND slug = 'event-1' AND start IS NOT NULL)
    OR NOT EXISTS (SELECT 1 FROM vibetype.guest WHERE id = _guest_1 AND event_id = _event_1 AND contact_id = _contact_1)
    OR NOT EXISTS (SELECT 1 FROM vibetype.attendance WHERE id = _attendance_1 AND guest_id = _guest_1 AND created_at IS NOT NULL)
    OR NOT EXISTS (SELECT 1 FROM vibetype.contact WHERE id = _contact_1 AND first_name = 'First 1' AND nickname = 'Nick 1')
  THEN
    RAISE EXCEPTION 'Test failed: the app should read the granted columns';
  END IF;

  PERFORM vibetype_test.invoker_set_previous();

  -- Another app sees its own event only, and an app without installations nothing.
  PERFORM vibetype_test.invoker_set_app(_app_other_id);

  IF (SELECT array_agg(id) FROM vibetype.event) IS DISTINCT FROM ARRAY[_event_2]
    OR (SELECT array_agg(id) FROM vibetype.guest) IS DISTINCT FROM ARRAY[_guest_2]
    OR (SELECT array_agg(id) FROM vibetype.attendance) IS DISTINCT FROM ARRAY[_attendance_2]
    OR (SELECT array_agg(id) FROM vibetype.contact) IS DISTINCT FROM ARRAY[_contact_2]
  THEN
    RAISE EXCEPTION 'Test failed: another app should read only the rows of its own installed event';
  END IF;

  PERFORM vibetype_test.invoker_set_previous();
  PERFORM vibetype_test.invoker_set_app(_app_without_id);

  IF EXISTS (SELECT 1 FROM vibetype.event)
    OR EXISTS (SELECT 1 FROM vibetype.guest)
    OR EXISTS (SELECT 1 FROM vibetype.attendance)
    OR EXISTS (SELECT 1 FROM vibetype.contact)
  THEN
    RAISE EXCEPTION 'Test failed: an app without installations should read nothing';
  END IF;

  PERFORM vibetype_test.invoker_set_previous();

  -- A subject that is no app reads nothing either.
  PERFORM vibetype_test.invoker_set_app(gen_random_uuid());

  IF EXISTS (SELECT 1 FROM vibetype.event)
    OR EXISTS (SELECT 1 FROM vibetype.guest)
    OR EXISTS (SELECT 1 FROM vibetype.attendance)
    OR EXISTS (SELECT 1 FROM vibetype.contact)
  THEN
    RAISE EXCEPTION 'Test failed: an unknown subject should read nothing';
  END IF;

  PERFORM vibetype_test.invoker_set_previous();

  -- An app without a subject reads nothing.
  PERFORM vibetype_test.invoker_set_app(NULL);

  IF EXISTS (SELECT 1 FROM vibetype.event) THEN
    RAISE EXCEPTION 'Test failed: an app token without a subject should read nothing';
  END IF;

  PERFORM vibetype_test.invoker_set_previous();

  -- Uninstalling takes effect for tokens that were already issued.
  PERFORM vibetype_test.app_uninstall(_app_id, _event_1);
  PERFORM vibetype_test.invoker_set_app(_jwt.sub);

  IF EXISTS (SELECT 1 FROM vibetype.event)
    OR EXISTS (SELECT 1 FROM vibetype.guest)
    OR EXISTS (SELECT 1 FROM vibetype.attendance)
    OR EXISTS (SELECT 1 FROM vibetype.contact)
  THEN
    RAISE EXCEPTION 'Test failed: an uninstalled app should read nothing anymore';
  END IF;

  PERFORM vibetype_test.invoker_set_previous();
END $$;
ROLLBACK TO SAVEPOINT app_access_scope;

-- An app token reads no further columns, no further tables and writes nothing.
SAVEPOINT app_access_denied;
DO $$
DECLARE
  _account_id UUID;
  _app_id UUID;
  _contact_id UUID;
  _event_id UUID;
  _guest_id UUID;
  _query TEXT;
BEGIN
  _account_id := vibetype_test.account_registration_verified('organizer', 'organizer@example.com');
  _event_id := vibetype_test.event_create(_account_id, 'Event', 'event', '2099-01-01 20:00', 'public');
  _contact_id := vibetype_test.contact_create(_account_id, 'contact@example.com');
  _guest_id := vibetype_test.guest_create(_account_id, _event_id, _contact_id);
  PERFORM vibetype_test.attendance_create(_account_id, _guest_id);
  _app_id := vibetype_test.app_create(_account_id, 'App');
  PERFORM vibetype_test.app_install(_app_id, _event_id, _account_id);

  PERFORM vibetype_test.invoker_set_app(_app_id);

  FOREACH _query IN ARRAY ARRAY[
    -- columns that are not granted
    'SELECT * FROM vibetype.event',
    'SELECT description FROM vibetype.event',
    'SELECT created_by FROM vibetype.event',
    'SELECT guest_count FROM vibetype.event',
    'SELECT * FROM vibetype.guest',
    'SELECT feedback FROM vibetype.guest',
    'SELECT companion_count FROM vibetype.guest',
    'SELECT * FROM vibetype.attendance',
    'SELECT contact_id FROM vibetype.attendance',
    'SELECT tag_serial_number FROM vibetype.attendance',
    'SELECT updated_at FROM vibetype.attendance',
    'SELECT * FROM vibetype.contact',
    'SELECT last_name FROM vibetype.contact',
    'SELECT email_addresses FROM vibetype.contact',
    'SELECT phone_number FROM vibetype.contact',
    'SELECT account_id FROM vibetype.contact',
    -- tables that are not granted
    'SELECT id FROM vibetype.app',
    'SELECT id FROM vibetype.event_app',
    'SELECT id FROM vibetype.account',
    'SELECT id FROM vibetype.address',
    'SELECT id FROM vibetype.event_invitation_link',
    'SELECT id FROM vibetype.upload',
    'SELECT app_id FROM vibetype_private.app_secret',
    'SELECT id FROM vibetype_private.jwt',
    'SELECT id FROM vibetype_private.account',
    -- writes
    format('INSERT INTO vibetype.guest (contact_id, event_id) VALUES (%L, %L)', _contact_id, _event_id),
    format('INSERT INTO vibetype.attendance (guest_id) VALUES (%L)', _guest_id),
    format('INSERT INTO vibetype.contact (created_by, email_addresses) VALUES (%L, ARRAY[''a@example.com''])', _account_id),
    format('INSERT INTO vibetype.event_app (app_id, event_id, created_by) VALUES (%L, %L, %L)', _app_id, _event_id, _account_id),
    format('UPDATE vibetype.event SET name = ''x'' WHERE id = %L', _event_id),
    format('UPDATE vibetype.guest SET feedback = ''accepted'' WHERE id = %L', _guest_id),
    format('UPDATE vibetype.attendance SET checked_out = TRUE WHERE guest_id = %L', _guest_id),
    format('UPDATE vibetype.contact SET first_name = ''x'' WHERE id = %L', _contact_id),
    format('DELETE FROM vibetype.event WHERE id = %L', _event_id),
    format('DELETE FROM vibetype.guest WHERE id = %L', _guest_id),
    format('DELETE FROM vibetype.attendance WHERE guest_id = %L', _guest_id),
    format('DELETE FROM vibetype.contact WHERE id = %L', _contact_id),
    format('DELETE FROM vibetype.event_app WHERE app_id = %L', _app_id),
    -- functions
    'SELECT vibetype.jwt_create_app(gen_random_uuid(), ''x'')',
    format('SELECT vibetype.app_secret_create(%L)', _app_id),
    'SELECT vibetype.invoker_account_id()',
    'SELECT vibetype_private.events_organized()'
  ]
  LOOP
    BEGIN
      EXECUTE _query;
      RAISE EXCEPTION 'Test failed: the app should be denied "%"', _query;
    EXCEPTION WHEN insufficient_privilege THEN
      NULL;
    END;
  END LOOP;

  PERFORM vibetype_test.invoker_set_previous();

  -- The denied statements changed nothing.
  PERFORM vibetype_test.invoker_set(_account_id);

  IF NOT EXISTS (SELECT 1 FROM vibetype.event WHERE id = _event_id AND name = 'Event')
    OR NOT EXISTS (SELECT 1 FROM vibetype.guest WHERE id = _guest_id)
    OR NOT EXISTS (SELECT 1 FROM vibetype.attendance WHERE guest_id = _guest_id AND checked_out IS NOT TRUE)
    OR NOT EXISTS (SELECT 1 FROM vibetype.contact WHERE id = _contact_id AND first_name IS NULL)
    OR NOT EXISTS (SELECT 1 FROM vibetype.event_app WHERE app_id = _app_id AND event_id = _event_id)
  THEN
    RAISE EXCEPTION 'Test failed: the denied statements should have changed nothing';
  END IF;

  PERFORM vibetype_test.invoker_set_previous();
END $$;
ROLLBACK TO SAVEPOINT app_access_denied;

-- The app role has no further privileges than the ones granted.
SAVEPOINT app_access_privileges;
DO $$
DECLARE
  _grants TEXT;
BEGIN
  SELECT string_agg(format('%s.%s.%s', n.nspname, c.relname, a.attname), ', ' ORDER BY n.nspname, c.relname, a.attname)
  INTO _grants
  FROM pg_catalog.pg_attribute a
  JOIN pg_catalog.pg_class c ON c.oid = a.attrelid
  JOIN pg_catalog.pg_namespace n ON n.oid = c.relnamespace
  WHERE n.nspname IN ('vibetype', 'vibetype_private')
    AND c.relkind IN ('r', 'p', 'v', 'm', 'f')
    AND a.attnum > 0
    AND NOT a.attisdropped
    AND pg_catalog.has_column_privilege('vibetype_app', c.oid, a.attnum, 'SELECT, INSERT, UPDATE, REFERENCES')
    AND (n.nspname, c.relname, a.attname) NOT IN (
      ('vibetype', 'attendance', 'checked_out'),
      ('vibetype', 'attendance', 'created_at'),
      ('vibetype', 'attendance', 'guest_id'),
      ('vibetype', 'attendance', 'id'),
      ('vibetype', 'contact', 'first_name'),
      ('vibetype', 'contact', 'id'),
      ('vibetype', 'contact', 'nickname'),
      ('vibetype', 'event', 'id'),
      ('vibetype', 'event', 'name'),
      ('vibetype', 'event', 'slug'),
      ('vibetype', 'event', 'start'),
      ('vibetype', 'guest', 'contact_id'),
      ('vibetype', 'guest', 'event_id'),
      ('vibetype', 'guest', 'id')
    );

  IF _grants IS NOT NULL THEN
    RAISE EXCEPTION 'Test failed: the app role should hold no column privileges besides the granted ones, but holds: %', _grants;
  END IF;

  SELECT string_agg(p.oid::regprocedure::TEXT, ', ' ORDER BY p.oid::regprocedure::TEXT)
  INTO _grants
  FROM pg_catalog.pg_proc p
  JOIN pg_catalog.pg_namespace n ON n.oid = p.pronamespace
  WHERE n.nspname IN ('vibetype', 'vibetype_private')
    AND pg_catalog.has_function_privilege('vibetype_app', p.oid, 'EXECUTE')
    AND (n.nspname, p.proname) NOT IN (
      ('vibetype_private', 'app_contact_ids'),
      ('vibetype_private', 'app_event_ids'),
      ('vibetype_private', 'app_guest_ids')
    );

  IF _grants IS NOT NULL THEN
    RAISE EXCEPTION 'Test failed: the app role should execute no functions but its policy helpers, but executes: %', _grants;
  END IF;

  -- A SELECT policy for every role would reach the app role as well, and a future one would grant it more than the app policies do.
  SELECT string_agg(tablename || '.' || policyname, ', ' ORDER BY tablename, policyname)
  INTO _grants
  FROM pg_catalog.pg_policies
  WHERE schemaname = 'vibetype'
    AND tablename IN ('attendance', 'contact', 'event', 'guest')
    AND cmd IN ('ALL', 'SELECT')
    AND roles @> ARRAY['public']::NAME[];

  IF _grants IS NOT NULL THEN
    RAISE EXCEPTION 'Test failed: these read policies apply to every role, including apps: %', _grants;
  END IF;

  -- The connection role does not inherit the app role, so it neither gains its privileges nor falls under its policies.
  IF pg_catalog.has_table_privilege(session_user, 'vibetype.event', 'SELECT') IS NOT TRUE THEN
    RAISE EXCEPTION 'Test failed: the connection role should keep its privileges';
  END IF;

  IF pg_catalog.pg_has_role(session_user, 'vibetype_app', 'USAGE') THEN
    RAISE EXCEPTION 'Test failed: the connection role should not inherit the app role';
  END IF;
END $$;
ROLLBACK TO SAVEPOINT app_access_privileges;

-- An app token's subject is an app id, so it never counts as the invoking account.
SAVEPOINT app_access_invoker;
DO $$
DECLARE
  _id UUID := gen_random_uuid();
BEGIN
  PERFORM set_config('jwt.claims.role', 'vibetype_app', true);
  PERFORM set_config('jwt.claims.sub', _id::TEXT, true);

  IF vibetype.invoker_account_id() IS NOT NULL THEN
    RAISE EXCEPTION 'Test failed: an app token should yield no invoking account';
  END IF;

  PERFORM set_config('jwt.claims.role', 'vibetype_account', true);

  IF vibetype.invoker_account_id() IS DISTINCT FROM _id THEN
    RAISE EXCEPTION 'Test failed: an account token should yield its subject as the invoking account';
  END IF;
END $$;
ROLLBACK TO SAVEPOINT app_access_invoker;

ROLLBACK;
