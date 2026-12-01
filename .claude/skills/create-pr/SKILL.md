---
name: create-pr
description: Commit the branch, push it, and open a draft pull request whose description comes from the approved plan.
disable-model-invocation: true
argument-hint: "<branch>"
model: sonnet
effort: low
---

# Create PR

For each repo under `$ROOT/worktrees/<branch>/` that has changes:

1. **Guard.** The worktree is on `<branch>`, not master. Changed files are inside the plan's
   Boundaries. Anything else, or anything that looks like a secret (`.npmrc`, `.env`, tokens) →
   stop and ask.
2. **Commit** what is left: `<ISSUE-ID> <imperative summary>` (the plan title); schema-only
   `[DB-MIGRATION] <ISSUE-ID> …`. No AI attribution or trailers.
3. **Push:** `git push -u origin <branch>`. Never force. Rejected → stop and suggest `/sync-master`.
4. **PR.** If one exists (`gh pr view <branch>`), refresh its body only. Otherwise
   `gh pr create --draft --base master --title "<plan title>" --body-file <tmp>`. Fill the repo's
   `.github/pull_request_template.md` when it exists:
   - **Summary** ← plan `## Outcome`
   - **Details** ← plan `## Scope` (In)
   - **Related to** ← Linear issue URL
   - **E2E tests** ← `this PR` when the diff touches `e2e/`, else `N/A — no e2e changes`
   - When `$ROOT/ai-plans/<branch>/state.md` records a restored test, say which and its result.
5. Link companion PRs (apaleo ↔ development) in each other's body.

Output one line per repo: `PR: <url> (draft)`. As a pipeline stage, end with `STAGE_OK: create-pr`.
