# Architecture

How Relay is organized, what each file does, and how the pieces talk to each other.

## The big picture

As of plugin v0.8.0, Relay has two layers:

1. **Plugin install dir** (`${CLAUDE_PLUGIN_ROOT}`) — the source of truth for
   commands, role contracts, orchestrators, JSONL memory helper, stack
   conventions, subagents, and skills. Installed once per machine via
   `claude plugin install`. Versioned via `.claude-plugin/plugin.json` and
   distributed through the `frontend-team-marketplace`.
2. **Per-repo files** — just `CLAUDE.md` (project identity) and transient
   artifacts `branch-plan.md` / `branch-prd.md`. Optionally a
   `.agents/conventions.md` override that takes precedence on direct conflict.

Historically (pre-v0.5.0), role contracts and slash commands lived at
`.agents/roles/` and `.claude/commands/` inside each target repo, copied there
by `ft-bootstrap`. That path still works and is still supported — bootstrapped
repos get un-namespaced `/pipeline`, `/architect`, etc. in parallel with the
plugin's namespaced `/frontend-team:*` commands. See
[../scripts/setup-global.md](../scripts/setup-global.md) for when the legacy
per-repo flow is still useful (Copilot, pinning, convention overrides).

The pipeline is deliberately **re-entrant from any layer**: you can invoke a
single role (`/frontend-team:architect`), run the full pipeline
(`/frontend-team:pipeline`), or let an AGENTS.md-aware tool route itself
through the role files directly.

## Pipeline flow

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

- **PM** runs only for feature work. Bugfixes, refactors, chores, and docs skip PM and go straight to the Architect.
- **Approval gate** between Architect and Implementer is a hard human stop. Nothing executes without explicit `approve`.
- **Prod-Readiness** fires only when the Architect tags the plan `sensitive:*`. Non-sensitive plans flow straight from Reviewer to Verifier.
- **Verifier** defaults to FAIL and demands cited evidence against a 10-bucket checklist.

## RCC inner loop

Every role runs a bounded Refine → Critique → Converge loop before emitting its output. This is where quality compounds.

```mermaid
stateDiagram-v2
    [*] --> Refine
    Refine --> Critique
    Critique --> Converge: pass
    Critique --> Refine: fail (max N iterations)
    Converge --> [*]
```

- **Refine** — produce a first draft against the role's contract.
- **Critique** — self-review against the role's checklist (format, completeness, constraints, security/SRE basics where applicable).
- **Converge** — accept and emit if critique passes; otherwise loop back to Refine, up to N iterations (usually 2–3).

The loop is bounded so a role that cannot converge **fails loudly** instead of burning tokens indefinitely.

## Lite mode

For small, non-sensitive changes (≤200 LOC / ≤3 files), `/frontend-team:pipeline-lite` runs Implementer → Reviewer only.

```mermaid
flowchart LR
    subgraph Full["Full pipeline  ·  ~50–60K tokens"]
        direction LR
        F0([Task]) --> F1[PM] --> F2[Architect] --> F3[Implementer] --> F4[Reviewer] --> F5[Verifier] --> F6([PR])
    end
    subgraph Lite["Lite pipeline  ·  ≤25K tokens  ·  non-sensitive only"]
        direction LR
        L0([Task]) --> L1[Implementer] --> L2[Reviewer] --> L3([PR])
    end
```

Two dedicated lite role files (`implementer-lite.md`, `reviewer-lite.md`) hold compressed contracts so lite-mode agents don't pay for the full base prompts.

**Entry gate:**

```mermaid
flowchart TD
    Task([/pipeline-lite task/]) --> Scan{Contains<br/>sensitive keywords?<br/>auth · payment · PII ·<br/>token · cookie · webhook}
    Scan -->|yes| Reject[/Reject · suggest /pipeline/]
    Scan -->|no| Size{>200 LOC or<br/>>3 files?}
    Size -->|yes| Reject
    Size -->|no| Run[Run Implementer → Reviewer]
    Reject -.->|'override' keyword| Run
```

Lite mode fails closed by default. The `override` escape hatch exists for explicit user intent and is logged in the memory record.

## Memory handoffs

Every role appends a one-line JSONL summary to `$HOME/.claude/memory/<repo-slug>-<hash>/` at end-of-phase via `${CLAUDE_PLUGIN_ROOT}/bin/append.sh`. The slug is `basename(toplevel) + sha256[:8](toplevel)` — readable and collision-safe across clones/worktrees. Downstream roles read these summaries instead of re-parsing full artifacts.

Record shape and read/write patterns are documented in `${CLAUDE_PLUGIN_ROOT}/memory/schema.md`. Memory files are personal workspace; not team-shared.

In bootstrapped repos using the un-namespaced `/pipeline`, memory still lives at the legacy `.agents/memory/*.jsonl` path via the repo-local copy of `append.sh`. Both paths coexist cleanly — each role writes to whichever helper it was pointed at.

## Conventions

Stack conventions ship with the plugin at `${CLAUDE_PLUGIN_ROOT}/conventions.md` (React 18 / TS 5 strict / Vite / Axios / CSS Modules / Jest+RTL / Playwright / a11y / perf / security baselines, each rule tagged CRITICAL / RECOMMENDED / OPTIONAL).

To override per-repo, add `.agents/conventions.md` — on direct conflict, the repo rule wins. This is what `ft-bootstrap` installs for repos that need to deviate from the plugin default.

## File map

