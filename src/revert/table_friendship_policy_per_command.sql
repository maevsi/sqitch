BEGIN;

DROP POLICY friendship_delete ON vibetype.friendship;
DROP POLICY friendship_update ON vibetype.friendship;
DROP POLICY friendship_insert ON vibetype.friendship;
DROP POLICY friendship_select ON vibetype.friendship;

CREATE POLICY friendship_existing ON vibetype.friendship FOR ALL
USING (
  (
    vibetype.invoker_account_id() = friendship.a_account_id
    AND NOT EXISTS (SELECT 1 FROM unnest((SELECT vibetype_private.account_block_ids())) AS b WHERE b = friendship.b_account_id)
  )
  OR
  (
    vibetype.invoker_account_id() = friendship.b_account_id
    AND NOT EXISTS (SELECT 1 FROM unnest((SELECT vibetype_private.account_block_ids())) AS b WHERE b = friendship.a_account_id)
  )
)
WITH CHECK (FALSE);

CREATE POLICY friendship_insert ON vibetype.friendship FOR INSERT
WITH CHECK (
  created_by = vibetype.invoker_account_id()
);

CREATE POLICY friendship_update ON vibetype.friendship FOR UPDATE
USING (
  status = 'requested'::vibetype.friendship_status
) WITH CHECK (
  status = 'accepted'::vibetype.friendship_status
  AND
  updated_by = vibetype.invoker_account_id()
);

COMMIT;
