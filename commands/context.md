# Persistent workspace context (plugin)

This command seeds the session with the pipeline's canonical static docs.
Run it once when the Claude session starts or after the workspace is reloaded.

Use these files as the persistent source of truth. Plugin-shipped files use
`${CLAUDE_PLUGIN_ROOT}`; project-scoped files use repo-relative paths.

**Plugin-shipped (install-dir, stable across repos):**
- `${CLAUDE_PLUGIN_ROOT}/pipeline.md`
- `${CLAUDE_PLUGIN_ROOT}/pipeline-lite.md`
- `${CLAUDE_PLUGIN_ROOT}/roles/pm.md`
- `${CLAUDE_PLUGIN_ROOT}/roles/architect.md`
- `${CLAUDE_PLUGIN_ROOT}/roles/implementer.md`
- `${CLAUDE_PLUGIN_ROOT}/roles/implementer-lite.md`
- `${CLAUDE_PLUGIN_ROOT}/roles/reviewer.md`
- `${CLAUDE_PLUGIN_ROOT}/roles/reviewer-lite.md`
- `${CLAUDE_PLUGIN_ROOT}/roles/prod-readiness.md`
- `${CLAUDE_PLUGIN_ROOT}/roles/verifier.md`

**Repo-scoped (project identity + optional memory schema):**
- `CLAUDE.md`
- `AGENTS.md` (optional — only if the repo uses the cross-tool router)
- `${CLAUDE_PLUGIN_ROOT}/memory/schema.md` (only if the repo has been bootstrapped; else skip)

After running this command, later phase prompts should be lightweight:
- "Use stored project rules from `CLAUDE.md`."
- "Use stored workflow contracts from `${CLAUDE_PLUGIN_ROOT}/pipeline.md` and `${CLAUDE_PLUGIN_ROOT}/roles/*.md`."
- "Read `branch-prd.md` for the approved PRD (feature work only)."
- "Read `branch-plan.md` for the current plan."
- "Load prior-phase summaries from `$(${CLAUDE_PLUGIN_ROOT}/bin/append.sh --resolve-dir)/*.jsonl` before opening full artifacts (if the directory exists)."
- "Do not resend the full text of these static docs after the initial load."

This command is a prompt-seeding helper, not a workflow phase itself.
