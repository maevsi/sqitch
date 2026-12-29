BEGIN;

\set role_service_debezium_username `cat /run/secrets/postgres-role-service-debezium-username`

DROP ROLE :role_service_debezium_username;

COMMIT;
