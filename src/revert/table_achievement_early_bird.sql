BEGIN;

DROP POLICY achievement_early_bird_delete ON vibetype.achievement;
DROP POLICY achievement_early_bird_insert ON vibetype.achievement;

REVOKE INSERT (account_id, achievement), DELETE ON TABLE vibetype.achievement FROM vibetype_account;

COMMIT;
