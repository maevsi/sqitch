BEGIN;

CREATE TABLE vibetype.account (
  id          UUID PRIMARY KEY REFERENCES vibetype_private.account(id) ON DELETE CASCADE,

  description TEXT CHECK (char_length(description) <= 1000),
  imprint_url TEXT CHECK (char_length(imprint_url) <= 2000 AND imprint_url ~ '^https://[^[:space:]]+$'),
  username    TEXT NOT NULL COLLATE unicode CHECK (char_length(username) <= 100 AND username ~ '^[-A-Za-z0-9]+$') UNIQUE,
  display_name TEXT CHECK (char_length(display_name) > 0 AND char_length(display_name) <= 100),
  is_discoverable BOOLEAN NOT NULL DEFAULT false
);

-- No root listing of all accounts, so nobody can enumerate them through the API; accounts are found through account_search() or opened by username.
COMMENT ON TABLE vibetype.account IS E'@behavior -insert -delete -query:resource:connection -query:resource:list\nPublic account data.';
COMMENT ON COLUMN vibetype.account.id IS E'@behavior -insert -update\nThe account''s internal id.';
COMMENT ON COLUMN vibetype.account.description IS 'The account''s description. Must not exceed 1,000 characters.';
COMMENT ON COLUMN vibetype.account.imprint_url IS 'The account''s imprint URL. Must start with "https://" and not exceed 2,000 characters.';
COMMENT ON COLUMN vibetype.account.username IS E'@behavior -update\nThe account''s username. Must be alphanumeric with hyphens and not exceed 100 characters.';
COMMENT ON COLUMN vibetype.account.display_name IS 'The account''s display name, shown in place of the username where set. Must be between 1 and 100 characters.';
COMMENT ON COLUMN vibetype.account.is_discoverable IS 'Whether signed-out visitors and search engines may find the account, through account search and the sitemap. Signed-in accounts find every account they are not blocked from regardless. Opening the account by its username works either way.';

CREATE INDEX idx_account_username_like ON vibetype.account USING gin(username gin_trgm_ops);
COMMENT ON INDEX vibetype.idx_account_username_like IS 'Index useful for trigram matching as in LIKE/ILIKE conditions on username.';

CREATE UNIQUE INDEX idx_account_username_lower ON vibetype.account (lower(username));
COMMENT ON INDEX vibetype.idx_account_username_lower IS 'Unique index rejecting usernames that differ only in capitalization and serving the case-insensitive username lookup.';

COMMIT;
