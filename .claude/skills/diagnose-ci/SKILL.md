---
name: diagnose-ci
description: Find why CI is red on a branch's PR using read-only GitHub and Jenkins evidence, and propose a fix. Edits only after you approve.
disable-model-invocation: true
argument-hint: "<branch | PR url>"
---

# Diagnose CI

1. Resolve the branch and its PRs (`gh pr view <branch> --json url,headRefName` in each worktree repo),
   then `gh pr checks`. All green → say so and stop.
2. Get the failing log, read-only:
   - GitHub Actions: `gh run view <run-id> --log-failed`.
   - Jenkins: `curl -fsS -u "$JENKINS_USER:$JENKINS_TOKEN" "<branch job>/lastCompletedBuild/consoleText"`.
     Confirm the job URL names the branch. Never trigger, replay, or cancel a build. Missing
     credentials → ask the user to set `JENKINS_URL`, `JENKINS_USER`, `JENKINS_TOKEN` or paste the log.
   - Save long logs under `$ROOT/.local/` and read only the failing part.
3. Classify: **product/test failure** (smallest in-scope fix) · **formatting or bot update**
   (explain) · **infra or flaky** (evidence only, no code change) · **missing companion
   branch/Swagger/migration** (exact correction) · **unclear** (ask).
4. Show: failing check, evidence (log lines + `file:line`), class, proposed fix. **Stop for approval.**

After approval: apply only that fix, run the narrowest local check, commit `<ISSUE-ID> Fix …`, and
push (never force). Never weaken, skip, or delete a test.
