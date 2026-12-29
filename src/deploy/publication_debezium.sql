-- The change data capture may not create this publication itself, as only a superuser can publish all tables.
-- It decides on its own which tables it captures.
SELECT 'CREATE PUBLICATION dbz_publication FOR ALL TABLES'
WHERE NOT EXISTS (
  SELECT FROM pg_publication WHERE pubname = 'dbz_publication'
)\gexec

COMMENT ON PUBLICATION dbz_publication IS 'The changes that the change data capture receives.';
