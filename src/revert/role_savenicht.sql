BEGIN;

\set role_service_savenicht_username `cat /run/secrets/postgres-role-service-savenicht-username`

-- The extraction objects and their privileges are owned by Alembic, which may still be running against
-- this database. Hand the ownership to the reverting user and revoke the role's privileges instead of
-- dropping the objects, so that the role can be dropped without failing on the dependency.
REASSIGN OWNED BY :"role_service_savenicht_username" TO CURRENT_USER;
DROP OWNED BY :"role_service_savenicht_username";

DROP ROLE :"role_service_savenicht_username";

COMMIT;
