# Apaleo SDD lite

A small copy of the [Apaleo agent workflow](https://github.com/marko-arsov/apaleo-agent-workflow).
You plan a change, build it, and open a draft pull request. The team session notes are in
[SDD Day, Team A](https://app.notion.com/p/apaleo/SDD-Day-Team-A-42904b9ee10b8174bd52c750871f1f20).

## Setup

```bash
git clone git@github.com:marko-arsov/apaleo-sdd-lite.git
cd apaleo-sdd-lite
./setup.sh ~/path/to/apaleo
```

Open `apaleo-sdd-lite` in Cursor or Claude and run the skills there. `setup.sh` puts a link called `apaleo/` inside it, pointing at your clone. Your clone stays on `master`.

## A task

1. `/specify SL-123`. The agent reads the ticket and the code, creates `worktrees/<branch>/apaleo`, and writes the plan at `worktrees/<branch>/apaleo/ai-plans/SL-123/plan.md`. It stops and shows you the plan. If the change needs a repo the ticket never names, it searches the apaleo org on GitHub and links that repo too.
2. You approve. That commits the plan as the first commit on the feature branch. It does not push. The plan is part of the apaleo pull request, next to the code.
3. Run the next command in this same folder, in a new chat. A small change is `/implement <branch>`, then `/create-pr <branch>`. Auth, money, tenancy, schema, or a public contract is `/implement-pipeline <branch>`, which writes the failing tests, builds, reviews, and opens the draft pull request.

`/create-pr` pushes the branch and opens the draft. In Cursor, point the chat at `worktrees/<branch>/apaleo` before the first edit, or the diff stays on this lite folder.

## Skills

| Skill | What it does |
|---|---|
| `/specify` | Writes the plan. No code. |
| `/implement` | Builds until the tests pass. On a small change it writes the tests first. |
| `/implement-tests` | Writes the tests before any product code, and proves they fail. |
| `/review` | Checks the diff in a fresh session. |
| `/create-pr` | Pushes and opens a draft pull request from the repo's template. |
| `/implement-pipeline` | Runs the approved stages, in order, each in a fresh session. |

Also: `/diagnose-ci`, `/address-pr-comments`, `/test-on-staging`, `/migration-script`, `/add-rule`, `/open-rider`, `/sync-master`, `/support-agent`.
