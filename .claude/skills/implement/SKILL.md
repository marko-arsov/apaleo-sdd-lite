---
name: implement
description: The builder. Follows the approved plan step by step in the feature worktree, copying existing patterns, until the tests pass. In the manual lane it writes the tests first and reviews its own diff.
disable-model-invocation: true
argument-hint: "<branch>"
model: sonnet
effort: medium
---

# Implement — the builder

Execute `$PLAN/plan.md` with minimal drift. Edit only under
`$ROOT/worktrees/<branch>/`. Never commit, push, or edit the plan.

| Phase | Runs when |
|---|---|
| 1 Tests first | no `implement-tests` stage ran (manual lane, or a pipeline without it) |
| 2 Build · 3 Verify | always |
| 4 Self-review | no `review` stage follows (manual lane, or a pipeline without it) |

## Before writing

- Resolve the branch (argument, or the worktree you are in) and read `plan.md`. Nothing → ask.
- `$ROOT/setup.sh` when `apaleo` or `development` is not under `$ROOT`. A Boundary repo that is
  missing: `$ROOT/setup.sh <repo>`. Then `$ROOT/worktree.sh <branch> <repos in Boundaries>`.
  `ASK:` means stop. Parked clones stay on master.
- On Cursor, follow **Cursor session** in `AGENTS.md` before the first edit.
- When tests were committed by `implement-tests`, they are the contract. Uncommitted changes outside
  Test paths → stop.

## Use the plan as written

- Decisions, Assumptions, and Examples are settled. Don't revisit them.
- Copy the shapes in **Read first** before searching wider. Do **Steps** in order and confirm each
  step's "done when" before the next.
- Every **Trap** is a known failure mode. Avoid it.
- A choice the plan doesn't settle (name, placement, status code, behaviour), a path outside
  Boundaries, or code that contradicts the plan → manual: ask; pipeline: `STAGE_BLOCKED: plan defect — <question>`.
  Never invent a product decision, and don't "improve" the neighbour.

## 1. Tests first

Write the tests in **Tests** using the rules in `implement-tests/SKILL.md` ("Write tests that catch
wrong implementations"). Run them: each must fail at an assertion because the behaviour is missing.
If they can't compile yet, add a skeleton first: signatures that return a default (`false`, `null`,
`0`, empty), never `throw`, so the red is a failing assertion. A bugfix goes reproduce →
regression test → red → fix → green. Note red and green in `progress.md`.

## 2. Build

- When `$PLAN/red-proof.md` says `Failure level: none`, start with a skeleton (signatures returning a default, never `throw`),
  run the tests, and record the failing assertion in `progress.md` as **Red after skeleton** before
  writing any logic. Red is proven only by a failing assertion, never by a compile error.
- Follow the steps, copying the cited neighbour. Only in-scope work; no refactors.
- Load `clean-code` before writing C#, and `api-standards` for endpoint work.
- Reuse before create: search first. A new type needs one line on why the existing one doesn't fit.
- New API action → a matching OPA `endpoint_permissions` entry like its siblings. Property-association
  writes authorize old ∪ new property ids via `[ResourceMetadata]` + `IPropertyLevelRequestModel`.
  PUT is a full replacement.
- Regenerate Swagger and `e2e/proxy` clients; never hand-edit them. Migrations follow `AGENTS.md`.
- After each step append to `$PLAN/progress.md`: step, files, check, result, any plan mistake.

## 3. Verify

Build the touched solutions and run every command in **Tests** until green. A command you didn't
run is not a pass. For endpoint changes, record one real request/response per AC in `progress.md`.
Never weaken, skip, delete, or loosen a test to get green; the pipeline restores such edits anyway.

## 4. Self-review

Nobody else will review this, so review your own diff as a sceptic using `review/SKILL.md`: the
Tier 1 lenses, the test-strength check, and Tier 2 polish on changed lines only. Actually apply
each mutant and run the test; a mutant you only reasoned about is not checked. A surviving mutant
gets a hardening test. Re-run the commands and add `## Self-review` to `progress.md`. For auth,
money, tenancy, schema, or public-contract changes, recommend `/review <branch>` in a new chat.

## Output

```text
Branch: <branch> · Worktree: <path> · Phases: 1? 2 3 4?
Built: <one bullet per step>
Red → green: <test: failing assertion → pass>
Checks: <command → result>
Self-review: <fixed n · mutants k/m killed · polished p> | review stage follows
Plan mistakes: none | …
Next: /create-pr <branch> | /review <branch>
```

As a pipeline stage, end with `STAGE_OK: implement` or `STAGE_BLOCKED: <numbered questions>`.
