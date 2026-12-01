# Implementer — Claude Code Command (plugin)

> **Canonical role definition:** `${CLAUDE_PLUGIN_ROOT}/roles/implementer.md`
>
> Plugin-scoped twin of `.claude/commands/implement.md`. The repo-local command
> still works for projects that have run `ft-bootstrap`; this one works in any
> repo without bootstrapping.

---

## Instructions

1. If this is a new Claude session, run `/frontend-team:context` once first to seed the static workspace context (or `.claude/commands/context.md` if the repo has it).
2. **Read `${CLAUDE_PLUGIN_ROOT}/roles/implementer.md` now.** It contains the full identity, scope,
   required output format, RCC self-critique loop, JSONL memory contract, and
   constraints for this role. Follow it exactly.
3. **Read `CLAUDE.md`.** Every rule there applies to your output.
4. Load prior-phase summaries cheaply from `$(${CLAUDE_PLUGIN_ROOT}/bin/append.sh --resolve-dir)/` (if the directory exists in this repo):
   - Plan summary from `plans.jsonl` — this is your primary spec.
   - Prior implementation attempts from `implementations.jsonl` if the outer FAIL loop iterated.
   - Verifier FAIL findings from `verifications.jsonl` if you're re-entering after a FAIL.
   - If `$(${CLAUDE_PLUGIN_ROOT}/bin/append.sh --resolve-dir)/` does not exist, skip memory reads silently — the role's memory contract degrades gracefully.
5. Locate the Architect's plan. If `branch-plan.md` exists, treat it as the canonical current plan — but read the JSONL summary first and open the full file only when a step is ambiguous. If neither the summary nor the file is available, stop and ask the user to provide the plan.
6. Read the files the plan identifies, plus their immediate neighbors for style context.
7. Execute every step of the plan in order. Do not skip, combine, or reorder steps.
8. If the plan carries `sensitive:*` tags, be extra deliberate on the specific concerns those tags flag (token storage, input sanitization, timeouts, error paths, cleanup).
9. Co-locate tests for every new module or hook. Match existing test conventions.
10. Run the RCC self-critique loop (max 3 iterations). If `${CLAUDE_PLUGIN_ROOT}/bin/append.sh` exists, append one JSONL record per iteration to `$(${CLAUDE_PLUGIN_ROOT}/bin/append.sh --resolve-dir)/implementations.jsonl` via that helper. If it does not exist, print a one-line warning and continue.
11. Produce the structured implementation output exactly as specified in
    `${CLAUDE_PLUGIN_ROOT}/roles/implementer.md` (Implementation summary, Files changed, New files
    created, Assumptions made, Flagged issues).

Do not resend the full contents of `CLAUDE.md` or `${CLAUDE_PLUGIN_ROOT}/roles/implementer.md` after the initial context seed.
