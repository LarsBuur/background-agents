# LARS_README: operating notes for this fork

Personal notes on running Open-Inspect at https://agents.dreamplan.io. Not a contribution doc.

## Deployment

Merging to `main` deploys nothing. Every deploy is manual, from the repo root on Node 24 with
Terraform 1.17 or newer:

```bash
export PATH="$HOME/.nvm/versions/node/v24.21.0/bin:$PATH"
npm ci
scripts/deploy-dreamplan.sh
```

The script backs up D1 to `~/dreamplan-backups`, runs `terraform apply` (which asks first), deploys
the Workers and D1 migrations, then builds and deploys the Vercel web app. It stops at the first
failure. To rerun part of it, name the steps: `scripts/deploy-dreamplan.sh workers web`.

`nvm use 24` alone may not be enough, because Homebrew's Node can come first in `PATH`. The script
refuses to run on the wrong version.

## Settings

Two gitignored files hold the settings, and both contain secrets:

- `terraform/environments/dreamplan/terraform.tfvars` has the infrastructure settings: API tokens,
  Modal, the app name and the custom domain.
- `deploy.env` has the Worker settings: sign-in, allowed users, bots and encryption keys. See
  `scripts/cloudflare-deploy/deploy.env.example`.

The app name, custom domain, deployment name and `enable_*_bot` values appear in both and must
match. To change who can sign in, edit `ALLOWED_USERS` or `ALLOWED_EMAIL_DOMAINS` in `deploy.env`
and run `scripts/deploy-dreamplan.sh workers`.

Model provider keys are in neither file. Connect them in the app under Settings > Model Providers.

## Upstream sync

Origin is `LarsBuur/background-agents`. Upstream is `open-inspect/background-agents`.

Merge `upstream/main` on a branch and open a PR. Merge that PR with a merge commit, never a squash,
or the next sync loses its common ancestor and conflicts everywhere. Commit the merge itself with
`--no-verify`, since the pre-commit hook runs out of memory on large merges.

`terraform/environments/dreamplan` only wraps upstream's `modules/cloudflare-environment`. Keep
fork-only resources there and leave the modules and `terraform/environments/production` as upstream
has them. The one exception is the Cloudflare provider version in the module's `versions.tf`.

## Modal deploy gotcha (resolved)

If `terraform/modules/modal-app/scripts/deploy.sh` fails with
`ModuleNotFoundError: No module named 'pydantic'` or `No module named 'sandbox_runtime'`:

The `.venv` at `packages/modal-infra/.venv` is stale — most likely because the repo was moved on
disk (`~/Documents/background-agents` → `~/code/background-agents`). uv's shebang/`.pth` files
inside the venv still point at the old path.

Fix:

```bash
cd packages/modal-infra
rm -rf .venv
uv sync --frozen
```

Then re-run `terraform apply`.

The earlier PYTHONPATH workaround in `deploy.sh` was treating the symptom; it has since been
reverted.

## How agent sessions actually work (the 33-minute gotcha)

**The agent's conversation history is NOT stored in the Open-Inspect session Durable Object.**

The DO stores the _event stream_ (chat transcript) only for displaying in the web UI. The agent's
actual conversation context lives inside the coding agent (OpenCode) running inside the Modal
sandbox.

`packages/sandbox-runtime/src/sandbox_runtime/bridge.py:187` —

```python
self.opencode_session_id: str | None = None
# cached at: tempfile.gettempdir() / "opencode-session-id"
```

When a new prompt arrives and `opencode_session_id is None`, the bridge creates a brand-new OpenCode
session with zero history.

### The failure mode

1. You open `https://agents.dreamplan.io/session/<id>`, agent does work, edits files in the sandbox.
2. "Execution complete." Sandbox idle.
3. After **10 minutes** (`SANDBOX_INACTIVITY_TIMEOUT_MS = 600000` in
   `packages/control-plane/src/types.ts:92`), Modal kills the sandbox. Sandbox FS is destroyed —
   that takes:
   - Your uncommitted file edits
   - The OpenCode session ID (lives in tmpfs)
   - The OpenCode message log (lives in sandbox FS)
4. You come back to the same URL hours later, type a follow-up. Web UI looks continuous because the
   _transcript_ survived in the DO.
5. Control plane spawns a **fresh sandbox**, fresh git clone, fresh bridge.
   `opencode_session_id = None`. New OpenCode session = zero history.
6. `next dev` regenerates `next-env.d.ts` in the new sandbox — this is _the only_ diff the new agent
   sees.
7. You ask it to PR your earlier work. It PRs `next-env.d.ts`.

### Mitigations

**Behavioral (no code change):**

- Bump `SANDBOX_INACTIVITY_TIMEOUT_MS` to 1h+ for the control-plane worker if your work has pauses.
- When you return to a session after a long pause, first ask the agent to `git status` and show the
  working tree. If it's clean and you expected diffs, the sandbox was reaped — recover via `git log`
  / `git reflog` rather than re-prompting.
- Tell the agent in `CLAUDE.md` / `AGENTS.md` to commit WIP after each meaningful step before
  reporting done.

**Structural (TODO if this keeps biting):**

1. **WIP commit on sandbox shutdown** — easiest, biggest win. In the lifecycle manager's
   idle-timeout path: `git add -A && git commit -m "wip(<session>)"` to a session-scoped branch. On
   respawn: `git checkout` that branch. Solves the lost-file-edits half. ~30 lines.

2. **Replay-from-DO** — on respawn, fetch the recent N user/assistant messages from the session DO
   and feed them as a synthetic conversation seed to the new OpenCode session. Loses tool calls but
   gives the agent some context.

3. **Persist OpenCode session storage to R2** — bigger lift. Would need to upload OpenCode's storage
   dir before shutdown and restore it on respawn.

Removed upstream: there used to be a `SnapshotStore` in modal-infra that captured sandbox state, but
it was deleted in commit `70f071b` ("remove unused Modal volume and dead SnapshotStore registry").
Don't try to revive it — better to use the simpler git-WIP-commit approach above.

## Useful IDs and URLs

- Web URL: https://agents.dreamplan.io
- Control plane: https://open-inspect-control-plane-dreamplan.wizflow.workers.dev
- Modal app: `open-inspect` (workspace `larsbuur`)
- Modal health: https://larsbuur--open-inspect-api-health.modal.run

`terraform -chdir=terraform/environments/dreamplan output verification_commands` prints health
checks.

## Local scratch files

- `notes.txt`, `notes2.md` — gitignored, contain secrets. Do **not** ever commit. Rotate anything in
  them if the file leaves your machine.
- `terraform.tfvars` — gitignored, contains all production secrets. Backed by the values in
  `notes.txt`.
