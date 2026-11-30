BEGIN;

\set role_service_reccoom_username `cat /run/secrets/postgres-role-service-reccoom-username`

GRANT SELECT ON TABLE vibetype.address TO :role_service_reccoom_username;
GRANT SELECT ON TABLE vibetype.preference_event_location TO :role_service_reccoom_username;

COMMIT;
