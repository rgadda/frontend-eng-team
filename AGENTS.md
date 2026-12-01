# Agent Role Contracts

> **Source of truth:** since plugin v0.5.0, role definitions ship inside the
> plugin at `${CLAUDE_PLUGIN_ROOT}/roles/`. A bootstrapped repo (ran
> `ft-bootstrap`) also has a local copy at `.agents/roles/` for Copilot paste
> workflow and per-repo pinning.

---

## Canonical role definitions

The six roles in the multi-agent pipeline (eight files total, counting the two
lite-mode variants). Two of the six are conditional — the pipeline skips them
when the task does not warrant the extra cost.

Paths below show both locations:
- **Plugin-shipped** (default): `${CLAUDE_PLUGIN_ROOT}/roles/<name>.md`
- **Repo-local** (bootstrapped repos only): `.agents/roles/<name>.md`

### PM — `roles/pm.md`
- **Purpose:** Turns fuzzy feature requests into precise PRDs (Problem, Scope,
  Acceptance criteria, Success metrics)
- **Activation:** `/frontend-team:pm` in Claude Code (plugin) or `/pm` in a
  bootstrapped repo
- **When:** New features only. Skipped for bug fixes, refactors, chores, docs.
- **Artifact:** `branch-prd.md` at project root (transient, gitignore recommended)
- **Clarify escalation:** `/frontend-team:pm-clarify` — devs/testers ask
  questions grounded in the PRD, escalate to human PM only when the PRD does
  not cover it

### Architect — `roles/architect.md`
- **Purpose:** Decomposes tasks into structured implementation plans
- **Activation:** `/frontend-team:architect` (plugin) or `/architect` (repo-local)
- **Key traits:** Systems thinking, precision, skepticism of complexity, tags
  the plan with `sensitive:*` when the change touches high-risk surfaces
- **Loop:** RCC self-critique, max 3 iterations

### Implementer — `roles/implementer.md` (+ `implementer-lite.md`)
- **Purpose:** Executes plans with expert-level craft
- **Activation:** `/frontend-team:implement` (plugin) or `/implement` (repo-local)
- **Key traits:** Precision, discipline, production-grade code
- **Loop:** RCC self-critique, max 3 iterations
- **Lite variant:** used by `pipeline-lite.md` for small non-sensitive changes

### Reviewer — `roles/reviewer.md` (+ `reviewer-lite.md`)
- **Purpose:** Provides structured, actionable feedback — including baked-in
  Security and SRE basics (tokens in `localStorage`, silent catches, missing
  timeouts, missing `useEffect` cleanup)
- **Activation:** `/frontend-team:review` (plugin) or `/review` (repo-local)
- **Key traits:** Staff-level review experience, teaching focus

### Prod-Readiness — `roles/prod-readiness.md` (conditional)
- **Purpose:** Dedicated Security + SRE pass with a 10-item checklist
- **Activation:** Invoked automatically by the pipeline **only** when the plan
  carries a `sensitive:*` tag (`sensitive:security`, `sensitive:auth`,
  `sensitive:pii`, `sensitive:payments`, `sensitive:network`,
  `sensitive:reliability`). Backed by the `prod-readiness` haiku subagent.
- **Verdict:** PASS / CONCERNS / BLOCK

### Verifier — `roles/verifier.md`
- **Purpose:** Quality gate with a **10-bucket** checklist (plan coverage,
  tooling gates, conventions, tests, constraints+structure, PR size,
  accessibility, performance, production+security/SRE, prod-readiness
  handoff). FAIL expands sub-item detail.
- **Activation:** `/frontend-team:verify` (plugin) or `/verify` (repo-local)
- **Key traits:** Evidence-based verification, production readiness

---

## Pipeline orchestration

The full pipeline is orchestrated in `pipeline.md` (plugin root) or
`.agents/pipeline.md` (bootstrapped repo):

0. **Task classification** — type (feature | bugfix | refactor | chore | docs)
   and sensitivity (`sensitive:*` tags). Determines which phases fire.
