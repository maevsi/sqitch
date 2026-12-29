BEGIN;

SELECT id,
       name,
       size_byte,
       storage_key,
       type,
       created_by,
       created_at
FROM vibetype.upload WHERE FALSE;

\set role_service_debezium_username `cat /run/secrets/postgres-role-service-debezium-username`
SET local role.debezium_username TO :'role_service_debezium_username';

DO $$
BEGIN
  ASSERT (SELECT pg_catalog.has_table_privilege(current_setting('role.debezium_username'), 'vibetype.upload', 'SELECT'));
  ASSERT NOT (SELECT pg_catalog.has_table_privilege(current_setting('role.debezium_username'), 'vibetype.upload', 'INSERT'));
  ASSERT NOT (SELECT pg_catalog.has_table_privilege(current_setting('role.debezium_username'), 'vibetype.upload', 'UPDATE'));
  ASSERT NOT (SELECT pg_catalog.has_table_privilege(current_setting('role.debezium_username'), 'vibetype.upload', 'DELETE'));
END $$;

ROLLBACK;
