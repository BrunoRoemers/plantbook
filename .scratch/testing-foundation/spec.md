# Testing foundation

Status: ready-for-agent

## Problem Statement

We're at the start of the project, and most tests will be written by agents. The current test setup makes it easy to collect bad tests and bad setups:

- Two Vitest projects, chosen by file name (`*.db.test.ts` vs everything else). Whether a test has a database depends on a naming rule, not on anything in the test.
- Every db test file shares one fixed database (`plantbook_test`), so files have to run one at a time, and two test runs at once (two agents, watch mode plus `npm run check`) clash.
- `.env.test` exists only so tests don't have to touch `.env.local`. It duplicates the server address and credentials.
- Playwright reuses the dev server and writes to the dev database, and nothing keeps one e2e test's data apart from another's.

## Solution

Set and forget: tests are isolated by construction, not by discipline.

- A Vitest test file that needs the database calls `useTestDb()`. That gives it a real Postgres database with a random name, migrated and private to that file, with empty tables before each test. Leaving the call out means no database: any database call fails with an error that says to call `useTestDb()`.
- One Vitest project. Tests run in Node, and a test that renders a component opts into a fake browser with a comment at the top of the file.
- `.env.test` goes away. Tests get the Postgres server from `.env.local`.
- Each Playwright test that needs data signs in as a new anonymous user, which is deleted afterwards along with that user's data.

## User Stories

1. As a developer, I want to write `useTestDb()` at the top of a test file, so that it's obvious the file tests against a real database.
2. As a developer, I want each test to start with empty tables, so that no test depends on what another test left behind.
3. As a developer, I want each test file to get its own database, so that files can run in parallel.
4. As a developer, I want two test runs at the same time (two agents in two worktrees, or watch mode next to `npm run check`) not to clash, so that I never get flaky failures from shared state.
5. As a developer, I want a test that forgets `useTestDb()` to fail with a clear message, so that it never silently writes to my dev database.
6. As a developer, I want tests that don't need a database to pay nothing for it, so that pure logic tests stay instant.
7. As a developer, I want test databases created from the real migrations, so that tests see the same schema as production.
8. As a developer, I want migrations to run once per test run, not once per file, so that adding test files stays cheap.
9. As a developer, I want test databases deleted when their file finishes, so that the Postgres server doesn't fill up.
10. As a developer, I want one Vitest setup with no special file extensions, so that where a test lives and what it's called don't change how it runs.
11. As a developer, I want component tests to opt into a fake browser with one line in the file, so that the choice is visible in the test itself.
12. As a developer, I want tests to read the Postgres server from `.env.local`, so that there's one env file to keep right per machine (Mac or sandbox).
13. As a developer, I want the Mac setup in the README to say what the test role needs (permission to create databases), so that a new machine works the first time.
14. As a developer, I want each Playwright test that needs data to get its own new anonymous user, so that parallel e2e tests never see each other's data.
15. As a developer, I want that user and its data deleted after the test, so that e2e runs don't pile up rows in my dev database.
16. As an agent writing a new test, I want the existing tests and helpers to show the right pattern, so that I copy good habits without reading a rules file.

## Implementation Decisions

- **`@/db` connects on first use, not on import.** Today the pool is built from `DATABASE_URL` when the module is imported, and Better Auth imports it. Changing that lets `useTestDb()` set the database before the first query, from inside the test file, without reloading app modules. Production behavior stays the same.
- **`useTestDb()`** registers Vitest hooks for the block it's called in (file top level or a `describe`):
  - before the block: create a database with a random name, copied from a template, and point the app's database at it
  - before each test: empty all tables (drizzle-seed `reset`, `TRUNCATE ... CASCADE`)
  - after the block: close connections and drop the database
- **Speed decided the isolation level.** Measured on Postgres 18 with the current migrations: creating a database from a template takes about 27 ms, dropping it about 89 ms, and emptying all tables about 4 ms. A database per test would cost about 25x more than emptying tables, so it's a database per file (or per `describe`) plus emptying tables per test.
- **Names are random per run.** Vitest's worker ids restart with every run, so they can't keep two concurrent runs apart. The template and every file database include a random id for the run.
- **The template is migrated once per run**, in Vitest global setup, with Drizzle's migrator over the real `drizzle/` folder, as today.
- **No `DATABASE_URL` in the test environment** unless `useTestDb()` set it. The helper takes the server address and credentials from `DATABASE_URL` in `.env.local` and only swaps the database name (parse it as a URL). A test without the helper that touches the database gets an error naming `useTestDb()`. `BETTER_AUTH_SECRET` and the other variables also come from `.env.local`. Next.js skips `.env.local` when `NODE_ENV=test`, so the Vitest config loads it explicitly.
- **`DATABASE_URL` stays one URL.** No need to split it into parts for this. (The sandbox Postgres init might want parts, but that's the sbxenv branch.)
- **One Vitest project.** Default environment `node`. A test that renders a component (Testing Library's `render` needs a `document`) starts with `// @vitest-environment jsdom`. The `unit`/`db` split, the `*.db.test.ts` naming and `fileParallelism: false` go away.
- **Async server components and server actions are tested through Playwright**, because they need a Next server. Client components get data through props, so their Vitest tests don't need a database.
- **Playwright uses the dev server and dev database, as now.** A fixture creates a new anonymous user (Better Auth anonymous sign-in) and signs the browser in, then deletes the user afterwards, which cascades to their data. Playwright fixtures only run when a test asks for them, so tests that need no user don't pay for one. This follows Playwright's auth docs ("tests must use different accounts" when tests change server-side state in parallel) and Epic Stack's user-per-test fixture.

## Testing Decisions

- A good test checks behavior through public interfaces, not implementation details (see the `tdd` skill). This spec adds no rules file: the helpers and the existing tests are the pattern.
- The helper is proven through the existing database tests (auth, auth rate limit, tag schema). They move to `useTestDb()`, lose the `.db` in their names and pass as before.
- Isolation gets its own tests, at the helper's seam:
  - a row written in one test is gone in the next
  - two files in parallel don't see each other's rows
  - a test without `useTestDb()` that touches the database fails with the message naming the helper
  - the database is gone after the file finishes
- The Playwright fixture is proven by an e2e test that uses it: the browser is signed in as a new anonymous user, and the user no longer exists after the test.
- Prior art: the current db global setup (migrations once) and setup file (`reset` per test, close the pool after the file); Epic Stack's per-worker database and user-per-test fixtures (links in `docs/research/testing-against-real-postgres.md`).

## Out of Scope

- CI (no GitHub Actions workflow yet).
- Cleaning up databases left behind by a crashed or killed run.
- Postgres speed tuning for tests (turning off durability settings).
- A `.claude/rules/testing.md` file. Revisit once there are enough tests to see what agents get wrong.
- A separate database or server for Playwright.

## Further Notes

- **Overlap with the sbxenv branch:** the sandbox kit's Postgres startup hook creates `plantbook_test`. Once this lands, it no longer needs to. The plan there to give Mac and sandbox their own `.env.local` fits this spec: tests follow whatever server `.env.local` points at.
- The Mac role needs `CREATEDB` (`ALTER ROLE plantbook CREATEDB`). The sandbox role is already a superuser.
- Research behind these choices: `docs/research/testing-against-real-postgres.md`. Section 5 of that doc predates this grilling. Where they differ, this spec wins (per-file databases now rather than later, no separate e2e database).
