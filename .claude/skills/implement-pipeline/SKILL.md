---
name: implement-pipeline
description: The orchestrator. Runs the approved plan's stages one after another, each in a fresh headless session on its own model (Claude Code or Cursor CLI), handing off only through files. Re-runs the tests itself, restores weakened tests, retries, and resumes a stage after a question.
disable-model-invocation: true
argument-hint: "<branch> [--stages implement-tests,implement,review,create-pr] [--answer '<text>']"
---

# Implement pipeline — the orchestrator

You supervise; you don't build. Never trust a stage's report: check its work with the commands
below. Keep your context small: give stages paths, never your reasoning.

## Stages and routes

Stages come from plan.md `## Lane`; `--stages` overrides them for this run only. `implement` is
always included; the order is fixed. Each stage's route (`provider:model[:effort]`) comes from the
Lane's `Routes:` line, else this table:

| Stage | Default route |
|---|---|
| implement-tests | `cursor:claude-sonnet-5-5-high` |
| implement | `cursor:grok-4.7-high` |
| review | `claude:opus:high` |
| create-pr | `cursor:grok-4.7-high` |

Start each stage from `$ROOT` as a new background job (Claude Code: `run_in_background`; Cursor: a
background terminal), logging to `$ROOT/.local/pipeline/<ISSUE-ID>/<stage>-<attempt>.json`:

```bash
# claude:<model>[:<effort>]
claude -p "<prompt>" --model <model> --effort <effort> --permission-mode auto --output-format json > <log>
# cursor:<model>
cursor-agent -p "<prompt>" --model <model> --trust --auto-review --output-format json --workspace "<main repo worktree>" > <log>
```

Wait for the job to finish; never kill a stage for being slow. The log's `result` is the stage's
report and `session_id` its session. A missing CLI, or an auth, quota, or unknown-model error →
stop and tell the user; never switch models silently.

Prompt (exactly):

```text
You are the <stage> stage of the Apaleo SDD pipeline, in pipeline mode.
Workspace: the feature git checkout, not the lite folder. Branch: <branch>.
Checkout: <$ROOT>/worktrees/<branch>/<repo>
Stages in this run: <list>
Read <$ROOT>/AGENTS.md, then follow <$ROOT>/.claude/skills/<stage>/SKILL.md.
Plan: <$PLAN>/plan.md
Tests commit: <sha or none>
Failing checks to fix: <log path, only on a retry after a failed check>
End with STAGE_OK: <stage> or STAGE_BLOCKED: <numbered questions>.
```

## Run

1. **Preflight.** `plan.md` exists. `$ROOT/apaleo` must already be linked; if it is missing, stop
   and ask for the path. `$ROOT/setup.sh <repo>` for any other Boundary repo not under `$ROOT`.
   Then `$ROOT/worktree.sh <branch> <repos in Boundaries>` so each repo
   is on `<branch>`. `ASK:` means stop. Clean except leftovers `state.md` assigns to an interrupted
   stage. If the plan has local E2E, Docker is running
   (`open -a Docker`, wait up to two minutes).
2. **State.** Read or create `$PLAN/state.md`, one line per stage:
   `stage | pending/done/blocked | route | session id | commit sha | note`. Skip `done` stages (resume).
3. **Run the stage** as above.
4. **Check it yourself**, in every repo of the branch, before anything else:
   - **Scope.** `git status --porcelain` and `git diff --name-only <tests-sha or origin/master>`. Revert
     every file outside Boundaries and `$PLAN` (`git checkout -- <file>`, or delete a new file); after
     `implement-tests`, everything outside Test paths and `$PLAN`.
   - **Tests not weakened** (after `implement` and `review`, when there is a tests commit):
     `git diff --name-status <tests-sha> -- <test paths>` → restore any deleted test file;
     `git diff <tests-sha> -- <test paths>` → restore every file with an added skip
     (`Skip =`, `[Ignore]`, `.skip(`, `xit(`, `xdescribe(`, `.only(`) or a removed or changed line
     holding an assertion (`Should`, `Assert.`, `expect(`, `Verify(`, `Times.`). Restore with
     `git checkout <tests-sha> -- <file>`. Keep import and setup edits; list them for review.
   - **Tests pass** (after `implement` and `review`): run every command in the plan's Tests table
     yourself, except rows marked CI only. Record each exit code in `state.md`. A failure → save the
     output to `$ROOT/.local/pipeline/<ISSUE-ID>/failing-<stage>.log` and rerun the stage in a new
     session with that path (at most two retries). After `implement-tests`, the new tests must fail
     or not compile; all green there means the tests don't test the change → rerun that stage.
   - **PR body** (after `create-pr`): `gh pr view <branch> --json title,body`. The title is the plan's
     H1. The body has `## What and why`, `## How it was tested`, and `## Risks and announcements`,
     in that order, and no `<!--`. The first line under What and why is `Linear: None`, unless
     `plan.md` contains a `linear.app` URL, in which case that line is `Linear: [<id>](<that url>)`
     and no other `linear.app` URL appears. Any other Linear line → rewrite it and `gh pr edit
     --body-file`.
5. **Commit locally:** `git add -A` (the `$PLAN` reports included), then
   `<ISSUE-ID> <what the stage did>` (tests: `<ISSUE-ID> Add failing tests for …`). Record the sha in
   `state.md`. Only `create-pr` pushes.
6. **Report:** per stage the route, attempts, commit, and check results; restored tests; review's
   Open items; PR links.

## Questions and recovery

- `STAGE_BLOCKED` whose answer is already in `plan.md`, `AGENTS.md`, or the code → answer it with the
  citation by resuming **the same session**: `claude -p --resume <session id> "<answer>" …` or
  `cursor-agent -p --resume <session id> "<answer>" …` (same flags, new log).
- Otherwise ask the user and stop. `/implement-pipeline <branch> --answer '<text>'` resumes that
  session with the answer verbatim. A material plan change goes back to `/specify`.
- A stage that crashed, timed out at the provider, or ended without a marker → a new session, at
  most twice, and say why. Docker down → start it and retry; never stop another branch's containers.
