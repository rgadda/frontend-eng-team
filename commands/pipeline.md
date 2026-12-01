# Pipeline Orchestrator — Claude Code Entry Point (plugin)

> **This is the Claude Code plugin integration point for the pipeline.**
> The canonical pipeline definition lives in `${CLAUDE_PLUGIN_ROOT}/pipeline.md`.
> This command delegates to that definition. Plugin-scoped twin of
> `.claude/commands/pipeline.md`.

---

## Task

$ARGUMENTS

---

**The multi-agent pipeline is orchestrated in `${CLAUDE_PLUGIN_ROOT}/pipeline.md`.**

If this is a new Claude session, run `/frontend-team:context` once first to seed the static workspace context.

Follow that file for:
- Task classification (type + sensitivity) that decides whether PM and prod-readiness fire
- Phase 0 (PM) — features only; skipped for bug/refactor/chore/docs
- PRD approval gate (hard stop, only if PM ran)
- Phase 1 (Architect) with RCC self-critique loop
- Plan approval gate (hard stop before Phase 2)
- Phase 2 (Implementer) with RCC self-critique loop
- Phase 3 (Reviewer) with baked-in Security + SRE basics
- Phase 3.5 (Prod-Readiness) — fires only when the plan carries a `sensitive:*` tag
- Phase 4 (Verifier) — full 10-bucket checklist (FAIL expands sub-item detail)
- Outer loop logic (FAIL → Implementer → re-verify, capped at 3 iterations)
- JSONL memory contract at every phase (`$(${CLAUDE_PLUGIN_ROOT}/bin/append.sh --resolve-dir)/*.jsonl` in the target repo, if present)

**Role definitions are in `${CLAUDE_PLUGIN_ROOT}/roles/`:**
- PM: `${CLAUDE_PLUGIN_ROOT}/roles/pm.md`
- Architect: `${CLAUDE_PLUGIN_ROOT}/roles/architect.md`
- Implementer: `${CLAUDE_PLUGIN_ROOT}/roles/implementer.md`
- Reviewer: `${CLAUDE_PLUGIN_ROOT}/roles/reviewer.md`
- Prod-Readiness: `${CLAUDE_PLUGIN_ROOT}/roles/prod-readiness.md`
- Verifier: `${CLAUDE_PLUGIN_ROOT}/roles/verifier.md`

**Memory (plugin-scoped, since Phase 2):** schema is shipped at `${CLAUDE_PLUGIN_ROOT}/memory/schema.md`. Appends via `${CLAUDE_PLUGIN_ROOT}/bin/append.sh` land at `$HOME/.claude/memory/<repo-slug>-<hash>/` — the helper resolves that path from `git rev-parse --show-toplevel` on the user's machine. No per-repo memory directory is required.

---

## Quick Start

1. Read `${CLAUDE_PLUGIN_ROOT}/pipeline.md` for the full orchestration logic
2. Classify the task (type + sensitivity) and print the classification block
3. Run Phase 0 (PM) if it is a feature; wait at the PRD approval gate
4. Run Phase 1 (Architect); wait at the plan approval gate
5. Proceed through Phases 2, 3, 3.5 (conditional), 4 on approval
6. Loop until Verifier PASS or 3 outer iterations
