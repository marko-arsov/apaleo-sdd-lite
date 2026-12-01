#!/usr/bin/env bash
# Make this folder an Apaleo SDD workspace: link (or clone) apaleo and development next to it.
# Usage: ./setup.sh [path-to-apaleo-clone] [path-to-development-clone]   — safe to re-run.
set -euo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)"

attach() {
  local name="$1" src="${2:-}" dest="$ROOT/$1"
  if [[ -e "$dest" ]]; then
    echo "ok     $name"
  elif [[ -n "$src" ]]; then
    src="$(cd "$src" && pwd -P)"
    git -C "$src" rev-parse --git-dir >/dev/null
    ln -s "$src" "$dest"
    echo "linked $name -> $src"
  else
    git clone "git@github.com:apaleo/$name.git" "$dest"
    echo "cloned $name"
  fi
  local branch
  branch="$(git -C "$dest" branch --show-current)"
  [[ "$branch" == "master" ]] || echo "warn   $name is on '$branch'; parked checkouts should stay on master"
}

attach apaleo "${1:-}"
attach development "${2:-}"
mkdir -p "$ROOT/worktrees" "$ROOT/ai-plans"
echo "Ready. Run: cd \"$ROOT\" && claude   then   /specify SL-123"