1. **Phase 0 — PM:** produces the PRD (features only)
2. **PRD approval gate:** human reviews and explicitly approves (only if PM ran)
3. **Phase 1 — Architect:** produces the structured plan, tags it sensitive when applicable
4. **Plan approval gate:** human reviews and explicitly approves the plan
5. **Phase 2 — Implementer:** executes the approved plan
6. **Phase 3 — Reviewer:** provides feedback on the implementation
7. **Phase 3.5 — Prod-Readiness:** Security + SRE deep pass — **only** if plan has `sensitive:*` tag
8. **Phase 4 — Verifier:** runs the 10-bucket checklist for the final PASS/FAIL gate
9. **Outer loop:** on FAIL, return to the Implementer with a prioritized issue list (max 3 outer iterations)

Every phase runs an RCC self-critique inner loop (max 3 iterations) and appends
a summary to the memory JSONL — downstream phases read the summaries first to
save tokens.

---

## Conventions

Stack conventions ship with the plugin at `${CLAUDE_PLUGIN_ROOT}/conventions.md`
(React 18 / TS 5 strict / Vite / Axios / CSS Modules / Jest+RTL / Playwright /
accessibility / performance / security baselines, each tagged
CRITICAL / RECOMMENDED / OPTIONAL).

To override per-repo, add `.agents/conventions.md` — on direct conflict,
the repo rule wins. (This is what `ft-bootstrap` sets up for repos that
need to deviate.)

---

## Memory

Persistent JSONL memory lives at `$HOME/.claude/memory/<repo-slug>-<hash>/`
by default (resolved by `${CLAUDE_PLUGIN_ROOT}/bin/append.sh`).

In bootstrapped repos using the un-namespaced `/pipeline`, memory still lives
at `.agents/memory/*.jsonl` via the legacy copy of `append.sh`.

- Schema: `${CLAUDE_PLUGIN_ROOT}/memory/schema.md`
- Append helper: `${CLAUDE_PLUGIN_ROOT}/bin/append.sh <file> <phase> <iter> <status> <summary> [flags]`
- Resolve dir: `${CLAUDE_PLUGIN_ROOT}/bin/append.sh --resolve-dir`
- Files: `prd.jsonl`, `plans.jsonl`, `implementations.jsonl`, `reviews.jsonl`,
  `prod_readiness.jsonl`, `verifications.jsonl`, `clarifications.jsonl`
- Memory is personal workspace; not team-shared.

Downstream phases read summaries with `grep`:

```bash
MEM_DIR="$(${CLAUDE_PLUGIN_ROOT}/bin/append.sh --resolve-dir)"
grep "\"branch\":\"$(git rev-parse --abbrev-ref HEAD)\"" "$MEM_DIR/plans.jsonl" | tail -1
```

Open full artifacts only when a summary is insufficient.

---

## How to activate the agents

### Claude Code (plugin — recommended)

Plugin commands are auto-namespaced. From any git repo:

```
/frontend-team:pipeline [task]      # Full pipeline orchestration with approval gates
/frontend-team:pm [task]            # PM role — features only
/frontend-team:pm-clarify [question]# Dev/tester PRD clarification
/frontend-team:architect [task]     # Architect role only
/frontend-team:implement            # Execute the Architect's plan
/frontend-team:review               # Review the Implementer's changes
/frontend-team:verify               # Run the 10-bucket quality gate
/frontend-team:context              # Seed the session with canonical docs
```

### Claude Code (bootstrapped repo — optional)

`ft-bootstrap` additionally installs un-namespaced commands into
`.claude/commands/`:

```
/pipeline [task]      /architect [task]
/pm [task]            /implement
/pm-clarify [question]/review
                      /verify
```

They read from the repo-local `.agents/roles/*.md`.

### Copilot

See [`.github/copilot-instructions.md`](./.github/copilot-instructions.md) for
the end-to-end paste-driven workflow. Copilot needs repo-local `.agents/roles/`
files, so run `ft-bootstrap` once in each repo before using Copilot with the
pipeline.

