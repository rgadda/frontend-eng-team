# Setting up the frontend-team pipeline globally

As of plugin v0.8.0, the default install is **one command, no per-repo
scaffolding**. The plugin ships commands, roles, orchestrators, the JSONL
memory helper, stack conventions, subagents, and skills — all plugin-scoped
and auto-namespaced as `/frontend-team:*`.

The legacy `ft-bootstrap` script still exists for three use cases only:
Copilot paste workflow, per-repo version pinning, and convention overrides.

---

## Prerequisites

- Claude Code CLI installed and working
- `git` available on your `PATH`

---

## Step 1 — Install the plugin globally (once per machine)

From any directory, run:

```bash
# Register the marketplace at the user scope so every repo picks it up
claude plugin marketplace add https://github.com/rgadda/frontend-eng-team.git --scope user

# Install the plugin at the user scope
claude plugin install frontend-team@frontend-team-marketplace --scope user
```

### Alternative — local checkout (for framework developers)

If you are iterating on this repo directly, point the marketplace at your
local checkout instead of GitHub. Every `git pull` (or local edit) is picked
up immediately with no push required:

```bash
claude plugin marketplace add /absolute/path/to/frontend-eng-team --scope user
claude plugin install frontend-team@frontend-team-marketplace --scope user
```

### Pinning a version

To pin a specific version instead of tracking the latest:

```bash
claude plugin install frontend-team@frontend-team-marketplace@0.8.0 --scope user
```

### Verify

Open Claude Code in any directory and run:

```
/plugin list
```

You should see `frontend-team` enabled. Then:

```
/agents
```

You should see: `repo-explorer`, `frontend-reviewer`, `spec-reviewer`,
`test-runner`, `prod-readiness`, `verifier`.

---

## Step 2 — Use the pipeline

In any git repo, the plugin's commands are available without bootstrapping:

```
/frontend-team:pipeline Add a UserProfile component to the settings feature
```

The plugin provides:

- Commands, roles, and orchestrators — read from the plugin install dir via
  `${CLAUDE_PLUGIN_ROOT}`.
- JSONL memory — written to `$HOME/.claude/memory/<repo-slug>-<hash>/` via
  `${CLAUDE_PLUGIN_ROOT}/bin/append.sh`. The repo slug is
  `basename(toplevel) + sha256[:8](toplevel)` for collision-safe readability.
- Conventions — loaded from `${CLAUDE_PLUGIN_ROOT}/conventions.md`; a repo's
  `.agents/conventions.md` overrides on direct conflict if present.
- Branch artifacts — `branch-plan.md` and `branch-prd.md` are still written
  to the repo root (transient; recommend gitignoring both).

---

## Optional: legacy `ft-bootstrap` for Copilot / pinning / overrides

The `scripts/ft-bootstrap.sh` script copies repo-local scaffolding
(`.agents/roles/`, `.claude/commands/`, `.agents/conventions.md`, memory
helper, etc.) into a target repo. **Most users don't need this.** It still
exists for:

1. **GitHub Copilot in VS Code** — the Copilot paste workflow reads role
   files from `.agents/roles/*.md` in the repo. If you want Copilot to use
   the same roles as `/frontend-team:*`, run `ft-bootstrap` so the files
   are available for copy/paste.
2. **Per-repo version pinning** — freezing a specific pipeline version into
   the repo's git history (e.g., for a legacy project that must keep an
   older contract).
3. **Local convention override** — the bootstrap copies the current
   `conventions.md` into `.agents/conventions.md`, which then functions as
   the override. Edit it to deviate from the plugin default.

### Installing the bootstrap script

```bash
mkdir -p ~/bin
ln -s ~/code/frontend-eng-team/scripts/ft-bootstrap.sh ~/bin/ft-bootstrap
# Make sure ~/bin is on your PATH
```

If the team repo lives somewhere other than `~/code/frontend-eng-team`:

```bash
export FT_TEAM_REPO="/actual/path/to/frontend-eng-team"
```

### Running the bootstrap in a repo

```bash
cd /path/to/some-frontend-project
ft-bootstrap
```

The script:
- Copies `.agents/roles/`, `.agents/pipeline.md`, `.agents/memory/schema.md`,
  `.agents/memory/append.sh`, `.agents/conventions.md` into the repo.
- Copies `.claude/commands/*.md` (un-namespaced slash commands).
- Copies `AGENTS.md` (if not already customized).
- Appends `branch-plan.md`, `branch-prd.md`, `.agents/memory/*.jsonl` to
  `.gitignore` (dedupe-safe).
- Creates `.claude/settings.local.json` with an allowlist for the legacy
  repo-local memory helper.

It's **idempotent** — safe to re-run any time.

### Verifying a bootstrapped repo

In Claude Code, inside the target repo:

```
/pipeline Update the copy on the empty-state banner
```

The un-namespaced `/pipeline` command in `.claude/commands/` activates,
reads from `.agents/`, and writes memory to `.agents/memory/` (not the
plugin's `$HOME/.claude/memory/` path).

Both command sets — `/frontend-team:pipeline` (plugin) and `/pipeline`
(repo-local) — coexist. Pick whichever your workflow needs.

---

## When the plugin updates

```bash
claude plugin install frontend-team@frontend-team-marketplace --scope user
# Re-pulls the latest version
```

If you're using `ft-bootstrap`, re-run it in each repo to pull in updated
role contracts:

```bash
cd /path/to/some-frontend-project
ft-bootstrap
```

---

## Troubleshooting

**`claude plugin marketplace add` fails with "SSH authentication failed"**
- You used the `<owner>/<repo>` shorthand, which Claude Code rewrites to
  `git@github.com:...` (SSH). On a machine without GitHub SSH keys, it fails.
- Fix: use the full HTTPS URL instead:
  ```bash
  claude plugin marketplace add https://github.com/rgadda/frontend-eng-team.git --scope user
  ```
- Or point at a local path: `claude plugin marketplace add /absolute/path/to/frontend-eng-team --scope user`.

**`/plugin list` doesn't show frontend-team**
- Re-check the marketplace registration: `claude plugin marketplace list`
- If the marketplace is missing, re-run the `marketplace add` command.
- If the marketplace is present but the plugin isn't, re-run the `install` command.

**`/frontend-team:pipeline` doesn't appear in the command list**
- Start a fresh Claude Code session so the plugin reloads.
- Confirm you're inside a git repo (`git rev-parse --show-toplevel` succeeds).

**`${CLAUDE_PLUGIN_ROOT}/bin/append.sh` says "not inside a git repo"**
- Expected. Memory writes require a git toplevel to compute the repo slug.
  The pipeline degrades gracefully: role instructions continue, but no
  memory record is appended. `cd` into a git repo and re-run.

**(Legacy) `/architect` fails with "cannot find .agents/roles/architect.md"**
- The repo isn't bootstrapped and you're using the un-namespaced command.
  Either run `ft-bootstrap` to install repo-local scaffolding, or use
  `/frontend-team:architect` instead (plugin-shipped, no bootstrap needed).

---

## What you do NOT need to do (post-v0.8.0)

- ❌ Run `ft-bootstrap` unless you're specifically using Copilot, pinning, or
  convention overrides. The default plugin install is sufficient.
- ❌ Copy `agents/`, `skills/`, `commands/`, `roles/`, or `conventions.md`
  into every repo — the plugin ships them all.
- ❌ Create `.agents/memory/` in every repo — plugin memory lives at
  `$HOME/.claude/memory/`.
- ❌ Hand-edit `~/.claude/settings.json` — the plugin install CLI does it for you.
