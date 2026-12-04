BEGIN;

GRANT INSERT (account_id, achievement), DELETE ON TABLE vibetype.achievement TO vibetype_account;

-- Joining the early bird program unlocks its achievement and leaving it removes the achievement again, so accounts manage that one achievement of their own.
CREATE POLICY achievement_early_bird_insert ON vibetype.achievement FOR INSERT TO vibetype_account
WITH CHECK (
  account_id = vibetype.invoker_account_id()
  AND achievement = 'early_bird'
);

CREATE POLICY achievement_early_bird_delete ON vibetype.achievement FOR DELETE TO vibetype_account
USING (
  account_id = vibetype.invoker_account_id()
  AND achievement = 'early_bird'
);

COMMIT;
