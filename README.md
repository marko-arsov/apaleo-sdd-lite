# Apaleo SDD lite

A small, shareable copy of the [Apaleo agent workflow](https://github.com/marko-arsov/apaleo-agent-workflow).
You write one plan, build from it, check it, and open a draft pull request. Each step is a short
Markdown skill.

The full workflow is the personal pipeline: a scripted runner, more stages, and stricter checks.
This repo is that same flow as skills, plus `worktree.sh`, so a teammate can clone it and start
with `/specify`. Session notes and the wider picture are in
[SDD Day, Team A](https://app.notion.com/p/apaleo/SDD-Day-Team-A-42904b9ee10b8174bd52c750871f1f20).

What stays:

- **The plan ships with the code.** `ai-plans/<ISSUE-ID>/plan.md` is committed on the branch and reviewed in the PR. It is the only handoff between stages.
- **Two ways to build.** Manual: you run `/implement`, then `/create-pr`. Pipeline: `/implement-pipeline` runs each stage in a fresh headless session, re-runs the tests, and restores a test that was weakened to get green.
- **Apaleo rules where they bite.** OPA and tenancy, stable v1 contracts, migrations, the E2E layout, and Linear branch names. C#, auth, and E2E rules load only when a file on those paths is touched.
- **Parked clones stay on master.** `worktree.sh` creates `worktrees/<branch>/<repo>`. That folder is the feature git repo. In Cursor, point the chat at it before the first edit or commit, or the diff stays on this lite repo.

## Setup

```bash
git clone git@github.com:marko-arsov/apaleo-sdd-lite.git ~/Developer/apaleo-sdd-lite
cd ~/Developer/apaleo-sdd-lite
./setup.sh ~/path/to/apaleo ~/path/to/development   # links your clones; no paths = fresh clones
./setup.sh webhook=~/path/to/webhook docs            # optional: more apaleo repos (link, or clone)
claude
```

Then `/specify SL-123`. Approve the plan it shows. That commits the plan and tells you which command to run next.

## The flow

```text
/specify ──approve──►  manual:     /implement ─────────────────────────────────►  /create-pr
                       + review:   /implement ──► /review (new chat) ──────────►  /create-pr
                       pipeline:   /implement-pipeline
                                   [implement-tests] ► implement ► [review] ► create-pr
```

`/specify` recommends the lane. You confirm it when you approve the plan.

| Lane | Use it for |
|---|---|
| Manual | Isolated bug, small follow-up on an established pattern |
| Pipeline + implement-tests | Unclear cause, several test layers, several repos |
| Pipeline + implement-tests + review | Auth, money, tenancy, schema, public contract, data fixes |

On the manual lane, `/implement` writes the tests first and reviews its own diff. On the pipeline, tests are a separate stage committed before product code, and `/review` is a fresh session that never sees the author's notes.

## Core skills

Six skills. The model column is the pipeline route. Calling a skill yourself uses the model in that skill's frontmatter.

| Skill | Role | Pipeline route |
|---|---|---|
| `/specify` | Researches the ticket and the code, asks only what the code can't answer, and writes a plan with no open decisions. Writes no code. | opus |
| `/implement-tests` | Writes every test before product code, with exact values from the plan, and proves each one fails because the feature is missing. Test files only. | `cursor:claude-sonnet-5-5-high` |
| `/implement` | Follows the plan until the tests pass. Does not change committed tests. | `cursor:grok-4.7-high` |
| `/review` | Proves bugs, leaks, and slow code, breaks the change on purpose to see if a test catches it, and polishes only changed lines. | `claude:opus:high` |
| `/create-pr` | Commits code and plan, pushes, and opens a draft PR from the repo's own template. | `cursor:grok-4.7-high` |
| `/implement-pipeline` | Runs the approved stages in order. Checks scope and tests itself. Retries a failed check, and resumes a stage after a question. | — |

## Utilities

`/diagnose-ci` · `/address-pr-comments` · `/test-on-staging` · `/migration-script` · `/add-rule` ·
`/open-rider` · `/sync-master` · `/support-agent`

## Files

```text
apaleo-sdd-lite/                 # this repo is also your workspace folder
├── AGENTS.md                    # always loaded: layout, git, commands, the Apaleo rules that matter most
├── worktree.sh                  # creates feature checkouts; parked clones stay on master
├── .claude/skills/<name>/       # the 14 skills
├── .claude/rules/               # path-scoped: C#, authorization, E2E (linked into .cursor/rules)
├── apaleo/  development/        # your clones (linked by setup.sh, untracked)
└── worktrees/<branch>/apaleo/   # feature code, its own git repo (untracked here)
    └── ai-plans/<ISSUE-ID>/     # plan.md, progress, red-proof, review reports — committed with the code
```

`/specify` commits the plan as the branch's first commit. Each later stage commits its report beside it, so the PR shows the spec and the code together.

## Make it yours

A review comment that keeps coming back goes into `/add-rule`. Anything else is an edit to the skill's Markdown and a pull request in this repo.
