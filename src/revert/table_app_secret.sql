BEGIN;

DROP FUNCTION vibetype.app_secret_create(UUID);

DROP TABLE vibetype_private.app_secret;

COMMIT;
