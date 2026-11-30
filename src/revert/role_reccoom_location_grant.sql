BEGIN;

\set role_service_reccoom_username `cat /run/secrets/postgres-role-service-reccoom-username`

REVOKE SELECT ON TABLE vibetype.address FROM :role_service_reccoom_username;
REVOKE SELECT ON TABLE vibetype.preference_event_location FROM :role_service_reccoom_username;

COMMIT;
