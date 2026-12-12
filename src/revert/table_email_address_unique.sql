BEGIN;

DROP INDEX vibetype_private.idx_email_address_hash;
CREATE INDEX idx_email_address_hash ON vibetype_private.email USING btree (address_hash);

COMMENT ON INDEX vibetype_private.idx_email_address_hash IS 'Index on the lowercased address for case-insensitive lookups.';

ALTER TABLE vibetype_private.email ADD CONSTRAINT email_address_key UNIQUE (address);

COMMIT;
