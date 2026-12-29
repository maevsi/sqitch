BEGIN;

-- PostGraphile reloads its schema on these notifications, but only a superuser may create event triggers, so they are created here instead of giving it one.
-- This is a copy of what it would install itself, from https://github.com/graphile/crystal/blob/main/graphile-build/graphile-build-pg/src/watchFixtures.ts.
DROP SCHEMA IF EXISTS postgraphile_watch CASCADE;

create schema postgraphile_watch;

create function postgraphile_watch.notify_watchers_ddl() returns event_trigger as $$
declare
  ddl_commands json;
begin
  ddl_commands := (
    select json_agg(
      json_build_object(
        'schema', ddlc.schema_name,
        'command', ddlc.command_tag
      )
    )
    from pg_event_trigger_ddl_commands() ddlc
    where ddlc.schema_name <> 'pg_temp'
  );

  if json_array_length(ddl_commands) > 0 then
    perform pg_notify(
      'postgraphile_watch',
      json_build_object(
        'type', 'ddl',
        'payload', ddl_commands
      )::text
    );
  end if;
end;
$$ language plpgsql;

create function postgraphile_watch.notify_watchers_drop() returns event_trigger as $$
declare
  schemas json;
begin
  schemas := (
    select json_agg(distinct dobjs.schema_name)
    from pg_event_trigger_dropped_objects() dobjs
    where dobjs.schema_name <> 'pg_temp'
  );

  if json_array_length(schemas) > 0 then
    perform pg_notify(
      'postgraphile_watch',
      json_build_object(
        'type', 'drop',
        'payload', schemas
      )::text
    );
  end if;
end;
$$ language plpgsql;

-- Create an event trigger which will listen for the completion of all DDL
-- events and report that they happened to PostGraphile. Events are selected by
-- whether or not they modify the static definition of `pg_catalog` that
-- `introspection-query.sql` queries.
create event trigger postgraphile_watch_ddl
  on ddl_command_end
  when tag in (
    -- Ref: https://www.postgresql.org/docs/10/static/event-trigger-matrix.html
    'ALTER AGGREGATE',
    'ALTER DOMAIN',
    'ALTER EXTENSION',
    'ALTER FOREIGN TABLE',
    'ALTER FUNCTION',
    'ALTER POLICY',
    'ALTER SCHEMA',
    'ALTER TABLE',
    'ALTER TYPE',
    'ALTER VIEW',
    'COMMENT',
    'CREATE AGGREGATE',
    'CREATE DOMAIN',
    'CREATE EXTENSION',
    'CREATE FOREIGN TABLE',
    'CREATE FUNCTION',
    'CREATE INDEX',
    'CREATE POLICY',
    'CREATE RULE',
    'CREATE SCHEMA',
    'CREATE TABLE',
    'CREATE TABLE AS',
    'CREATE VIEW',
    'DROP AGGREGATE',
    'DROP DOMAIN',
    'DROP EXTENSION',
    'DROP FOREIGN TABLE',
    'DROP FUNCTION',
    'DROP INDEX',
    'DROP OWNED',
    'DROP POLICY',
    'DROP RULE',
    'DROP SCHEMA',
    'DROP TABLE',
    'DROP TYPE',
    'DROP VIEW',
    'GRANT',
    'REVOKE',
    'SELECT INTO'
  )
  execute procedure postgraphile_watch.notify_watchers_ddl();

-- Create an event trigger which will listen for drop events because on drops
-- the DDL method seems to get nothing returned from
-- pg_event_trigger_ddl_commands()
create event trigger postgraphile_watch_drop
  on sql_drop
  execute procedure postgraphile_watch.notify_watchers_drop();

COMMENT ON SCHEMA postgraphile_watch IS 'Notifies PostGraphile about schema changes.';

COMMIT;
