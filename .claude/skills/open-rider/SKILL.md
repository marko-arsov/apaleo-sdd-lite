---
name: open-rider
description: Open JetBrains Rider on a feature branch's apaleo worktree.
disable-model-invocation: true
argument-hint: "<branch | issue id | PR url>"
model: haiku
---

# Open Rider

1. Resolve the branch: an issue id (`sl-123` or `sl123`), PR URL, or branch → the matching
   `$ROOT/worktrees/<branch>/`; no argument → the worktree you are in. Several matches → ask.
2. `open -a Rider "$ROOT/worktrees/<branch>/apaleo/Apaleo.sln"` (another repo or solution only when asked).
3. Report the path. Nothing else.
