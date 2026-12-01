# Relay

> A six-role multi-agent pipeline for shipping frontend changes with AI assistance — tool-neutral, cache-efficient, and gated by humans at the right moments.

[![CI](https://github.com/rgadda/frontend-eng-team/actions/workflows/ci.yml/badge.svg)](https://github.com/rgadda/frontend-eng-team/actions/workflows/ci.yml)
[![License: MIT](https://img.shields.io/badge/license-MIT-blue.svg)](LICENSE)

> **Note:** the GitHub repo slug is `frontend-eng-team` for historical reasons. The project name is **Relay**.

```mermaid
flowchart LR
    T([Task]) --> PM[PM]
    PM --> A[Architect]
    A --> G{Human<br/>approval}
    G -->|approve| I[Implementer]
    I --> R[Reviewer]
    R --> P[Prod-Readiness]
    P --> V[Verifier]
    R -.-> V
    V --> O([PR ready])

    classDef conditional stroke-dasharray: 4 4
    class PM,P conditional
```

> Dashed boxes are conditional. **PM** runs only for feature work (skipped for bugfix / refactor / chore / docs). **Prod-Readiness** fires only when the Architect tags the plan `sensitive:*` (auth, payments, PII, etc.).

## Why

- **One context, many roles.** Each phase runs under a focused contract (plan, implement, review, verify) instead of one agent doing everything badly.
- **Cache-friendly.** Role prompts are stable prefixes; only the task payload changes. Expect >90% cache hit on a warm session.
- **Fails closed where it matters.** Verifier defaults to FAIL. Prod-Readiness fires automatically on `sensitive:*` plans (auth, payments, PII, network, reliability).
- **Install once, use anywhere.** Everything — commands, roles, orchestrators, JSONL memory helper, stack conventions — ships inside the plugin. No per-repo scaffolding required.

## Quick start

### Claude Code (recommended — plugin-only install)

```bash
# Once per machine
claude plugin marketplace add rgadda/frontend-eng-team --scope user
claude plugin install frontend-team@frontend-team-marketplace --scope user

# Verify
/plugin list    # frontend-team enabled
```

That's it. In any git repo, type `/frontend-team:pipeline <task>` — no per-repo bootstrap. The plugin ships the commands, roles, orchestrators, memory helper, and stack conventions. Memory lands at `~/.claude/memory/<repo-slug>-<hash>/` on your machine.

Full setup + troubleshooting: [scripts/setup-global.md](scripts/setup-global.md).

### Per-repo setup (optional — for Copilot, pinning, or convention overrides)

A legacy `ft-bootstrap` script installs repo-local scaffolding (`.agents/roles/`, `.claude/commands/`, etc.). You only need it if you want:

- **GitHub Copilot in VS Code** — the paste workflow reads role files from `.agents/roles/` in the repo.
- **Per-repo version pinning** — freeze a specific pipeline version into the repo's git history.
- **Local convention override** — add `.agents/conventions.md` so the plugin's default conventions are overridden on direct conflict.

See [scripts/setup-global.md](scripts/setup-global.md) for the bootstrap flow.

### Skills only (any skills.sh-compatible agent)

The four skills — `component-conventions`, `pr-prep`, `pm-clarify`, `loop-engineering` — also install as standalone [Agent Skills](https://agentskills.io) via [skills.sh](https://skills.sh), usable in Cursor, Copilot, Windsurf, Gemini, Cline, and any other skills-compatible agent:

```bash
npx skills add rgadda/frontend-eng-team
```

The subagents and the full pipeline require Claude Code.

## What's inside the plugin

| Layer | Items |
|---|---|
| **Orchestrators** (plugin root) | `pipeline.md` (full) · `pipeline-lite.md` (small, non-sensitive changes) |
| **Roles** (`roles/`) | PM · Architect · Implementer (+ lite) · Reviewer (+ lite) · Prod-Readiness · Verifier |
| **Slash commands** (`commands/`) | `/frontend-team:{pipeline, pipeline-lite, pm, pm-clarify, architect, implement, review, verify, context}` |
| **Subagents** (`agents/`) | `repo-explorer` · `frontend-reviewer` · `spec-reviewer` · `test-runner` · `prod-readiness` · `verifier` |
| **Skills** (`skills/`) | `component-conventions` · `pr-prep` · `pm-clarify` · `loop-engineering` |
| **Memory helper** (`bin/`) | `append.sh` — writes JSONL to `$HOME/.claude/memory/<repo-slug>-<hash>/` |
| **Conventions** (plugin root) | `conventions.md` — plugin default; `.agents/conventions.md` in-repo overrides on conflict |
| **Metrics** (`scripts/`) | `collect-pr-metrics.ts` — PR velocity; `claude-usage-report.py` — Claude Code usage + leak-signal report |
| **Sample app** (`examples/sample-app/`) | React 18 + TS + Vite fixture the pipeline is tuned against. |

## Usage

Run the full pipeline on a new feature:

```
/frontend-team:pipeline Add a UserProfile component to the settings feature
                        that fetches user data via Axios and displays it
                        with editable fields and form validation
```

The Architect plans, you approve, then Implementer → Reviewer → Verifier run through. One slash command, one approval gate, one PR-ready output.

For small changes:

```
/frontend-team:pipeline-lite Add a loading spinner to SettingsPanel while user data is fetching
```

Lite mode skips PM, Architect, and Verifier. Target cost ≤25K tokens (~55% cheaper than full). A hard entry gate refuses lite mode on any task that mentions auth / payments / PII / tokens / cookies — those always run through `/frontend-team:pipeline`.

**When to use which:**

| Situation | Use |
|---|---|
| New feature with user-facing behavior | `/frontend-team:pipeline` |
| Sensitive change (auth, payments, PII, security, reliability) | `/frontend-team:pipeline` — always |
| Refactor touching multiple modules or a Context / hook / effect / portal | `/frontend-team:pipeline` |
| Change > 200 LOC or > 3 files | `/frontend-team:pipeline` |
| Small bugfix, config tweak, copy change, one-file typo | `/frontend-team:pipeline-lite` |
| CSS-only change, docs update | `/frontend-team:pipeline-lite` |

> Bootstrapped repos (ran `ft-bootstrap`) also get un-namespaced `/pipeline`, `/architect`, etc. from `.claude/commands/`. Both work; the plugin command is the default for non-bootstrapped repos.

## Works with

- **Claude Code** — plugin-installed `/frontend-team:*` slash commands work in any git repo without setup.
- **GitHub Copilot in VS Code** — paste-driven workflow from repo-local `.agents/roles/`; run `ft-bootstrap` once per repo. See [`.github/copilot-instructions.md`](.github/copilot-instructions.md).
- **Any AGENTS.md-aware tool** — the root [AGENTS.md](AGENTS.md) routes into the plugin's role definitions (or the repo-local copy, if bootstrapped).

## Tech stack this template is tuned for

React 18 · TypeScript 5 (strict) · Vite · CSS Modules · Axios · Jest + RTL · Playwright · ESLint + Prettier.

Stack-specific conventions ship with the plugin at `conventions.md`. To customize per-repo, add `.agents/conventions.md` — it overrides the plugin default on direct conflict. See [`docs/adapting.md`](docs/adapting.md).

## Docs

- [Architecture + file map](docs/architecture.md) — where every file lives and why
- [Using subagents efficiently](docs/subagents.md) — when each one earns its keep
- [Adapting the template](docs/adapting.md) — making it fit your project
- [Diagrams](docs/diagrams.md) — canonical Mermaid source for every diagram
- [Copilot paste workflow](.github/copilot-instructions.md) — phase-by-phase VS Code recipe
- [Spec review automation](docs/spec-review-automation.md) — GitHub Action to run `spec-reviewer` on every PR
- [PR metrics script](scripts/README.md) — portable CLI for before/after measurement
- [Claude Code usage report](scripts/claude-usage-report.md) — local token spend, cache-hit ratio, and workflow leak signals
- [Framework methodology](docs/writing/framework.md) — the deeper paper behind the pipeline
- [Contributing](CONTRIBUTING.md)
- [Security policy](SECURITY.md)

## License

MIT — see [LICENSE](LICENSE).
