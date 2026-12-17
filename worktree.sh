#!/usr/bin/env bash
# Create or reuse $ROOT/worktrees/<branch>/<repo>. Never switches a parked clone off master.
# Usage: worktree.sh <branch> [--from-master] [repo ...]
#   worktree.sh <login>/sl-123-foo --from-master
#   worktree.sh <login>/sl-123-foo apaleo development
# Exit 2 prints ASK: and means stop. Do not invent another git command.
set -euo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)"

die() { echo "ASK: $*" >&2; exit 2; }

FROM_MASTER=0
BRANCH=""
REPOS=()
for arg in "$@"; do
  case "$arg" in
    --from-master) FROM_MASTER=1 ;;
    -*) die "unknown option $arg" ;;
    *)
      if [[ -z "$BRANCH" ]]; then BRANCH="$arg"; else REPOS+=("$arg"); fi
      ;;
  esac
done

[[ -n "$BRANCH" ]] || die "pass a branch name"
[[ "$BRANCH" != "master" && "$BRANCH" != "main" ]] || die "refusing to create a feature worktree named $BRANCH"
[[ "$BRANCH" != *..* && "$BRANCH" != /* && "$BRANCH" != */ && "$BRANCH" != *//* ]] || die "refusing branch name $BRANCH"
[[ "$BRANCH" =~ ^[A-Za-z0-9][A-Za-z0-9._/-]*$ ]] || die "refusing branch name $BRANCH"
[[ ${#REPOS[@]} -gt 0 ]] || REPOS=(apaleo)

for repo in "${REPOS[@]}"; do
  [[ "$repo" =~ ^[A-Za-z0-9][A-Za-z0-9._-]*$ ]] || die "refusing repository name $repo"
done

WT="$ROOT/worktrees/$BRANCH"
mkdir -p "$WT"

ensure() {
  local name="$1"
  local source="$ROOT/$name"
  local dest="$WT/$name"
  local cur base
  [[ -e "$source" ]] || die "no parked clone at $source — run setup.sh $name first"
  git -C "$source" rev-parse --is-inside-work-tree >/dev/null 2>&1 || die "$source is not a git checkout"
  cur="$(git -C "$source" branch --show-current 2>/dev/null || true)"
  [[ "$cur" == "master" ]] || die "parked $name is on '${cur:-detached}', not master"
  [[ -z "$(git -C "$source" status --porcelain --untracked-files=no)" ]] || die "parked $name has uncommitted tracked changes"

  if git -C "$dest" rev-parse --is-inside-work-tree >/dev/null 2>&1; then
    cur="$(git -C "$dest" branch --show-current 2>/dev/null || true)"
    [[ "$cur" == "$BRANCH" ]] || die "$dest is on '${cur:-detached}', expected $BRANCH"
    echo "$name: reused $dest $(git -C "$dest" rev-parse --short HEAD)"
    return 0
  fi
  [[ ! -e "$dest" ]] || die "$dest exists but is not a git checkout"

  git -C "$source" fetch --prune --quiet origin 2>/dev/null || true
  if git -C "$source" show-ref --verify --quiet "refs/heads/$BRANCH"; then
    [[ "$FROM_MASTER" == "0" ]] || die "branch $BRANCH already exists in $name — omit --from-master"
    git -C "$source" worktree add "$dest" "$BRANCH" || die "could not add worktree $dest"
  elif git -C "$source" show-ref --verify --quiet "refs/remotes/origin/$BRANCH"; then
    [[ "$FROM_MASTER" == "0" ]] || die "branch $BRANCH already exists on origin in $name — omit --from-master"
    git -C "$source" worktree add --track -b "$BRANCH" "$dest" "origin/$BRANCH" || die "could not add worktree $dest"
  elif [[ "$FROM_MASTER" == "1" ]]; then
    base="origin/master"
    git -C "$source" show-ref --verify --quiet refs/remotes/origin/master || base="master"
    git -C "$source" worktree add --no-track -b "$BRANCH" "$dest" "$base" || die "could not create $dest from $base"
  else
    die "$name has no branch $BRANCH — pass --from-master to create it"
  fi

  cur="$(git -C "$source" branch --show-current 2>/dev/null || true)"
  [[ "$cur" == "master" ]] || die "parked $name moved off master while adding the worktree"
  echo "$name: created $dest $(git -C "$dest" rev-parse --short HEAD)"
}

for repo in "${REPOS[@]}"; do
  ensure "$repo"
done

echo "ROOT=$ROOT"
echo "WT=$WT"
echo "BRANCH=$BRANCH"
