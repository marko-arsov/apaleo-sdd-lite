#!/usr/bin/env bash
# Make this folder an Apaleo SDD workspace: link (or clone) the repos it works on, kept on master.
# Usage: ./setup.sh [apaleo-path] [development-path] [repo[=path] ...]      — safe to re-run.
#   ./setup.sh ~/code/apaleo ~/code/development     link your existing clones
#   ./setup.sh webhook=~/code/webhook docs           add more apaleo repos (link, or clone when no path)
set -euo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)"

attach() {
  local name="$1" src="${2:-}" dest="$ROOT/$1"
  if [[ -e "$dest" ]]; then
    echo "ok     $name"
  elif [[ -n "$src" ]]; then
    src="$(cd "${src/#\~/$HOME}" && pwd -P)"
    if [[ "$(git -C "$src" rev-parse --show-toplevel 2>/dev/null)" != "$src" ]]; then
      echo "error  $src is not the top of a git clone" >&2; exit 2
    fi
    git -C "$src" remote get-url origin | grep -qiE "apaleo/$name(\.git)?$" \
      || echo "warn   $src origin is not apaleo/$name"
    ln -s "$src" "$dest"
    echo "linked $name -> $src"
  else
    git clone "https://github.com/apaleo/$name.git" "$dest"
    echo "cloned $name"
  fi
  local branch
  branch="$(git -C "$dest" branch --show-current)"
  [[ "$branch" == "master" ]] || echo "warn   $name is on '$branch'; parked checkouts should stay on master"
}

paths=()
for arg in "$@"; do
  case "$arg" in
    *=*) attach "${arg%%=*}" "${arg#*=}" ;;
    */*|.|~*) paths+=("$arg") ;;
    *) attach "$arg" ;;
  esac
done
attach apaleo "${paths[0]:-}"
attach development "${paths[1]:-}"
mkdir -p "$ROOT/worktrees"
echo "Ready. Run: cd \"$ROOT\" && claude   then   /specify SL-123"
