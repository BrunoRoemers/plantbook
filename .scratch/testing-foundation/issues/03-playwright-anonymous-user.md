# 03: Sign Playwright tests in as a new anonymous user

**What to build:** A Playwright test that asks for the fixture gets a browser signed in as its own new anonymous user, so parallel e2e tests never see each other's data. The user and their data are deleted afterwards, so e2e runs don't pile up rows in the dev database. Playwright keeps using the dev server and dev database. See `../spec.md`.

**Blocked by:** None (can start immediately)

**Status:** ready-for-agent

- [ ] The fixture creates a new user through Better Auth's anonymous sign-in and signs the test's browser in as that user.
- [ ] After the test, whether it passed or failed, the user is deleted, which cascades to their data.
- [ ] A test that doesn't ask for the fixture creates no user. The existing home page test stays as it is.
- [ ] An e2e test proves that the browser is signed in as a new anonymous user, and that the user no longer exists after the test.
- [ ] Two tests running in parallel get different users.
- [ ] `npm run test:e2e` and `npm run check` pass.