### Other AI tools

Any tool that supports a project-level instruction file (the `AGENTS.md`
convention) will land here. Treat this file as a router. For tools that can
read plugin paths via `${CLAUDE_PLUGIN_ROOT}`, point at the plugin roles. For
tools that can't, bootstrap the repo first and point at `.agents/roles/`.

---

## File map

### Plugin install dir (`${CLAUDE_PLUGIN_ROOT}`, plugin v0.8.0+)

```
.claude-plugin/plugin.json          Plugin manifest.
.claude-plugin/marketplace.json     Marketplace manifest.

commands/                           Claude Code slash commands (auto-namespaced).
  pipeline.md                       /frontend-team:pipeline
  pipeline-lite.md                  /frontend-team:pipeline-lite
  pm.md, pm-clarify.md              /frontend-team:pm, /frontend-team:pm-clarify
  architect.md, implement.md        /frontend-team:architect, /frontend-team:implement
  review.md, verify.md              /frontend-team:review, /frontend-team:verify
  context.md                        /frontend-team:context — seeds canonical docs

roles/                              Role contracts (source of truth).
  pm.md, architect.md
  implementer.md, implementer-lite.md
  reviewer.md, reviewer-lite.md
  prod-readiness.md
  verifier.md

pipeline.md, pipeline-lite.md       Orchestrators.
conventions.md                      Stack conventions (plugin default).

bin/append.sh                       JSONL memory helper. Resolves
                                    $HOME/.claude/memory/<slug>-<hash>/.
memory/schema.md                    Memory record schema.

agents/                             Subagents (forked-context helpers).
  repo-explorer.md, frontend-reviewer.md, spec-reviewer.md
  test-runner.md, prod-readiness.md, verifier.md

skills/                             Skills (main-context, also skills.sh).
  component-conventions/, pr-prep/, pm-clarify/, loop-engineering/
```

### Per-repo files

```
CLAUDE.md                           Project identity (always per-repo).
branch-prd.md                       Transient PRD artifact (features; gitignored).
branch-plan.md                      Transient plan artifact (gitignored).

# Written on demand to $HOME/.claude/memory/<slug>-<hash>/*.jsonl, NOT per-repo.
```

### Bootstrapped repo adds (optional, via `ft-bootstrap`)

```
.agents/
  roles/, pipeline.md, pipeline-lite.md, conventions.md (repo override),
  memory/{schema.md, append.sh, *.jsonl}

.claude/commands/                   Un-namespaced /pipeline, /architect, etc.
.claude/settings.local.json         Memory-helper allowlist (legacy).
AGENTS.md                           This file, copied from the plugin repo.
```

---

## Handoff flow

All roles load conventions in this order: plugin default
(`${CLAUDE_PLUGIN_ROOT}/conventions.md`), then `.agents/conventions.md` if the
repo has an override.

```
Task
 ↓ [classify: type + sensitivity]
 ↓
PM (features only) → branch-prd.md → [PRD APPROVAL GATE — human]
 ↓
ARCHITECT (RCC inner loop) → branch-plan.md (with sensitive:* tags) → [PLAN APPROVAL GATE — human]
 ↓
IMPLEMENTER (RCC inner loop) → changed files
 ↓
REVIEWER (baked-in Security/SRE basics) → structured feedback
 ↓
PROD-READINESS (only if plan tagged sensitive:*) → PASS/CONCERNS/BLOCK
 ↓ BLOCK → back to IMPLEMENTER (counts against outer 3-iteration cap)
 ↓ PASS/CONCERNS ↓
VERIFIER (10-bucket checklist) → PASS or FAIL
 ↓ PASS → human approves merge
 ↓ FAIL → back to IMPLEMENTER (outer loop, max 3 iterations)
```

Every phase appends a JSONL summary via the memory helper. Downstream phases
read summaries first, artifacts second. This is the token discipline that
keeps the pipeline cheap over a branch's lifecycle.
