BEGIN;

ALTER TABLE vibetype_private.email DROP CONSTRAINT email_address_key;

DROP INDEX vibetype_private.idx_email_address_hash;
CREATE UNIQUE INDEX idx_email_address_hash ON vibetype_private.email USING btree (address_hash);

COMMENT ON INDEX vibetype_private.idx_email_address_hash IS 'Ensures one row per address regardless of case, so a status report can upsert on the lowercased address.';

COMMIT;
