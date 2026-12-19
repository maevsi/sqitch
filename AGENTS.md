---
applyTo: '**'
---
# Project Instructions
This is a PostgreSQL migration project using [Sqitch](https://sqitch.org/) for schema management. It defines one of many services of `vibetype`, an event community platform. The SQL schema applied by this service is exposed as a GraphQL API by the `postgraphile` service.

## Migration Structure

- Each migration consists of three files in `src/`: `deploy/<name>.sql`, `revert/<name>.sql`, and `verify/<name>.sql`
- Migrations are wrapped in transactions (`BEGIN;`/`COMMIT;`)
- All migrations are tracked in `src/sqitch.plan`

## API Design

- The PostgreSQL schema is exposed as a GraphQL API via PostGraphile v5
- The GraphQL API exposed should have a simple and consistent surface, especially when it comes to naming
- Prefer CRUD behavior and constraints over custom functions, to keep the schema simple and maintainable
- The `vibetype.jwt` composite type defines JWT payload fields; PostGraphile uses it for JWT signing
- A new `vibetype.jwt` attribute breaks every positional `ROW(...)::vibetype.jwt` cast, so the migration adding it must replace each function that builds a token
- Error codes consist of 5 capitalized letters starting with a `VT` prefix: e.g. `VTPLL` for "password length low"

## Security

- `ENABLE ROW LEVEL SECURITY` (RLS) policies to enforce access control on tables
- Grant `EXECUTE` on functions to the appropriate roles only
- A `FOR ALL` policy's `USING` clause also grants `UPDATE` and `DELETE`, so a broad visibility condition there needs a restrictive policy limiting writes
- Grant `UPDATE` only on the columns that may change; `@behavior -update` only hides a column from GraphQL, it doesn't protect it
- Ensure that PostGraphile Smart Comments properly control API exposure
- Prefer `security invoker`; only use `security definer` when necessary
- Every `security definer` function needs `SET search_path = pg_catalog, public, pg_temp`, which a test enforces; `CREATE OR REPLACE` drops the setting unless it is repeated
- `vibetype_account` has no table-wide `UPDATE` on `vibetype.account`, so a new editable column needs its own `GRANT UPDATE (column)` (see `table_account_public_policy`)
- Grant `INSERT` only on the columns a client may set when the others are set by a service or a trigger; `@behavior -insert` doesn't protect them either
- Hide a function from GraphQL with `@behavior -*`; the v4 `@omit` tag has no effect
- Never let the PostGraphile connection role inherit a service role, as requests without a token run as the connection role
- Hash passwords with `gen_salt('bf', 10)`, which `jwt_create` also expects when it decides whether to replace a hash on sign-in, and end the account's other sessions in `vibetype_private.jwt` whenever its password changes
- Rate limit repeated attempts with the helpers `vibetype_private.rate_limit_assert`, `rate_limit_hit` and `rate_limit_clear`, which count per action and key in `vibetype_private.rate_limit`; a limited attempt raises `VTRLE` before anything else happens
- `jwt_create` limits sign-ins per account id or, for unknown identifiers, a hash (`rate_limit_key`), and `account_password_reset_request` limits requests per email address, so known and unknown identifiers behave alike
- Apps authenticate with the OAuth 2.0 client credentials grant: the app's id is the client id, and `app_secret_create` (callable by `app.created_by` only, replaces the secret when called again) returns the secret once and stores its SHA-256 hash in `vibetype_private.app_secret`
  - `jwt_create_app` exchanges the credentials and the id of one of the app's installations (`event_app.id`) for a one-hour `vibetype.jwt` with role `vibetype_app` and that installation's id as `sub`, so no `vibetype.jwt` attribute changed
  - a token covers one installation, so a leaked token exposes one event and the `vibetype_private.app_*_ids` helpers follow the installation that `sub` names
  - the secret is 256 random bits, so it needs neither bcrypt nor a rate limit, and a limit per client id would let anyone lock out an app, whose id is public
  - PostGraphile verifies the signature and expiry only and never reads `vibetype_private.jwt`, so app tokens are not stored there (its `subject` is an account) and a replaced secret only stops new tokens
  - `vibetype_app` is granted `SELECT` on a few columns of `event`, `guest`, `attendance` and `contact`, and reaches rows only through its own policies, which follow the token's installation; ending it ends the access at once
  - `vibetype_app` is granted to the PostGraphile role with `INHERIT FALSE`, so requests without a token neither gain its privileges nor fall under its policies
  - Policies without a `TO` clause apply to `vibetype_app` too and fail on functions it may not execute, and policy subqueries across tables raise `infinite recursion detected in policy`: scope read policies to `vibetype_account, vibetype_anonymous` and let the app's policies reach other tables through the `vibetype_private.app_*_ids` helpers; a test fails on a new read policy for every role
- Use the `vibetype_private` schema for internal logic and especially protected content that should never be exposed directly

## Performance

- Performance is key: always consider query planner optimizations when writing SQL
- Prefer SQL over PL/pgSQL, except where it doesn't make sense
- Foreign keys must have corresponding indexes
- Query timings are benchmarked against the merge base on every PR; see [docs/advanced/database/benchmarking.md](docs/advanced/database/benchmarking.md)

## Testing

- Ensure SQL logic is always covered by tests
- Use the test framework in `test/` rather than `src/verify/` scripts
- Prefer the unit test-like `SAVEPOINT`/`ROLLBACK` pattern used in existing tests

## Workflow

1. Edit SQL files, keeping the plan in sync
2. Ensure correctness of security and permissions
3. Ensure proper test coverage
4. Run `pnpm run test:update` to build the Docker test image, deploy all migrations, run test SQL, revert, and update schema fixture files

Note: if branching off of `beta`, migrations can be edited in-place. If branching off of `main`, changes must happen in new migrations only.

`beta` holds no migration that only changes an object created earlier in the plan: a change made on `beta`, or brought in from `main` through `chore(beta): merge main`, is folded into the migration that first creates the object, with its revert and verify, and the patch migration is removed from the plan.
A migration from `main` that only fixes existing rows is dropped from `beta` instead, as a major deploys into an empty database and the data copy of the upgrade starts from rows that the fix already corrected.

A change is breaking when it removes or changes something another service or a client relies on, or when it only works with something new from another service of the stack.
Breaking changes get `!` in the title and target `beta`, where they wait until the stack releases the majors of its services together; the rules are in [`stack`'s release bundle document](https://github.com/maevsi/stack/blob/main/docs/release-bundle.md).

## Docker

- You may need to use `sudo` to run Docker
- The test image is `ghcr.io/maevsi/postgres` with sqitch from CPAN on top of its Alpine-packaged dependencies, and it runs no init script, so the `extension_postgis` migration alone must create PostGIS

## General instructions

- Code style
  - Sort any elements (imports, object properties, functions, ...), e.g. alphabetically, except when it doesn't make sense.
- Agents
  - After making changes to the codebase, ensure `AGENTS.md` is in sync with your knowledge of the project.
