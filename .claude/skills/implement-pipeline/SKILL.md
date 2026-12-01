---
name: implement-pipeline
description: The orchestrator. Runs the approved plan's stages one after another, each in a fresh subagent on its own model, handing off only through files. Retries and recovers on its own and restores any test that was weakened.
disable-model-invocation: true
argument-hint: "<branch> [--stages implement-tests,implement,review,create-pr]"
---

# Implement pipeline — the orchestrator

You supervise; you don't build. Keep your context small: give stages paths, never your reasoning.

## Stages

Taken from plan.md `## Lane`; `--stages` overrides it for this run only. `implement` is always
included; order is fixed.

| Stage | Model | Procedure |
|---|---|---|
| implement-tests | opus | `.claude/skills/implement-tests/SKILL.md` |
| implement | sonnet | `.claude/skills/implement/SKILL.md` |
| review | opus | `.claude/skills/review/SKILL.md` |
| create-pr | sonnet | `.claude/skills/create-pr/SKILL.md` |

## Run

1. **Preflight.** `plan.md` exists. Each Boundaries repo has a clean worktree on `<branch>` (or only
   leftovers that `state.md` says belong to an interrupted stage). If the plan has E2E, Docker is
   running (`open -a Docker`, wait up to two minutes).
2. **State.** Read or create `$PLAN/state.md`, one line per stage:
   `stage | pending/done/blocked | commit sha | note`. Skip stages already `done`; that is resume.
3. **Each stage** runs in a fresh subagent (Claude Code: Agent tool, `general-purpose`, the model
   above; Cursor: its subagent tool, with the closest model it offers) with exactly this prompt:

   ```text
   You are the <stage> stage of the Apaleo SDD pipeline, in pipeline mode.
   Workspace: <$ROOT> · Branch: <branch> · Worktree: <$ROOT>/worktrees/<branch>/
   Stages in this run: <list>
   Read <$ROOT>/AGENTS.md, then follow <$ROOT>/.claude/skills/<stage>/SKILL.md.
   Plan: <$PLAN>/plan.md
   Tests commit: <sha or none>
   User answer: <verbatim, only when resuming after a question>
   End with STAGE_OK: <stage> or STAGE_BLOCKED: <numbered questions>.
   ```

4. **Between stages**, yourself, with git:
   - **Scope guard.** List changed files per repo. Revert anything outside Boundaries and `$PLAN`;
     after `implement-tests`, anything outside Test paths and `$PLAN`. Note it in `state.md`.
   - **Test guard** (after `implement` and `review`, when there is a tests commit):
     `git diff <tests-sha> -- <test paths>`. Restore from `<tests-sha>` every file where a test was
     deleted or skipped, or an assertion or expected value was removed or changed. Keep import and
     setup edits and list them for review. Re-run that file's command once and note the result.
   - **Commit locally:** `git add -A` (the `$PLAN` reports included), then
     `<ISSUE-ID> <what the stage did>` (tests: `<ISSUE-ID> Add failing tests for …`). Record the sha
     in `state.md`; it goes into the next stage's commit. `create-pr` pushes.
5. **Report:** stages run, commits, restored tests, review's Open items, PR links.

## Recover on your own

- A stage crashed, hit a provider or timeout error, or ended without a marker → run it again in a
  new fresh subagent, at most twice, and say why.
- Docker down → start it and retry. The local stack is busy with another branch → wait and retry;
  never stop someone else's containers.
- `STAGE_BLOCKED` whose answer is already in `plan.md`, `AGENTS.md`, or the code → answer it with
  the citation and rerun the stage with that answer.
- Ask the user only for a real product or scope decision, credentials, or a spent retry budget.
  Relay their answer verbatim. A material plan change goes back to `/specify`.
