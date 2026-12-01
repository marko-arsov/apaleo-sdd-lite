# Apaleo SDD lite

Spec-driven development for Apaleo, kept small on purpose: **6 core skills, 8 utilities, one plan
file, no scripts or runtime.** Each skill is a short Markdown file you can read in two minutes.

- **Minimal.** Plan → build → check → PR. Nothing else to learn.
- **Spec ships with the code.** `ai-plans/<ISSUE-ID>/plan.md` is committed on the branch and reviewed in the PR.
- **Token-conscious.** One `plan.md` is the only handoff between stages. Skills load only when you call
  them. C#, auth, and E2E rules load only when a file on those paths is touched.
- **Apaleo-specific.** OPA and tenancy, stable v1 contracts, migrations, E2E layout, and Linear branch
  names are built in.

## Setup (one minute)

```bash
git clone git@github.com:marko-arsov/apaleo-sdd-lite.git ~/Developer/apaleo-sdd-lite
cd ~/Developer/apaleo-sdd-lite
./setup.sh ~/path/to/apaleo ~/path/to/development   # links your clones; no paths = fresh clones
./setup.sh webhook=~/path/to/webhook docs            # optional: more apaleo repos (link, or clone)
claude
```

Then `/specify SL-123`.

## The flow

```text
/specify ──approve──►  manual:     /implement ─────────────────────────────────►  /create-pr
                       + review:   /implement ──► /review (new chat) ──────────►  /create-pr
                       pipeline:   /implement-pipeline
                                   [implement-tests] ► implement ► [review] ► create-pr
```

`/specify` recommends the lane; you confirm it when you approve the plan.

| Lane | Use it for |
|---|---|
| Manual | Isolated bug, small follow-up on an established pattern |
| Pipeline + implement-tests | Unclear cause, several test layers, several repos |
| Pipeline + implement-tests + review | Auth, money, tenancy, schema, public contract, data fixes |

## Core skills

| Skill | Role | Default model (pipeline route) |
|---|---|---|
| `/specify` | **Planner.** Researches ticket and code, asks only what the code can't answer (with a recommended answer), writes a plan with zero open decisions, fixes which files later stages may touch. Writes no code. | opus |
| `/implement` | **Builder.** Follows the plan step by step, copying existing patterns, until the tests pass. Can't change committed tests. Manual lane: writes the tests first and reviews its own diff. | `cursor:grok-4.7-high` |
| `/implement-tests` | **Test writer.** All tests before product code, exact values from the plan, data a wrong implementation fails on, proven red. Test files only. | `cursor:claude-sonnet-5-5-high` |
| `/review` | **Independent checker.** Fresh context, never sees the author's notes. Proven bugs, leaks, slow code; breaks the code on purpose to check the tests; polishes changed lines; catches weakened tests. | `claude:opus:high` |
| `/create-pr` | Commits code and plan, pushes, opens a draft PR filled from the repo's own PR template. | `claude:sonnet:low` |
| `/implement-pipeline` | **Orchestrator.** Runs the approved stages, each in a fresh headless Claude Code or Cursor session on its own model, handing off only through files. Re-runs the tests itself, restores weakened tests, retries, and resumes a stage after a question. | — |

## Utilities

`/diagnose-ci` · `/address-pr-comments` · `/test-on-staging` · `/migration-script` · `/add-rule` ·
`/open-rider` · `/sync-master` · `/support-agent`

## Files

```text
apaleo-sdd-lite/                 # this repo is also your workspace folder
├── AGENTS.md                    # always loaded: layout, git, commands, the Apaleo rules that matter most
├── .claude/skills/<name>/       # the 14 skills
├── .claude/rules/               # path-scoped: C#, authorization, E2E (linked into .cursor/rules)
├── apaleo/  development/        # your clones (linked by setup.sh, untracked)
└── worktrees/<branch>/apaleo/   # feature code (untracked here)
    └── ai-plans/<ISSUE-ID>/     # plan.md + progress, red-proof, review reports — committed with the code
```

The plan is part of the change: `/specify` commits it as the branch's first commit, every stage
commits its report next to it, and reviewers see spec and code together in the PR.

## Make it yours

Recurring review comment → `/add-rule`. Anything else → edit the skill's Markdown and open a PR here.
