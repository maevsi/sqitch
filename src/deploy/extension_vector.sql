BEGIN;

-- privilege_execute_revoke would otherwise strip PUBLIC's EXECUTE from the functions behind the operators, which the recommendation engine needs to compare embeddings.
ALTER DEFAULT PRIVILEGES GRANT EXECUTE ON FUNCTIONS TO PUBLIC;

CREATE EXTENSION IF NOT EXISTS vector WITH SCHEMA public;

ALTER DEFAULT PRIVILEGES REVOKE EXECUTE ON FUNCTIONS FROM PUBLIC;

-- An extension that the recommendation engine's migrations installed as superuser lacks that privilege.
SELECT format('GRANT EXECUTE ON ROUTINE %s TO PUBLIC', p.oid::regprocedure)
FROM pg_catalog.pg_proc p
  JOIN pg_catalog.pg_depend d ON d.classid = 'pg_proc'::regclass AND d.objid = p.oid AND d.deptype = 'e'
  JOIN pg_catalog.pg_extension e ON d.refclassid = 'pg_extension'::regclass AND d.refobjid = e.oid
WHERE e.extname = 'vector' AND NOT EXISTS (
  SELECT FROM pg_catalog.aclexplode(coalesce(p.proacl, pg_catalog.acldefault('f', p.proowner))) a
  WHERE a.grantee = 0 AND a.privilege_type = 'EXECUTE'
)\gexec

COMMENT ON EXTENSION vector IS 'Provides support for similarity search on embeddings.';

COMMIT;
