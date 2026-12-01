# Architect — Claude Code Command (plugin)

> **Canonical role definition:** `${CLAUDE_PLUGIN_ROOT}/roles/architect.md`
>
> This command activates the Architect role for your task. It is the plugin-scoped
> twin of `.claude/commands/architect.md`. The repo-local command still works for
> projects that have run `ft-bootstrap`; this one works in any repo without
> bootstrapping, because it reads the role file from the plugin's install dir.

---

## Task

$ARGUMENTS

---

## Instructions

1. If this is a new Claude session, run `/frontend-team:context` once first to seed the static workspace context (or `.claude/commands/context.md` if the repo has it).
2. **Read `${CLAUDE_PLUGIN_ROOT}/roles/architect.md` now.** It contains the full identity, scope,
   required output format, RCC self-critique loop, JSONL memory contract, and
   constraints for this role. Follow it exactly.
3. **Read `CLAUDE.md`.** All project rules apply to your plan.
4. Load prior-phase summaries cheaply from `$(${CLAUDE_PLUGIN_ROOT}/bin/append.sh --resolve-dir)/` (if present in this repo):
   - PRD summary from `prd.jsonl` if a PRD exists on this branch (feature work).
   - Prior plan drafts from `plans.jsonl` if this is an iteration on an existing plan.
   - Verifier FAIL findings from `verifications.jsonl` if you're re-entering after a FAIL loop.
   - If `$(${CLAUDE_PLUGIN_ROOT}/bin/append.sh --resolve-dir)/` does not exist in this repo, skip memory reads silently — the role's memory contract degrades gracefully.
5. Read the source files relevant to the task before planning. Do not guess at file contents.
6. Produce the structured plan output exactly as specified in `${CLAUDE_PLUGIN_ROOT}/roles/architect.md`
   (Summary, Phase budget, Files to read, Implementation steps, Constraints for the Implementer, Risks, Open questions).
7. **Encode sensitivity tags** (`sensitive:security`, `sensitive:auth`, `sensitive:pii`,
   `sensitive:payments`, `sensitive:network`, `sensitive:reliability`) in the Constraints
   section as `Tags: sensitive:...` if the change touches any of those risk surfaces.
   The pipeline reads these to decide whether to invoke the `prod-readiness` subagent later.
8. Run the RCC self-critique loop (max 3 iterations). If `${CLAUDE_PLUGIN_ROOT}/bin/append.sh` exists,
   append one JSONL record per iteration to `$(${CLAUDE_PLUGIN_ROOT}/bin/append.sh --resolve-dir)/plans.jsonl` via that helper.
   If it does not exist, print a one-line warning and continue.
9. Do not write any production code. Your output is a plan.

If the task is ambiguous, state your interpretation at the top of your response before producing the plan.
