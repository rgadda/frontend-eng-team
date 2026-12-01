# frontend-team plugin

Versioned distribution of the frontend team's multi-agent pipeline — commands,
roles, orchestrators, JSONL memory helper, stack conventions, subagents, and
skills. Install once per machine; no per-repo bootstrap required for the
default workflow.

## What ships

As of v0.8.0, the plugin is self-contained. Prior versions (≤0.4.0) shipped
only subagents + skills, with commands/roles/memory/conventions required
per-repo via `ft-bootstrap`. Those files all now live in the plugin install
directory.

### Pipeline (plugin-shipped)

| Layer | Path | Purpose |
|---|---|---|
| Orchestrators | `pipeline.md`, `pipeline-lite.md` | Full and lite pipeline flow |
| Role contracts | `roles/*.md` | PM, Architect, Implementer (+lite), Reviewer (+lite), Prod-Readiness, Verifier |
| Slash commands | `commands/*.md` | Auto-namespaced as `/frontend-team:*` |
| Memory helper | `bin/append.sh` | JSONL appends to `$HOME/.claude/memory/<slug>-<hash>/` |
| Memory schema | `memory/schema.md` | Record shape and read/write patterns |
| Conventions | `conventions.md` | Stack rules (React 18 / TS 5 / Vite / Axios / CSS Modules / Jest+RTL / Playwright); repo `.agents/conventions.md` overrides |

### Skills (run in the main context — cheapest, no child fork)

| Skill | Triggers | Purpose |
|---|---|---|
| `component-conventions` | "new component", "create hook", "refactor component", "modify feature" | React 18 + TS5 + CSS Modules + Axios + Jest/RTL playbook |
| `pr-prep` | "open PR", "ready to ship", "before I push", "PR description" | Diff hygiene, non-negotiables sweep, gates, description template |
| `pm-clarify` | "clarify", "what does the PRD say", "is this in scope", "PM question", "/pm-clarify" | Answers dev/tester questions from `branch-prd.md`; escalates a copy-paste-ready question to the human PM only when the PRD does not cover it |
| `loop-engineering` | "add self-critique", "add RCC loop", "iterate the plan", "critique its own output" | Reference for the Refine-Critique-Converge (RCC) pattern used by every role |

### Subagents (forked context, return summaries — keeps main transcript lean)

| Agent | Model | Tools | Purpose |
|---|---|---|---|
| `repo-explorer` | haiku | Read, Grep, Glob | Locate files/symbols, map a feature, find convention examples |
| `frontend-reviewer` | sonnet | Read, Grep, Glob | Diff review against `conventions.md` — CRITICAL/RECOMMENDED/OPTIONAL, includes baked-in Security + SRE basics. Explicit-invoke via `/review`. |
| `spec-reviewer` | sonnet | Read, Grep, Glob | PR description/spec review. Automatable via GitHub Actions (see `docs/spec-review-automation.md`). |
| `test-runner` | haiku | Read, Grep, Glob, Bash | Run Jest + Playwright, return summarized failures (not raw logs) |
| `prod-readiness` | haiku | Read, Grep, Glob | On-demand Security + SRE deep pass. Fires **only** when the plan carries a `sensitive:*` tag. Returns 10-item checklist + PASS/CONCERNS/BLOCK verdict |
| `verifier` | sonnet | Read, Grep, Glob, Bash | Final gate — `tsc`/`eslint`/`vite build` + **10-bucket** PASS/FAIL checklist (plan coverage, tooling, conventions, tests, constraints+structure, PR size, a11y, perf, production+security/SRE, prod-readiness handoff). FAIL expands sub-item detail. |

### Why this split

- **Skills** run in the main context with no child fork. Convention reminders,
  PRD Q&A, and pattern documentation that the orchestrator loads on demand —
  cheapest possible delivery, and they share the active conversation's context.
- **Subagents** are isolated, read-heavy roles. They fork off the main session,
  return a concise summary, and keep raw file dumps / test logs out of the main
  transcript. Cache hit rate stays high.
- **Role contracts** (PM / Architect / Implementer / Reviewer / Prod-Readiness /
  Verifier) are loaded in the main session via slash commands. They need CLAUDE.md
  inheritance (project identity) and produce work the user reviews interactively.
