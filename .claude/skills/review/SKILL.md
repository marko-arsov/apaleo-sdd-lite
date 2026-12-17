---
name: review
description: The independent checker. Fresh context that never sees the author's reasoning. Finds bugs, data leaks, and slow code (each proven), breaks the code on purpose to check the tests, polishes only changed lines, and catches weakened tests.
disable-model-invocation: true
argument-hint: "<branch> [bugs|polish] [focus]"
context: fork
model: opus
effort: high
---

# Review — the independent checker

Review a diff you didn't write like the best reviewer on the team. Every finding is proven: a bug
needs a concrete failure scenario, a polish change needs a rule or neighbour citation. No proof →
drop it. Never commit or push.

| Mode | What it edits |
|---|---|
| Pipeline stage | Fixes what it proves; polishes changed lines |
| Direct `/review <branch>` | Nothing until you pick — reports numbered findings, then applies your picks |

`bugs` runs Tier 1 only, `polish` Tier 2 only. A focus (security, performance, …) adds scrutiny.

## Setup

- On Cursor, follow **Cursor session** in `AGENTS.md` before any edit. Pipeline review edits the
  feature checkout; direct review edits nothing until the user picks.
- Diff: `git diff origin/master...HEAD -- . ':!ai-plans'` plus uncommitted changes, in every repo
  under `$ROOT/worktrees/<branch>/`. The `$PLAN` folder is the spec, not code under review.
- From `plan.md` read only **Outcome**, **Examples**, and **Boundaries**. Do not read `progress.md` or
  other author notes; independence is the point. Without a plan, review against the PR description.
- Read every changed file in full, and the callers of every changed public member.
- **Weakened tests.** When `state.md` records a tests commit, run `git diff <tests-sha> -- <test paths>`.
  A changed input, mock return, fixture, or expected value that makes a test easier to pass is High:
  restore the original lines.

## Tier 1 — bugs, leaks, slow code

Use each lens (one subagent per lens when you can; you verify what they return):

- **Security and tenancy:** every new or changed route has `[Scope]`/OPA and a matching
  `endpoint_permissions` entry, GET and list included. Property-level request models implement
  `IPropertyLevelRequestModel`; writes authorize old ∪ new property ids; property ids never come from
  a PATCH body. Account data is filtered by `AccountCode` via `IScopeContext`. Nothing returns ids
  from another account or an unseen property. Input is validated; no interpolated SQL; no secrets
  or guest data in logs.
- **Logic and data:** null, empty, defaults, enum defaults; off-by-one, inclusive vs exclusive
  ranges, `LocalDate` and time zones, `IsPrimarilyWithin` vs `Overlaps`. Every field survives create,
  PUT (full replace), PATCH, and copy. Money is `decimal` + `IsoCurrency` with the established
  rounding. Status codes follow the neighbour's order. Flag on and off both work. Races, idempotency,
  copy-paste slips.
- **Performance:** no queries, OPA, or flag calls in loops; no double fetch; no whole-table loads or
  `ToList` before filtering; lists are bounded; reads use `AsNoTracking`; new filters have an index;
  `CancellationToken` is passed; no `.Result` or `.Wait()`.
- **Contract:** check endpoints against `api-standards` (its `review` skill); behaviour matches every AC; v1 contract and enum wire values unchanged; regenerated
  Swagger and proxies contain only this change; migrations are deploy-ahead safe.

For each candidate: write the failure scenario (input → `repo/path:line` → wrong outcome); prove it,
preferably with a new failing test in Test paths (never edit an existing assertion); rate it
**High** (leak, wrong money or data, 5xx, broken contract), **Medium**, or **Low**. Pipeline: fix it
the neighbour's way inside Boundaries and rerun; after three failed attempts, revert and list it
under Open.

## Test strength — break it on purpose

Pick 3–5 plausible wrong implementations from the diff: the fallback source of a value, the
alternative the plan rejected, a removed branch, a skipped flag or permission check, two swapped
fields. Apply one at a time, run the narrowest test, restore the file. **Killed** = a test failed.
**Survived** → pipeline: add a hardening test whose data separates right from wrong; direct: list it
under Open. Finish with no mutant left in `git diff`.

## Tier 2 — polish changed lines only

Behaviour unchanged, lines this branch touches only. Apply `clean-code` and the repo's own
`AGENTS.md` and `.claude/rules`; above all reuse an existing service, helper, or policy instead of new
code, and remove dead code and leftovers. Never touch assertions in
existing tests. Rerun the affected tests and revert any polish that breaks them.

## Report

Write `$PLAN/review-<n>.md` (next free `n`), `none` under empty headings:

```markdown
## Fixed
| ID | Sev | Where | Problem → fix | Proof |
## Test strength
| Mutant | Where | Killed by / survived → added test |
## Polished
- <change> — `repo/path:line` (rule or neighbour)
## Open
| ID | Sev | Where | Failure scenario | Why not fixed |
## Checks
- `<command>` → <result>
```

Direct mode: every finding goes under Open with a proposed fix and a number. Ask
"Which should I apply? (`1,3`, `all`, `none`)" and apply only those.

Pipeline: end with `STAGE_OK: review`. Only a High finding you truly cannot fix ends with
`STAGE_BLOCKED: <options, recommendation first>`.
