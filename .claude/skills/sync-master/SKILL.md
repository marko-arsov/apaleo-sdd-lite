---
name: sync-master
description: Merge origin/master into a feature branch's worktrees, resolving clear conflicts and asking when a collision is unsafe. Never rebases or pushes.
disable-model-invocation: true
argument-hint: "<branch>"
---

# Sync master

For each repo under `$ROOT/worktrees/<branch>/`:

1. It must be clean and on `<branch>`; otherwise stop.
2. `git fetch origin && git merge origin/master`. Clean → next repo.
3. Conflicts: understand both sides (`git diff`, `git log --merge --oneline`, `plan.md`) and keep both
   intents. Never `-X ours` or `-X theirs`. A collision in behaviour, contract, migration, auth, money,
   or tests that isn't obviously safe → ask, and leave the merge state as it is.
4. No conflict markers left (`rg '^(<<<<<<<|>>>>>>>)'`), build the touched projects, `git commit --no-edit`.

Report per repo: up to date · merged · conflicts resolved (files, trade-offs) · checks run.
