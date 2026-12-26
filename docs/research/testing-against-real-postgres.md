2026-12-11

# Testing against a real Postgres: good idea or antipattern?

**Question:** In the Next.js / NestJS (TypeScript/Node) ecosystem, is it a good idea to run tests against a real Postgres database, or is that an antipattern? What is the best-practice way to do it, and what does that mean for PlantBook (Next.js 16, Drizzle 0.45, `pg`, Vitest 5, Playwright, Vercel + Neon)?

**Short answer:** Not an antipattern. The experienced voices below agree that the database is part of your app, not an external service, and that integration tests should hit the same engine as production. The real antipatterns are mocking the ORM, swapping in a different engine (SQLite, pg-mem) and letting tests share mutable data.

Sources were read from their primary repos or docs. Some sites (kentcdodds.com, martinfowler.com, vitest.dev, docs.nestjs.com) are blocked by the sandbox network policy, so their content was read from the source repo behind the site (noted where it applies).

## 1. Real DB vs mocks vs fakes: where each voice lands

| Voice | Position | Source |
|---|---|---|
| Kent C. Dodds | "Write tests. Not too many. Mostly integration." The biggest lever for more integration tests is to "stop mocking so much stuff. When you mock something you're removing all confidence in the integration between what you're testing and what's being mocked." | [write-tests](https://kentcdodds.com/blog/write-tests) (read from [repo source](https://github.com/kentcdodds/kentcdodds.com/blob/main/services/site/content/blog/write-tests.mdx)) |
| Kent C. Dodds | Mocking trades confidence for something else. Speed alone is a bad reason: "trading confidence for a minute or two faster test suite is a bad trade". He mocks network calls in UI tests, but in E2E he avoids mocking anything except fake versions of third-party services such as payments. | [the-merits-of-mocking](https://kentcdodds.com/blog/the-merits-of-mocking) ([source](https://github.com/kentcdodds/kentcdodds.com/blob/main/services/site/content/blog/the-merits-of-mocking.mdx)) |
| Kent C. Dodds | The trophy is meant for "an individual codebase" and "definitely has applicability in backends", at least for monoliths. | [testing-trophy-and-testing-classifications](https://kentcdodds.com/blog/the-testing-trophy-and-testing-classifications) ([source](https://github.com/kentcdodds/kentcdodds.com/blob/main/services/site/content/blog/the-testing-trophy-and-testing-classifications.mdx)) |
| Epic Stack (Kent) | Vitest runs against a real database file. Each worker gets its own copy (`data.${VITEST_POOL_ID}.db`), restored from a migrated `base.db` before every test. The engine is SQLite only because **production is SQLite** (LiteFS), so the tests still use the production engine. | [db-setup.ts](https://github.com/epicweb-dev/epic-stack/blob/main/tests/setup/db-setup.ts), [global-setup.ts](https://github.com/epicweb-dev/epic-stack/blob/main/tests/setup/global-setup.ts), [ADR 003 SQLite](https://github.com/epicweb-dev/epic-stack/blob/main/docs/decisions/003-sqlite.md) |
| Yoni Goldberg (nodejs-integration-tests-best-practices) | "Use the same DB product that is being used in production", tuned for speed. Memory-only engines like SQLite are "likely to be even slower in a multi-process testing mode" and add "noise due to unsupported features". Stubbing the DB layer: "Cutting off few seconds does not justify the greatly decreased risks coverage". | [Section 2.4 "Optimize your real DB for testing, Don't fake it"](https://github.com/testjavascript/nodejs-integration-tests-best-practices#%EF%B8%8F-4-optimize-your-real-db-for-testing-dont-fake-it) |
| Matt Pocock (TDD skill used by this repo) | Mock "at system boundaries only", listing "Databases (sometimes - prefer test DB)". Never mock "your own classes/modules". Also: verify through the interface, not through a side channel ("querying the database instead of using the interface"). | [tdd/mocking.md](https://github.com/mattpocock/skills/blob/main/skills/engineering/tdd/mocking.md), [tdd/tests.md](https://github.com/mattpocock/skills/blob/main/skills/engineering/tdd/tests.md), [tdd/SKILL.md](https://github.com/mattpocock/skills/blob/main/skills/engineering/tdd/SKILL.md) |
| Prisma docs | Two tiers: unit tests mock Prisma Client to test logic in isolation; integration tests run against a real database in Docker. | [unit-testing](https://www.prisma.io/docs/orm/prisma-client/testing/unit-testing), [integration-testing](https://www.prisma.io/docs/orm/prisma-client/testing/integration-testing) |
| Drizzle docs | Ship `reset()` in drizzle-seed "for example, in your test suites"; on Postgres it runs `TRUNCATE ... CASCADE` on all tables. This assumes a real database. | [seed-overview#reset-database](https://orm.drizzle.team/docs/seed-overview#reset-database) |
| Testcontainers | Exists to give tests "throwaway instances of common databases" in Docker. The Postgres module has `snapshot()`/`restoreSnapshot()` for fast resets. | [testcontainers-node](https://github.com/testcontainers/testcontainers-node/blob/main/docs/index.md), [postgresql module](https://github.com/testcontainers/testcontainers-node/blob/main/docs/modules/postgresql.md) |
| Martin Fowler / Ham Vocke | Not verified: martinfowler.com is blocked from this sandbox. "The Practical Test Pyramid" is widely cited on this topic. Read it before quoting it. | [practical-test-pyramid](https://martinfowler.com/articles/practical-test-pyramid.html) |

### The fakes, judged against this repo

- **SQLite in tests, Postgres in prod:** rule it out. ADR 0002 picks Postgres *because* the domain model needs partial unique indexes and exclusion constraints with `btree_gist` ([0002-stack.md](../adr/0002-stack.md)). SQLite has neither, so the most important invariants would go untested. Yoni flags unsupported-feature noise ([2.4](https://github.com/testjavascript/nodejs-integration-tests-best-practices#%EF%B8%8F-4-optimize-your-real-db-for-testing-dont-fake-it)). Epic Stack only gets away with SQLite because production is SQLite too.
- **pg-mem:** "an experimental in-memory emulation". "No native extension is implemented", "Indices implementations are basic" and there is no timezone support ([README](https://github.com/oguimbal/pg-mem)). The `btree_gist` migrations would not run.
- **PGlite:** real Postgres compiled to WASM, with `btree_gist` in its contrib set ([contrib](https://github.com/electric-sql/pglite/tree/main/packages/pglite/src/contrib)). But "PGlite is single user/connection" ([README](https://github.com/electric-sql/pglite#limitations)). You would need either a different Drizzle driver than production (`drizzle-orm/pglite`) or `pglite-socket`, whose multiplexer "is different from a normal Postgres installation, so not all use cases are guaranteed to work" ([pglite-socket](https://github.com/electric-sql/pglite/blob/main/docs/docs/pglite-socket.md)). It is a reasonable fallback where no Postgres can be installed. PlantBook has real Postgres on the Mac and in the sandbox, so it buys nothing.
- **Mocking `db` / the ORM:** every source above puts this below a real DB for code whose behavior *is* the query. Mocks are still fine for pure logic that happens to receive data.

## 2. Implementation patterns

### Where Postgres comes from

| Option | Pros | Cons | Source |
|---|---|---|---|
| Local / sandbox Postgres (what PlantBook has) | No Docker. Starts instantly. Same major version as Neon (18) | Every dev must install it. Version drift is possible | [ADR 0002](../adr/0002-stack.md), [README](../../README.md#database) |
| docker-compose, started from Vitest globalSetup | One file for dev and CI. Yoni's recommendation: keep it running locally, tear it down only in CI. Restarting it on every run is "likely to be 20x slower" | Needs Docker, which ADR 0002 says "No Docker" to | [Yoni 2.1-2.3](https://github.com/testjavascript/nodejs-integration-tests-best-practices#section-2-infrastructure-and-database-setup) |
| Testcontainers | Self-contained: `npm test` is enough. `snapshot()` creates a `migrated_template` database with `CREATE DATABASE ... WITH TEMPLATE` and restores it. `withReuse()` keeps containers between runs | Needs Docker. Container start cost on every cold run | [postgresql-container.ts](https://github.com/testcontainers/testcontainers-node/blob/main/packages/modules/postgresql/src/postgresql-container.ts), [containers.md (reuse)](https://github.com/testcontainers/testcontainers-node/blob/main/docs/features/containers.md) |
| GitHub Actions service container | Official, simple: `services: postgres: image: postgres` with a `pg_isready` health check, mapped to `localhost:5432` for jobs on the runner | CI only | [GitHub docs](https://docs.github.com/en/actions/tutorials/use-containerized-services/create-postgresql-service-containers) |

Speed knobs for a test-only cluster: a RAM-backed data dir, `fsync=off`, `synchronous_commit=off` and `full_page_writes=off` are documented Postgres "non-durable settings" ([Postgres docs](https://www.postgresql.org/docs/current/non-durability.html)). Yoni measured a 20-40% gain from such flags, but only a slight gain from tmpfs on its own ([2.4](https://github.com/testjavascript/nodejs-integration-tests-best-practices#%EF%B8%8F-4-optimize-your-real-db-for-testing-dont-fake-it), [2.5](https://github.com/testjavascript/nodejs-integration-tests-best-practices#%EF%B8%8F-5-store-test-data-in-ram-folder)).

### Schema: run the real migrations

- Build the test schema with the production mechanism (migrations), once, in global setup. Do not use an ORM "sync"/push ([Yoni 2.6](https://github.com/testjavascript/nodejs-integration-tests-best-practices#%EF%B8%8F-6-build-the-db-schema-using-migrations-ensure-it-happens-only-once-in-dev), [6.7](https://github.com/testjavascript/nodejs-integration-tests-best-practices#%EF%B8%8F-7-install-the-db-schema-using-the-same-technique-like-production)).
- Epic Stack skips migrations when `base.db` is newer than the schema file ([global-setup.ts](https://github.com/epicweb-dev/epic-stack/blob/main/tests/setup/global-setup.ts)).
- PlantBook already does this: `src/test/db-global-setup.ts` runs Drizzle's `migrate()` over the `drizzle/` folder before the db project.

### Isolation strategies

| Strategy | How | Trade-offs | Who |
|---|---|---|---|
| Truncate before/after each test | `reset(db, schema)` = `TRUNCATE ... CASCADE` | Simple, and tests see clean tables. Unsafe if workers share one DB, because one worker wipes another's data. Cost grows with table count | [Drizzle](https://orm.drizzle.team/docs/seed-overview#reset-database), [Prisma integration guide](https://www.prisma.io/docs/orm/prisma-client/testing/integration-testing) (deleteMany/TRUNCATE), [Yoni 6.4](https://github.com/testjavascript/nodejs-integration-tests-best-practices#%EF%B8%8F-4-important-choose-a-clear-data-clean-up-strategy-after-all-recommended-or-after-each) |
| No cleanup per test; each test owns its records, with unique values given random suffixes | Tests never assume empty tables | Works natively in parallel and keeps realistic dirty data. Assertions must target specific rows. Yoni's recommended default | [Yoni 6.1](https://github.com/testjavascript/nodejs-integration-tests-best-practices#%EF%B8%8F-1-important-each-test-should-act-on-its-own-records-only), [6.4](https://github.com/testjavascript/nodejs-integration-tests-best-practices#%EF%B8%8F-4-important-choose-a-clear-data-clean-up-strategy-after-all-recommended-or-after-each), [6.5](https://github.com/testjavascript/nodejs-integration-tests-best-practices#%EF%B8%8F-5-add-some-randomness-to-unique-fields) |
| Transaction per test, rolled back | Open a tx, hand it to the code under test, roll back at the end | Fast, but Yoni rejects it: it couples tests to internals and complicates code that opens its own transactions. In PlantBook, app code imports a module-level pooled `db`, and Better Auth holds its own handle. Both would have to be rerouted onto one connection. Drizzle nests transactions as savepoints, which helps a little | [Yoni 6.4 "Alternatives"](https://github.com/testjavascript/nodejs-integration-tests-best-practices#%EF%B8%8F-4-important-choose-a-clear-data-clean-up-strategy-after-all-recommended-or-after-each), [Drizzle transactions](https://orm.drizzle.team/docs/transactions) |
| Database per worker, cloned from a migrated template | Migrate a `*_template` DB once. For each worker, run `CREATE DATABASE app_test_N TEMPLATE app_template` and point `DATABASE_URL` at it, then truncate or re-clone per test or file | Full parallelism with real Postgres. Catch: Postgres refuses to copy a template while "other sessions" are connected to it | Epic Stack's per-worker pattern (file copy); Testcontainers `snapshot()` (template DB); [Postgres template DBs](https://www.postgresql.org/docs/current/manage-ag-templatedbs.html) |
| Schema per worker | `search_path` per worker | Works, but Drizzle migrations and Better Auth assume the default schema. Not seen recommended by the primary sources above | (no primary source found) |

### Parallelism with Vitest 5

- Vitest runs files in parallel by default. The docs name a shared database as the reason to set `fileParallelism: false` ([Parallelism guide](https://vitest.dev/guide/parallelism), [fileParallelism](https://vitest.dev/config/fileparallelism)). Source: [docs repo](https://github.com/vitest-dev/vitest/blob/main/docs/guide/parallelism.md).
- `process.env.VITEST_POOL_ID` tells workers apart ([setupFiles](https://vitest.dev/config/setupfiles)). In **Vitest 5** pool and worker ids are 1-based. The migration guide calls out "a per-worker database name" as logic to update ([Migrating to Vitest 5](https://vitest.dev/guide/migration#vitest-5)).
- Within a file, tests run sequentially unless you mark them `concurrent`. With concurrent tests, `beforeEach` hooks can overlap, so a truncate-per-test setup breaks ([Parallelism guide](https://vitest.dev/guide/parallelism)).
- Fixtures can be `scope: 'worker'` or `scope: 'file'` (since 3.2), which suits a per-worker DB handle ([test-context#fixture-scopes](https://vitest.dev/guide/test-context#fixture-scopes)).
- Gotcha, from Epic Stack: set `DATABASE_URL` before the DB client module is imported. Its setup file uses a dynamic `import()` for that reason ([db-setup.ts](https://github.com/epicweb-dev/epic-stack/blob/main/tests/setup/db-setup.ts)). PlantBook's `src/db/index.ts` creates the `Pool` at import time.

### CI

GitHub Actions service container, as in the [official guide](https://docs.github.com/en/actions/tutorials/use-containerized-services/create-postgresql-service-containers). Pin the image to `postgres:18` to match Neon (ADR 0002), add the `pg_isready` health check, map `5432:5432` and set `DATABASE_URL` for the job. PlantBook has no test workflow yet: `.github/workflows/` only has the Neon branch cleanup.

## 3. Framework specifics

### Next.js (App Router)

- The Next.js docs define unit, component, integration and E2E tests. For `async` Server Components they recommend E2E over unit tests, because "Vitest currently does not support them" ([Testing guide](https://nextjs.org/docs/app/guides/testing), [Vitest guide](https://nextjs.org/docs/app/guides/testing/vitest); read from `node_modules/next/dist/docs/01-app/02-guides/testing/` for 16.4.6). The docs say nothing about databases.
- Inference (no primary source): put DB-touching behavior in plain async functions (`src/lib/*`, domain modules) and test them in Vitest against Postgres. Keep server actions and route handlers thin adapters for auth, cookies, `revalidatePath` and redirects, and cover them through Playwright. Route handlers can also be called directly with a `Request` in Vitest when they need no request-scoped APIs.
- Playwright: Epic Stack creates the user per test through a fixture and "auto-delete[s] the user at the end of your test" to keep the DB clean and tests isolated ([docs/testing.md](https://github.com/epicweb-dev/epic-stack/blob/main/docs/testing.md)). PlantBook's `playwright.config.ts` starts `npm run dev`, which loads `.env.local`, so e2e tests currently write to the **dev** database.

### NestJS (for completeness)

- `Test.createTestingModule({...}).compile()` builds a module, and `.overrideProvider(X).useValue(...)` swaps a provider. The docs' own example is "you can mock a database service instead of connecting to a live database" ([Testing](https://docs.nestjs.com/fundamentals/testing), [source](https://github.com/nestjs/docs.nestjs.com/blob/master/content/fundamentals/unit-testing.md)).
- The Nest docs show how to override but take no position on real vs mock DB. Combined with the sources above, a common pattern is to compile the real module with the real DB provider pointed at the test database, and override only true boundaries such as mail, payments or the clock. Use `overrideProvider` for the DB only in unit tests of pure service logic.

## 4. Genuine antipatterns

1. **Mocking the ORM or the `db` module** for code whose behavior is the query or constraint. You test the mock, not the SQL ([Kent](https://kentcdodds.com/blog/write-tests), [Yoni 2.4](https://github.com/testjavascript/nodejs-integration-tests-best-practices#%EF%B8%8F-4-optimize-your-real-db-for-testing-dont-fake-it), [Matt](https://github.com/mattpocock/skills/blob/main/skills/engineering/tdd/mocking.md)).
2. **A different engine in tests** (SQLite or pg-mem when production is Postgres). See section 1.
3. **Shared mutable state:** global seed data that tests mutate ("Domino effect", "mystery guest") ([Yoni 6.1](https://github.com/testjavascript/nodejs-integration-tests-best-practices#%EF%B8%8F-1-important-each-test-should-act-on-its-own-records-only)). Or parallel workers truncating one shared DB ([Yoni 6.4](https://github.com/testjavascript/nodejs-integration-tests-best-practices#%EF%B8%8F-4-important-choose-a-clear-data-clean-up-strategy-after-all-recommended-or-after-each)).
4. **Schema from `push`/sync instead of migrations**: this skips the path production takes ([Yoni 6.7](https://github.com/testjavascript/nodejs-integration-tests-best-practices#%EF%B8%8F-7-install-the-db-schema-using-the-same-technique-like-production)).
5. **Pointing tests at a non-test database** (dev or prod). Playwright in PlantBook does this today.
6. **Asserting through a side channel** (raw SELECT) when a public interface exists ([Matt, tdd/tests.md](https://github.com/mattpocock/skills/blob/main/skills/engineering/tdd/tests.md)). Schema tests such as `tag.db.test.ts` are the exception: there the table *is* the interface.

## 5. Recommendation for PlantBook

Keep testing against real Postgres. The repo's current setup is already the textbook version for its size:

- A `db` Vitest project (`*.db.test.ts`) and a separate jsdom `unit` project (`vitest.config.mts`).
- Real `drizzle/` migrations applied once in `globalSetup`.
- `reset()` (TRUNCATE CASCADE) before each test, and `fileParallelism: false` so files cannot wipe each other's data.
- The same driver (`pg`) and major version (18) as production, with no Docker, as ADR 0002 says.

Changes worth making, in order, when the need shows up:

1. **Now (cheap):** add a GitHub Actions workflow that runs `npm run check` with a `postgres:18` service container. `.env.test` already points at `localhost:5432`, so it only needs matching credentials.
2. **Now (cheap):** give Playwright its own database (for example `plantbook_e2e`, migrated before the run, with env set in `webServer.env`) instead of the dev DB. Each e2e test should create and delete its own data, as Epic Stack does.
3. **When the db project gets slow (several seconds, many files):** switch to a database per Vitest worker. In global setup, migrate `plantbook_test_template`, then `CREATE DATABASE plantbook_test_${VITEST_POOL_ID} TEMPLATE plantbook_test_template` (ids are 1-based in Vitest 5). Set `DATABASE_URL` in the setup file *before* `@/db` is imported (dynamic import, as Epic Stack does), keep `reset()` per test, and drop `fileParallelism: false`. Close every connection to the template before cloning.
4. **Optional:** turn off durability for the sandbox test cluster (`fsync=off`, `synchronous_commit=off`, `full_page_writes=off`) in the sandbox kit's `postgres` startup. Never do this on the Mac's main cluster if it holds real data.
5. **Skip:** Testcontainers, docker-compose (ADR 0002 says no Docker), transaction-rollback isolation (fights the module-level pool and Better Auth), SQLite, pg-mem and PGlite.

For server actions and route handlers: put the logic in `src/lib` and test it in the db project. Leave the action as a thin wrapper and cover it with one Playwright flow.

## Open questions

- How fast is the db project today? It could not be run here: `vitest` fails to load its native rolldown binding in the sandbox, probably because `node_modules` was installed on macOS. Measure before adopting per-worker databases.
- Should CI also run e2e (needs `next build`/`next start` plus a migrated DB), or only `npm run check`?
- Should CI run tests against a Neon branch, to catch Neon-specific behavior such as the pooler? That costs latency and couples CI to Neon. It could be a separate smoke check against the preview deployment.
- When exclusion constraints land in custom SQL migrations, should their tests assert the exact Postgres error (SQLSTATE `23P01`) rather than a generic `rejects.toThrow()`?
- Yoni's "never clean, unique data per test" vs the current "truncate per test": which gives better tests here as the domain grows?
- Fowler / Vocke's "Practical Test Pyramid" could not be fetched from this sandbox. Verify before quoting it in an ADR.
