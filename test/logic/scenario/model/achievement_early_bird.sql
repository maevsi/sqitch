\echo test_achievement_early_bird...

BEGIN;

SAVEPOINT achievement_early_bird_own;
DO $$
DECLARE
  accountA UUID;
BEGIN
  accountA := vibetype_test.account_registration_verified('a', 'a@example.com');

  PERFORM vibetype_test.invoker_set(accountA);

  INSERT INTO vibetype.achievement (account_id, achievement) VALUES (accountA, 'early_bird');

  IF NOT EXISTS (SELECT 1 FROM vibetype.achievement WHERE account_id = accountA AND achievement = 'early_bird') THEN
    RAISE EXCEPTION 'Test failed (achievement_early_bird_own): joining did not unlock the achievement';
  END IF;

  DELETE FROM vibetype.achievement WHERE account_id = accountA AND achievement = 'early_bird';

  IF EXISTS (SELECT 1 FROM vibetype.achievement WHERE account_id = accountA AND achievement = 'early_bird') THEN
    RAISE EXCEPTION 'Test failed (achievement_early_bird_own): leaving did not remove the achievement';
  END IF;
END $$;
ROLLBACK TO SAVEPOINT achievement_early_bird_own;

SAVEPOINT achievement_early_bird_insert_forbidden;
DO $$
DECLARE
  accountA UUID;
  accountB UUID;
  _statement TEXT;
BEGIN
  accountA := vibetype_test.account_registration_verified('a', 'a@example.com');
  accountB := vibetype_test.account_registration_verified('b', 'b@example.com');

  PERFORM vibetype_test.invoker_set(accountA);

  FOREACH _statement IN ARRAY ARRAY[
    format('INSERT INTO vibetype.achievement (account_id, achievement) VALUES (%L, %L)', accountB, 'early_bird'),
    format('INSERT INTO vibetype.achievement (account_id, achievement) VALUES (%L, %L)', accountA, 'meet_the_team'),
    format('INSERT INTO vibetype.achievement (account_id, achievement, level) VALUES (%L, %L, 2)', accountA, 'early_bird')
  ] LOOP
    BEGIN
      EXECUTE _statement;
      RAISE EXCEPTION 'Test failed (achievement_early_bird_insert_forbidden): % succeeded', _statement;
    EXCEPTION
      WHEN insufficient_privilege THEN
        NULL;
    END;
  END LOOP;
END $$;
ROLLBACK TO SAVEPOINT achievement_early_bird_insert_forbidden;

SAVEPOINT achievement_early_bird_delete_forbidden;
DO $$
DECLARE
  accountA UUID;
  accountB UUID;
BEGIN
  accountA := vibetype_test.account_registration_verified('a', 'a@example.com');
  accountB := vibetype_test.account_registration_verified('b', 'b@example.com');

  PERFORM vibetype_test.invoker_set(accountB);
  INSERT INTO vibetype.achievement (account_id, achievement) VALUES (accountB, 'early_bird');

  PERFORM vibetype_test.invoker_set(accountA);
  DELETE FROM vibetype.achievement WHERE account_id = accountB;

  IF NOT EXISTS (SELECT 1 FROM vibetype.achievement WHERE account_id = accountB AND achievement = 'early_bird') THEN
    RAISE EXCEPTION 'Test failed (achievement_early_bird_delete_forbidden): another account removed the achievement';
  END IF;
END $$;
ROLLBACK TO SAVEPOINT achievement_early_bird_delete_forbidden;

SAVEPOINT achievement_early_bird_anonymous;
DO $$
DECLARE
  accountA UUID;
BEGIN
  accountA := vibetype_test.account_registration_verified('a', 'a@example.com');

  PERFORM vibetype_test.invoker_set_anonymous();

  BEGIN
    INSERT INTO vibetype.achievement (account_id, achievement) VALUES (accountA, 'early_bird');
    RAISE EXCEPTION 'Test failed (achievement_early_bird_anonymous): anonymous insert succeeded';
  EXCEPTION
    WHEN insufficient_privilege THEN
      NULL;
  END;
END $$;
ROLLBACK TO SAVEPOINT achievement_early_bird_anonymous;

ROLLBACK;
