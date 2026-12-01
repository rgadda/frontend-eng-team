# Lite Pipeline Orchestrator — Claude Code Entry Point (plugin)

> **This is the Claude Code plugin integration point for the lite pipeline.**
> The canonical lite pipeline definition lives in `${CLAUDE_PLUGIN_ROOT}/pipeline-lite.md`.
> This command delegates to that definition. Plugin-scoped twin of
> `.claude/commands/pipeline-lite.md`.

---

## Task

$ARGUMENTS

---

**The lite multi-agent pipeline is orchestrated in `${CLAUDE_PLUGIN_ROOT}/pipeline-lite.md`.**

Lite mode is for **small, non-sensitive changes only** (≤200 LOC / ≤3 files,
no auth / payments / PII / security-sensitive paths). For anything larger or
sensitive, use `/frontend-team:pipeline` instead — the full gate is designed for that.

If this is a new Claude session, run `/frontend-team:context` once first to
seed the static workspace context.

Follow that file for:
- Task validation gate (type + sensitivity keyword scan; hard-stops on failure)
- Phase L1 (Implementer-lite) — task text IS the spec, 5-item Lite Checklist
- Phase L2 (Reviewer-lite) — 7-item CRITICAL-only checklist, binary verdict
- Verdict handling (APPROVE / REQUEST CHANGES with fix|escalate|merge|abort choice)
- JSONL memory writes tagged `lite:true` (`$(${CLAUDE_PLUGIN_ROOT}/bin/append.sh --resolve-dir)/*.jsonl` in the target repo, if present)

**Role definitions are in `${CLAUDE_PLUGIN_ROOT}/roles/`:**
- Implementer: `${CLAUDE_PLUGIN_ROOT}/roles/implementer.md` (with `## Lite Mode` section) — or `implementer-lite.md` self-contained variant
- Reviewer: `${CLAUDE_PLUGIN_ROOT}/roles/reviewer.md` (with `## Lite Mode` section) — or `reviewer-lite.md` self-contained variant

**Memory (plugin-scoped, since Phase 2):** schema is shipped at `${CLAUDE_PLUGIN_ROOT}/memory/schema.md`. Appends via `${CLAUDE_PLUGIN_ROOT}/bin/append.sh` land at `$HOME/.claude/memory/<repo-slug>-<hash>/` on the user's machine. No per-repo memory directory is required.

---

## Quick Start

1. Read `${CLAUDE_PLUGIN_ROOT}/pipeline-lite.md` for the full lite orchestration logic
2. Run the task-validation gate (type + sensitivity check) — hard-stop on failure
3. If validation passes, print the classification block
4. Run Phase L1 (Implementer-lite) — read `${CLAUDE_PLUGIN_ROOT}/roles/implementer-lite.md`
5. Run Phase L2 (Reviewer-lite) — read `${CLAUDE_PLUGIN_ROOT}/roles/reviewer-lite.md`
6. Handle the verdict per the four-choice menu in `pipeline-lite.md`
