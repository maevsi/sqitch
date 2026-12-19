BEGIN;

-- in /test/logic/scenario/database/jwt_create_app.sql

SELECT 'vibetype.jwt_create_app(UUID, TEXT, UUID)'::regprocedure;

ROLLBACK;