- **Commands** are thin wrappers that reference `${CLAUDE_PLUGIN_ROOT}/roles/<role>.md`
  and the plugin's orchestrator — no copying into the repo required.

### On-demand agents (cost discipline)

Two agents fire only when a specific condition is met, to avoid unnecessary
spawns:

- **`prod-readiness`** fires only when the Architect tagged the plan with a
  `sensitive:*` tag (`sensitive:security`, `sensitive:auth`, `sensitive:pii`,
  `sensitive:payments`, `sensitive:network`, `sensitive:reliability`). For
  normal changes, the baked-in Security + SRE basics in `frontend-reviewer` and
  the verifier gates cover the risk.
- **PM (`/frontend-team:pm`)** — main-session, not a subagent, but subject to the same skip
  discipline: it is invoked only for feature work. Bug fixes, refactors,
  chores, and docs skip PM and go straight to `/frontend-team:architect`.

### Subagent contract

Every subagent in this plugin **inlines** the CLAUDE.md conventions it needs
into its own system prompt. Subagents do not inherit CLAUDE.md or skills — if
a subagent must use a skill, it is declared in the `skills:` frontmatter
field. Each `description` carries explicit trigger keywords so the
orchestrator routes correctly and the cached prefix stays lean.

## Versioning

- Plugin version is declared in `.claude-plugin/plugin.json`.
- Bump the version on every change. Pin distributions with a version tag so
  teams upgrade deliberately.
- **Current: 0.8.0** — Phase 4 of the plugin migration. Legacy `ft-bootstrap`
  is now optional (Copilot / pinning / convention overrides only). Docs
  refreshed to reflect plugin-first install.
- **0.7.0** — Phase 3. Conventions shipped in-plugin (`conventions.md`); roles
  load the plugin default with repo `.agents/conventions.md` as override.
- **0.6.0** — Phase 2. Memory helper + JSONL relocated to
  `$HOME/.claude/memory/<repo-slug>-<hash>/` via `bin/append.sh`. No per-repo
  `.agents/memory/` needed for plugin commands.
- **0.5.0** — Phase 1. Commands, role contracts, and both orchestrators moved
  into the plugin. Plugin commands auto-namespace as `/frontend-team:*` so they
  coexist with repo-local `/pipeline` etc. from bootstrapped repos.
- **0.4.0** — `spec-reviewer` subagent + GitHub Actions automation.
- **0.3.0** — restructured so the whole repo is the plugin
  (`.claude-plugin/{plugin,marketplace}.json` at root, `agents/` and `skills/`
  at root). Enables skills.sh indexing.

## Install

From any directory:

```bash
claude plugin marketplace add https://github.com/rgadda/frontend-eng-team.git --scope user
claude plugin install frontend-team@frontend-team-marketplace --scope user
```

To pin: `claude plugin install frontend-team@frontend-team-marketplace@0.8.0 --scope user`.

## Verify

```text
/plugin list                 # frontend-team enabled
/agents                      # 6 agents listed: repo-explorer, frontend-reviewer,
                             #                  spec-reviewer, test-runner,
                             #                  prod-readiness, verifier
/frontend-team:context       # seeds canonical docs
```

Watch the Claude Code cache hit rate after a few sessions — if it drops, check
that subagent `description` fields are stable (changing them invalidates the
cached prefix).

## Updating

1. Edit agent/skill/role/command/orchestrator/conventions files.
2. Bump `version` in `.claude-plugin/plugin.json` AND in the matching entry in
   `.claude-plugin/marketplace.json`.
3. Commit, tag, push.
4. Teams pull with
   `claude plugin install frontend-team@frontend-team-marketplace@<new-version> --scope user`.

## Legacy paths (optional)

The repo-local path (`.agents/roles/`, `.claude/commands/`, `.agents/memory/`,
`.agents/conventions.md`) still works for:

- **Copilot in VS Code** — paste workflow reads role files from `.agents/roles/`.
- **Per-repo version pinning** — freezing a specific pipeline version into git
  history.
- **Convention overrides** — `.agents/conventions.md` overrides the plugin
  default on direct conflict.

Run `ft-bootstrap` in a target repo to install these. See
[../scripts/setup-global.md](../scripts/setup-global.md).
