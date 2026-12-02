BEGIN;

GRANT SELECT ON TABLE vibetype.account TO vibetype_account, vibetype_anonymous;
-- `@behavior -update` only hides a column from GraphQL, so writes are granted per column.
GRANT UPDATE (description, display_name, imprint_url, is_discoverable) ON TABLE vibetype.account TO vibetype_account;

ALTER TABLE vibetype.account ENABLE ROW LEVEL SECURITY;

-- Make all accounts accessible by everyone.
CREATE POLICY account_select ON vibetype.account FOR SELECT
USING (
  NOT EXISTS (SELECT 1 FROM unnest((SELECT vibetype_private.account_block_ids())) AS b WHERE b = account.id)
);

CREATE POLICY account_update ON vibetype.account FOR UPDATE
USING (
  id = vibetype.invoker_account_id()
);

COMMIT;
