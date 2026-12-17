---
name: create-pr
description: Commit the branch (code and its plan), push it, and open a draft pull request filled from the repo's own PR template and the plan.
disable-model-invocation: true
argument-hint: "<branch>"
model: sonnet
effort: low
---

# Create PR

On Cursor, follow **Cursor session** in `AGENTS.md` before committing. Work in each repo under
`$ROOT/worktrees/<branch>/` that differs from `origin/master`. Read
`$PLAN/plan.md` (title, Outcome, Scope, Decisions, Tests) and, when present, `$PLAN/state.md` and
`$PLAN/progress.md` for what was actually run.

## 1. Guard

- The worktree is on `<branch>`, never master or a parked checkout.
- Changed files are inside the plan's Boundaries or `$PLAN`. Anything else → stop and ask.
- Nothing secret is staged: no `.npmrc`, `.env`, tokens, keys, or Identity-scope strips. Found → stop.
- Tests are green: `state.md` or `progress.md` shows each plan test command passing on the current
  code. No such evidence → run those commands now; red → stop and report.

## 2. Commit

`git add -A` (the plan folder included), then commit with the plan title:
`<ISSUE-ID> <imperative summary>`; schema-only `[DB-MIGRATION] <ISSUE-ID> …`. Skip when clean.

## 3. Push

`git push -u origin <branch>`. Never force. Rejected because `origin/<branch>` has commits you lack
(CI often pushes generated Swagger and `e2e/proxy` clients back) → `git pull --no-rebase origin <branch>`;
if that merge is clean, rerun the plan's unit test commands and push again; on a conflict, stop and ask.

## 4. Draft PR

If a PR already exists (`gh pr view <branch> --json url`), the push updated it; print its URL and
stop. Otherwise write the body and run
`gh pr create --draft --base master --head <branch> --title "<plan title>" --body-file <tmp>`.

**Body = the repo's own template.** Read `.github/pull_request_template.md` from the worktree.
Apaleo's template is the pattern below. Keep those three headings, in that order. Write what each
`<!-- … -->` comment asks for, then delete every comment: the final body contains no `<!--`.
Add no other sections, file lists, or diff recap. A repo without a template (development) uses
this same shape.

The template's `Linear: [XX-123](...)` line is a placeholder. Replace it. Do not leave `XX-123`,
and do not build a `linear.app` URL from the issue id in the title or the branch name.

```markdown
## What and why
Linear: None

<1–3 sentences from the plan's Outcome: what changes for the caller, plus one decision the diff
does not show. A companion PR is a line under that: `Also: <url>`.>

## How it was tested
<one short line per check that actually ran and passed, e.g. "unit tests: LocalDateExtensionsTest",
"e2e: companies-list-spec", "review: 4 mutants killed">

## Risks and announcements
<API client changes, migrations a revert will not undo, performance, Kafka events, who needs a
heads-up — or None>
```

- `Linear:` is the first line under **What and why**. Copy a `linear.app` URL only when `plan.md`
  already contains that URL: `Linear: [<ISSUE-ID>](<that url>)`. Otherwise the line is exactly
  `Linear: None`.
- Only list checks with evidence. A test the pipeline restored after a weakening edit is named under
  How it was tested with its result.
- Companion PRs (apaleo and development, identity) link each other: create both, then
  `gh pr edit <first> --body-file` to add `Also: <second url>` under the Linear line.

## Output

One line per repo: `PR: <url> (draft)` or `Pushed: <branch> (PR exists: <url>)`.
As a pipeline stage, end with `STAGE_OK: create-pr`.
