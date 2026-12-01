# Verifier — Claude Code Command (plugin)

> **Canonical role definition:** `${CLAUDE_PLUGIN_ROOT}/roles/verifier.md`
>
> Plugin-scoped twin of `.claude/commands/verify.md`. Works in any repo
> without bootstrapping.

---

## Instructions

1. If this is a new Claude session, run `/frontend-team:context` once first to seed the static workspace context (or `.claude/commands/context.md` if the repo has it).
2. **Read `${CLAUDE_PLUGIN_ROOT}/roles/verifier.md` now.** It contains the full identity, scope,
   the **10-bucket** checklist, the required output format, JSONL memory contract,
   and constraints for this role. Follow it exactly.
3. **Read `CLAUDE.md`.** Use it as the rulebook for convention compliance checks.
4. Load prior-phase summaries from `$(${CLAUDE_PLUGIN_ROOT}/bin/append.sh --resolve-dir)/` (if the directory exists):
   - `plans.jsonl` — plan summary + sensitive tags.
   - `implementations.jsonl` — what the Implementer changed.
   - `reviews.jsonl` — Reviewer verdict + CRITICAL items.
   - `prod_readiness.jsonl` — Prod-Readiness verdict (if it ran).
   Open the full artifacts only when you need evidence that a summary doesn't provide.
   If `$(${CLAUDE_PLUGIN_ROOT}/bin/append.sh --resolve-dir)/` is absent, skip memory reads silently.
5. Locate the three artifacts to verify against:
   - The Architect's plan (for intended scope, constraints, sensitive tags)
   - The Implementer's output (Files changed, New files created, Flagged issues)
   - The Reviewer's feedback (CRITICAL items must be addressed)
6. Run all **10 buckets** (plan coverage, tooling gates, conventions, tests,
   constraints+structure, PR size, accessibility, performance, production+security/SRE,
   prod-readiness handoff). Each bucket is binary — PASS or FAIL. On FAIL, expand
   only the failing bucket's sub-items with cited evidence.
7. Cite one-line evidence (file name, function, line, or command result) for every
   PASS bucket. "Looks fine" is not evidence.
8. For bucket 10 (Prod-readiness handoff): if the plan carried `sensitive:*`, cite the
   `prod-readiness` subagent verdict (PASS/CONCERNS = pass this bucket, BLOCK = fail).
   If no sensitive tag was on the plan, this bucket is PASS with note "no sensitive tag;
   baked-in gates cover".
9. Produce the structured Gate output exactly as specified in `${CLAUDE_PLUGIN_ROOT}/roles/verifier.md`
   (Gate, Checklist, Issues for Implementer if FAIL).
10. Append one JSONL record to `$(${CLAUDE_PLUGIN_ROOT}/bin/append.sh --resolve-dir)/verifications.jsonl` via `${CLAUDE_PLUGIN_ROOT}/bin/append.sh` (if the helper exists; else warn once and continue).
11. Do not resend the full contents of `CLAUDE.md` or `${CLAUDE_PLUGIN_ROOT}/roles/verifier.md` after the initial context seed.
12. If any item fails, the gate is FAIL. No partial credit.
