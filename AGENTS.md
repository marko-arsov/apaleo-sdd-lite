# Apaleo workspace — SDD lite

Minimal spec-driven workflow: `/specify` → `/implement` or `/implement-pipeline`. Skills live in
`.claude/skills/<name>/SKILL.md`, path-scoped rules in `.claude/rules/`. If a personal skill has the
same name as one here, follow this workspace's file.

**Each product repo's own `AGENTS.md` wins** over this file and `.claude/rules` (for example
`apaleo/AGENTS.md`: constructors, comments, nullable). Read it before the first edit in that repo.

## Team skills (apaleo/agent-skills, declared in `.claude/settings.json`)

Use these instead of restating their content. If one isn't installed, say so and continue.

| When | Skill |
|---|---|
| Writing or reviewing C# | `clean-code` |
| Designing or reviewing an HTTP endpoint | `api-standards` (`resource-design`, `http-behavior`, `security`, `contract-lifecycle`) |
| Changing behaviour in an area with a known edge case | `casebook` |
| Writing E2E tests | `e2e-test-engineering` |

## Layout

```text
$ROOT/
├── apaleo/                                  # parked master checkout — never switch branches here
├── <other-repo>/                            # only when a task needs it
└── worktrees/<branch>/<repo>/               # all feature code
    └── ai-plans/<ISSUE-ID>/                 # $PLAN, committed with the code (in the main repo only)
        plan.md · progress.md · red-proof.md · review-<n>.md · state.md
```

`$ROOT` is this folder: the parent of the linked `apaleo/` checkout. Open `$ROOT` to run a skill.
Inside a worktree, `$ROOT` is the part of the path before `/worktrees/`.

`$PLAN` is `$ROOT/worktrees/<branch>/<repo>/ai-plans/<ISSUE-ID>/`, where `<repo>` is the branch's main
repo (usually apaleo). Find it with `ls $ROOT/worktrees/<branch>/*/ai-plans/*/plan.md`. The plan is part
of the feature: it is committed on the branch, reviewed in the PR, and merged with the code. Changes
to `$PLAN` are always in scope.

## Cursor session

`$ROOT` is the lite repo. The code you change is a different repo at
`$ROOT/worktrees/<branch>/<repo>`. Before the first edit, commit, or pull request, point the Cursor
chat at that checkout:

- `move_agent_to_root` to the feature checkout. One repo: `rootPath` is that path. Several:
  `rootPaths` lists those checkouts only, apaleo first. Never `$ROOT`, and never the
  `worktrees/<branch>` folder itself. That folder is not a git repo, so the diff and the commit
  button would stay on the lite repo.
- `SetActiveBranch` with `path` of the first checkout and `branchName` set to `<branch>`. Call it
  again after the first commit on the branch.

A headless `cursor-agent` uses `--workspace` set to that same checkout.

## Git

- Base `master`, remote `github.com/apaleo/<repo>`. Never push to master. Never force-push.
- Branch = the Linear issue's `gitBranchName` (`<github-login>/sl-<id>-<slug>`), same name in every repo.
- Commit subject: `SL-123 <imperative summary>`; schema-only `[DB-MIGRATION] SL-123 …`.
- New worktree: `$ROOT/worktree.sh <branch> --from-master [repo ...]`. An existing branch:
  `$ROOT/worktree.sh <branch> [repo ...]`. Default repo is `apaleo`. The script refuses to switch a
  parked clone off `master`. `apaleo` is linked once with `./setup.sh <path>`. A repo the plan
  names that is not under `$ROOT` → `$ROOT/setup.sh <repo>` finds a local clone or clones it.
  `ASK:` means stop and ask which path.

## Commands (run inside the repo's worktree)

```bash
dotnet build Apaleo.sln -c Debug
dotnet test test/Apaleo.<Area>.Tests/Apaleo.<Area>.Tests.csproj -c Debug --filter 'FullyQualifiedName~Foo'
APALEO_TreatWarningsAsErrors=True APALEO_RunAnalyzersDuringBuild=True dotnet build Apaleo.sln -c Release  # CI-equivalent
# E2E, one file, from apaleo/e2e (local stack from development running, GitHub Packages auth)
yarn test -- tests/<area>/<file>-spec.ts
# Payment E2E, from development
npm run test:file -- ./src/tests/payment/<file>-spec.ts
```

Never run the full E2E suite locally. Never run destructive tests against staging or production.

## The Apaleo rules behind the worst bugs

- Copy the nearest same-domain neighbour; cite `repo/path:line` before creating a type.
- Tenancy: account via `IScopeContext` + EF `AccountCode`; property via OPA + `IEntityPropertyIdsRetriever`.
  A missing property check is a data leak (IDOR).
- Authorization is OPA-first. Every new action needs a matching `endpoint_permissions` entry. Prefer the
  default `core/decision`.
- Public v1 Swagger contracts are stable. Regenerate `e2e/proxy/<module>`; never hand-edit generated code.
- Migrations use Taskfile and deploy-ahead order; never combine a drop/rename with removing the entity property.
- Never weaken, skip, delete, or filter out a test to get green.

## Never

- Secrets in tracked files, plans, or PR text. Never commit a `.npmrc` token or an Identity-scope strip.
- Refactors outside the approved plan.
- Post comments, resolve threads, or message people as the user without explicit approval of that exact text.
