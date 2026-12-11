# Sandbox kit

Moving sandbox setup from `.claude/rules/sandbox/setup.sh` (runs every session) to `sbxenv.yaml` + the kit in `.sandbox/kit/plantbook/` (built once, baked in). `sbx env` is experimental, so treat all of this as a hypothesis.

## Rules

- Add something to the kit only after a fresh sandbox proves it's missing. No speculative workarounds.
- Re-read the files on disk before editing: Bruno edits them between steps.
- No hardcoded host paths. Pass them in from `sbxenv.yaml` (e.g. `${{ env.fileDir }}`) as kit args.
- Don't edit `setup.sh` without Bruno's explicit yes (see `.claude/rules/sandbox/setup.md`).
- `sbx` runs on the Mac only. The agent writes files, Bruno runs and reports back.
- Kit changes apply only to a new sandbox: `sbx stop plantbook-env && sbx env rm`, then `sbx env run`.

## Requirements

| Requirement | Status | How |
|---|---|---|
| Separate `node_modules` and `.next` from the Mac's | Done, proven | `volume@1` under the workspace. Writes stay off the host and survive restarts |
| No hardcoded paths | Done, proven | `workspace` kit arg fed from `${{ env.fileDir }}`. `kit.env.WORKSPACE_DIR` fails with `agent: claude` |
| Node matches `engines` | Done, proven | Official tarball in `plantbook.dockerfile`, plus `libatomic1` (the sandbox lacks it). Version is pinned in the kit and in `package.json` |
| Dependencies installed | Open | Not checked yet |
| Postgres 18 with dev and test DBs | Open | Not checked yet |
| Playwright Chromium launches | Open | Not checked yet |
| Ready from the first session | Partly | Node is baked in. The rest still depends on the items above |
| Config in the repo, agent can't change what runs on the host | Done | `sbxenv.yaml` at the repo root is mounted read-only. The kit folder is still writable by the agent |
| Sandbox only | Done | Kits only apply inside the sandbox |

Host prerequisite found along the way: Docker Desktop needs the containerd image store (or a `docker-container` buildx builder) to build local kits.

## Next steps

Run each in a fresh `plantbook-env` with `setup.sh` disabled. Stop at the first failure and make that the next slice.

1. `npm ci`: decide whether dependencies are the agent's job or a startup hook.
2. `npm run check`: likely fails on Postgres. Bake in Postgres 18, create the DBs in an `install` hook, start it in a `startup` hook.
3. `npm run test:e2e`: bake in Chromium pinned to the Playwright version in `package.json`. The published `sbx/playwright` mixin is 1.61.1 and we're on 1.65.1.
4. Once all three pass, decide what's left of `setup.sh` (delete it or keep a check) and update `.claude/rules/sandbox/setup.md`.
5. Later, if it matters: pin the agent (`agent: claude` resolves to `docker.io/sbx/claude:latest`), and protect the kit folder from agent edits.

## Docs

- [Environment files](https://docs.docker.com/ai/sandboxes/configuration/environment-files/): `sbxenv.yaml`, kit args, `${{ env.fileDir }}`, plan and approval
- [Customize with kits](https://docs.docker.com/ai/sandboxes/customize/): what kits are
- [Use kits](https://docs.docker.com/ai/sandboxes/customize/use-kits/): published workloads and mixins, local kits
- [Author a kit](https://docs.docker.com/ai/sandboxes/customize/author/): descriptor and Dockerfile layout
- [Tool mixin tutorial](https://docs.docker.com/ai/sandboxes/customize/author/tool-mixins/): the two-stage `FROM scratch` Dockerfile our kit follows
- [Kit spec v3](https://github.com/docker/sandbox-kit-spec/blob/main/docs/spec/SPEC-v3.md): args, `buildArg`, when variables resolve
- Capabilities: [volume@1](https://github.com/docker/sandbox-kit-spec/blob/main/docs/spec/capabilities/com.docker.sandbox/volume@1.md), [lifecycle@1](https://github.com/docker/sandbox-kit-spec/blob/main/docs/spec/capabilities/com.docker.sandbox/lifecycle@1.md) (install and startup hooks), [network-policy@1](https://github.com/docker/sandbox-kit-spec/blob/main/docs/spec/capabilities/com.docker.sandbox/network-policy@1.md)
- [Build exporters](https://docs.docker.com/go/build-exporters/): the containerd image store error when building local kits
