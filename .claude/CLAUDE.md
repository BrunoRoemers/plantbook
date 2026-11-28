# PlantBook

PlantBook connects gardeners through the plants they grow and give away: QR tags on spots → plant timelines → gifting → friends start growing too. We find out what works by trying things, so docs stay short and are hypotheses, not contracts.

## Docs
- `docs/ideas/`: raw input from Bruno. Read, never rewrite.
- `GLOSSARY.md`: domain vocabulary. Use its terms in code, UI copy and URLs.
- `docs/domain-model.md`: data model. Where its vocabulary differs from `GLOSSARY.md`, the glossary wins.
- `docs/adr/NNNN-*.md`: choices that are costly to reverse.

## Workflow
We follow Matt Pocock's skills (`mattpocock-skills` plugin). Not sure which skill fits? Run `/ask-matt`.
1. `/grill-with-docs` sharpens an idea and records ADRs as it goes. When a question needs running code to answer, detour through `/prototype`.
2. `/to-spec`, then `/to-tickets` if the build takes more than one session.
3. `/implement` per ticket: it drives `/tdd` and ends with `/code-review`. `/clear` between tickets.
4. `/retro` after a build, to improve this setup.

## Rules
- Mobile-first: tags get scanned outside, on any phone.
- No account required for anything a tag holder does.

## Commands
- `npm run dev`: http://localhost:3000
- `npm run check`: typecheck + lint + Vitest
- `npm run test:e2e`: Playwright tests in `e2e/` at iPhone 13 size (starts the dev server if needed)

## Agent skills

### Issue tracker

Local markdown under `.scratch/<feature>/`. See `docs/agents/issue-tracker.md`.

### Triage labels

The five default roles, written as a `Status:` line in each issue file. See `docs/agents/triage-labels.md`.

### Domain docs

Single-context: one `GLOSSARY.md` at the repo root + `docs/adr/`. See `docs/agents/domain.md`.

## Next.js
@../AGENTS.md
