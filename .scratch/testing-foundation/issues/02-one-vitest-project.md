# 02: Merge the two Vitest projects into one

**What to build:** One Vitest setup where a test's name and location don't change how it runs. What a test needs is visible in the file itself: `useTestDb()` for a database, a comment at the top for a fake browser. See `../spec.md`.

**Blocked by:** 01 (Give each database test file its own database with `useTestDb()`)

**Status:** ready-for-agent

- [ ] There is one Vitest project, with `node` as the default environment. The `unit`/`db` split is gone.
- [ ] No test file uses the `.db.test.ts` naming, and no config refers to it.
- [ ] Tests that render a component start with `// @vitest-environment jsdom`. Other tests run in Node.
- [ ] Playwright tests are still excluded from Vitest.
- [ ] All existing tests run and pass, with their assertions unchanged.
- [ ] `npm run check` passes.
