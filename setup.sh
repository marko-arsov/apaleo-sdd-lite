#!/usr/bin/env bash
# Make this folder an Apaleo SDD workspace: link (or clone) the repos it works on, kept on master.
# Usage: ./setup.sh [apaleo-path] [repo[=path] ...]      — safe to re-run.
#   ./setup.sh ~/code/apaleo                 link your apaleo clone
#   ./setup.sh                               find a local apaleo clone, or clone it
#   ./setup.sh webhook=~/code/webhook docs   add a repo a task needs
# ASK: on stderr and exit 2 means stop and ask. Do not guess another path.
set -euo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)"

discover() {
  local name="$1"
  local dir resolved seen h
  local -a hits=()
  local -a candidates=(
    "$ROOT/../$name"
    "$HOME/Developer/$name"
    "$HOME/Developer/Apaleo/$name"
    "$HOME/code/$name"
    "$HOME/src/$name"
    "$HOME/repos/$name"
    "$HOME/projects/$name"
  )
  for dir in "${candidates[@]}"; do
    [[ -e "$dir/.git" ]] || continue
    resolved="$(cd "$dir" && pwd -P)"
    [[ "$(git -C "$resolved" rev-parse --show-toplevel 2>/dev/null || true)" == "$resolved" ]] || continue
    git -C "$resolved" remote get-url origin 2>/dev/null | grep -qiE "github.com[:/]apaleo/${name}(\.git)?$" || continue
    seen=0
    if [[ ${#hits[@]} -gt 0 ]]; then
      for h in "${hits[@]}"; do
        [[ "$h" == "$resolved" ]] && seen=1
      done
    fi
    [[ "$seen" -eq 1 ]] && continue
    hits+=("$resolved")
  done
  if [[ ${#hits[@]} -eq 1 ]]; then
    echo "${hits[0]}"
    return 0
  fi
  if [[ ${#hits[@]} -gt 1 ]]; then
    echo "ASK: several clones of $name. Pass one path: ./setup.sh $name=<path>" >&2
    for h in "${hits[@]}"; do echo "ASK: $h" >&2; done
    return 2
  fi
  return 1
}

attach() {
  local name="$1" src="${2:-}" dest="$ROOT/$1"
  local found discover_status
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
    found="$(discover "$name")" && discover_status=0 || discover_status=$?
    if [[ "$discover_status" -eq 0 ]]; then
      ln -s "$found" "$dest"
      echo "linked $name -> $found"
    elif [[ "$discover_status" -eq 2 ]]; then
      exit 2
    else
      git clone "https://github.com/apaleo/$name.git" "$dest"
      echo "cloned $name"
    fi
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
if [[ ${#paths[@]} -gt 1 ]]; then
  echo "ASK: pass the apaleo clone only. Another repo is ./setup.sh name=<path>" >&2
  exit 2
fi
if [[ ${#paths[@]} -eq 1 ]]; then
  attach apaleo "${paths[0]}"
elif [[ $# -eq 0 ]]; then
  attach apaleo
fi
mkdir -p "$ROOT/worktrees"
echo "Ready."
