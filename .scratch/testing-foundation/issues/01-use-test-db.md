# 01: Give each database test file its own database with `useTestDb()`

**What to build:** A test file that calls `useTestDb()` gets a real Postgres database that is private to that file (or `describe`), migrated, and empty before each test. Test files and whole test runs can go in parallel without clashing. A test that forgets the call can't reach any database: it fails with an error that says to call `useTestDb()`. See `../spec.md` for the design decisions and measurements.

**Blocked by:** None (can start immediately)

**Status:** ready-for-agent

- [ ] The app's database module connects on first use, not on import. Production behavior stays the same.
- [ ] `useTestDb()` creates a randomly named database from a template before its block, empties all tables before each test, and closes connections and drops the database after the block.
- [ ] The template is migrated once per run from the real migrations, has a random id for the run in its name, and is dropped when the run ends.
- [ ] Tests get the Postgres server and the other env variables from `.env.local`. `DATABASE_URL` is not set in the test environment unless `useTestDb()` set it. `.env.test` and its `.gitignore` exception are gone.
- [ ] The existing database tests (auth, auth rate limit, tag schema) call `useTestDb()` and pass with their assertions unchanged.
- [ ] Database test files run in parallel.
- [ ] Tests prove that:
  - a row written in one test is gone in the next
  - two files in parallel don't see each other's rows
  - a test without `useTestDb()` that touches the database fails with a message naming the helper
  - the database is gone after its file finishes
- [ ] Two test runs started at the same time both pass.
- [ ] The README's Mac setup gives the `plantbook` role `CREATEDB`, including the `ALTER ROLE` for an existing role, and no longer creates `plantbook_test`.
- [ ] The sandbox Postgres startup hook no longer creates `plantbook_test`.
- [ ] `npm run check` passes.
