BEGIN;

ALTER TABLE vibetype.account ADD COLUMN email_address_verified BOOLEAN NOT NULL DEFAULT FALSE;

COMMENT ON COLUMN vibetype.account.email_address_verified IS E'@behavior -*\nWhether the account''s email address is verified, kept in sync from `vibetype_private.account` so that the `account_select` policy checks the row itself.';

UPDATE vibetype.account
SET email_address_verified = TRUE
FROM vibetype_private.account account_private
WHERE account_private.id = account.id
  AND account_private.email_address_verification IS NULL;

CREATE FUNCTION vibetype_private.trigger_account_email_address_verified() RETURNS TRIGGER
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path = pg_catalog, public, pg_temp
    AS $$
BEGIN
  UPDATE vibetype.account
  SET email_address_verified = NEW.email_address_verification IS NULL
  WHERE id = NEW.id;

  RETURN NULL;
END;
$$;

COMMENT ON FUNCTION vibetype_private.trigger_account_email_address_verified() IS 'Copies whether an account''s email address is verified to `vibetype.account.email_address_verified`.';

CREATE TRIGGER email_address_verified
  AFTER UPDATE OF email_address_verification
  ON vibetype_private.account
  FOR EACH ROW
  WHEN (OLD.email_address_verification IS DISTINCT FROM NEW.email_address_verification)
  EXECUTE FUNCTION vibetype_private.trigger_account_email_address_verified();

ALTER POLICY account_select ON vibetype.account
USING (
  NOT EXISTS (SELECT 1 FROM unnest((SELECT vibetype_private.account_block_ids())) AS b WHERE b = account.id)
  AND account.email_address_verified
);

DROP FUNCTION vibetype_private.account_unverified_ids();

COMMIT;