### Plugin install dir (`${CLAUDE_PLUGIN_ROOT}`, v0.8.0)

```
.claude-plugin/
  plugin.json                       Plugin manifest.
  marketplace.json                  Marketplace manifest (frontend-team-marketplace).

commands/                           Claude Code slash commands (auto-namespaced).
  pipeline.md                       /frontend-team:pipeline
  pipeline-lite.md                  /frontend-team:pipeline-lite
  pm.md                             /frontend-team:pm
  pm-clarify.md                     /frontend-team:pm-clarify
  architect.md                      /frontend-team:architect
  implement.md                      /frontend-team:implement
  review.md                         /frontend-team:review
  verify.md                         /frontend-team:verify
  context.md                        /frontend-team:context (seeds canonical docs)

roles/                              Role contracts (source of truth).
  pm.md                             PM — features only (skip for bug/refactor/chore/docs)
  architect.md                      Architect (RCC self-critique loop)
  implementer.md                    Implementer (RCC self-critique loop)
  implementer-lite.md               Implementer — Lite Mode variant
  reviewer.md                       Reviewer (with baked-in Security + SRE basics)
  reviewer-lite.md                  Reviewer — Lite Mode variant
  prod-readiness.md                 Prod-Readiness — conditional (sensitive:* plans only)
  verifier.md                       Verifier (10-bucket checklist)

pipeline.md                         Full pipeline orchestrator.
pipeline-lite.md                    Lite pipeline orchestrator (hard sensitivity gate).
conventions.md                      Stack conventions (plugin default; repo overrides).

bin/
  append.sh                         JSONL memory helper.
                                    Resolves $HOME/.claude/memory/<slug>-<hash>/.
                                    --resolve-dir mode prints the resolved path.
memory/
  schema.md                         Memory record schema + read/write patterns.

agents/                             Subagents (forked-context helpers).
  repo-explorer.md                  Cheap haiku lookups: "where is X"
  frontend-reviewer.md              Diff review, returns structured verdict
  spec-reviewer.md                  PR description/spec review (GH Action friendly)
  test-runner.md                    Runs Jest + Playwright, summarized output
  prod-readiness.md                 On-demand Security + SRE deep pass (haiku)
  verifier.md                       Final tsc/eslint/build gate + 10-bucket checklist

skills/                             Skills (main context, also skills.sh-indexable).
  component-conventions/            React/TS/CSS/Axios/test playbook
  pr-prep/                          Pre-push diff hygiene + gates
  pm-clarify/                       Dev/tester PRD Q&A grounded in branch-prd.md
  loop-engineering/                 Reference for the RCC self-critique pattern
```

### Per-repo files (minimal — needed by every repo)

```
CLAUDE.md                           Auto-loaded by Claude Code on every session.
                                    Project identity: stack, rules, constraints.
                                    Points at the plugin's conventions.md.

branch-prd.md                       Transient PRD artifact (features; gitignore recommended).
branch-plan.md                      Transient plan artifact (gitignore recommended).

# JSONL memory written out-of-tree to $HOME/.claude/memory/<slug>-<hash>/*.jsonl
```

### Bootstrapped-repo additions (optional, via `ft-bootstrap`)

Run `ft-bootstrap` once per repo only if you need Copilot paste workflow,
per-repo version pinning, or a convention override:

```
.agents/                            Legacy canonical-contracts copy.
  roles/                            Role files (for Copilot paste workflow)
  pipeline.md, pipeline-lite.md     Orchestrators
  conventions.md                    Repo-specific override of the plugin default
  memory/
    schema.md, append.sh            Legacy repo-local memory helper
    *.jsonl                         Branch-scoped memory (gitignored)

.claude/commands/                   Un-namespaced /pipeline, /architect, etc.
.claude/settings.local.json         Allowlist for the legacy memory helper.

AGENTS.md                           Generic multi-tool entry point.
                                    Copy of the plugin repo's AGENTS.md.
```

### Repo infrastructure (this repository only)

```
examples/sample-app/                React 18 + TS + Vite fixture the pipeline is
                                    tuned against. Contributors run pipeline tasks
                                    here.

scripts/
  ft-bootstrap.sh                   Legacy per-repo installer (Copilot / pinning / override).
  setup-global.md                   Full install guide.
  collect-pr-metrics.ts             PR-velocity measurement CLI.
  claude-usage-report.py            Local Claude Code usage + leak-signal report.

docs/
  architecture.md                   This file.
  plugin.md                         Plugin description + versioning.
  subagents.md                      Efficient subagent + skill usage.
  adapting.md                       Adapting the template to your project.
  diagrams.md                       Canonical Mermaid source for every diagram.
  spec-review-automation.md         GitHub Action to run spec-reviewer on every PR.
  writing/                          Long-form background and methodology.

.github/
  copilot-instructions.md           Copilot entry point (paste workflow for .agents/).
  workflows/ci.yml                  Lint + build + template-integrity CI.
  ISSUE_TEMPLATE/                   Bug / feature templates.
  pull_request_template.md          PR checklist.

package.json                        Root deps — metrics script only (tsx, octokit).
CLAUDE.md · AGENTS.md
CONTRIBUTING.md · SECURITY.md
LICENSE · README.md
```

## Further reading

- [Using subagents efficiently](subagents.md)
- [Adapting the template](adapting.md)
- [Plugin description + versioning](plugin.md)
- [Framework methodology (deep paper)](writing/framework.md)
