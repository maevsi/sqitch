BEGIN;

ALTER POLICY account_select ON vibetype.account
USING (
  NOT EXISTS (SELECT 1 FROM unnest((SELECT vibetype_private.account_block_ids())) AS b WHERE b = account.id)
);

DROP FUNCTION vibetype_private.account_unverified_ids();

COMMIT;
