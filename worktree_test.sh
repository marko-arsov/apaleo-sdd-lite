#!/usr/bin/env bash
# Exercises worktree.sh against a temporary clone. Does not touch real apaleo checkouts.
set -euo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT

git init -q -b master "$TMP/origin"
git -C "$TMP/origin" config user.email "worktree-test@example.com"
git -C "$TMP/origin" config user.name "worktree test"
echo one > "$TMP/origin/README.md"
git -C "$TMP/origin" add README.md
git -C "$TMP/origin" commit -q -m "one"

git clone -q "$TMP/origin" "$TMP/lite/apaleo"
git -C "$TMP/lite/apaleo" config user.email "worktree-test@example.com"
git -C "$TMP/lite/apaleo" config user.name "worktree test"
cp "$ROOT/worktree.sh" "$TMP/lite/worktree.sh"
chmod +x "$TMP/lite/worktree.sh"

fail() { echo "FAIL: $*" >&2; exit 1; }
expect_ask() {
  local out
  set +e
  out="$("$TMP/lite/worktree.sh" "$@" 2>&1)"
  local code=$?
  set -e
  [[ "$code" == "2" ]] || fail "expected exit 2 for [$*], got $code: $out"
  [[ "$out" == ASK:* ]] || fail "expected ASK for [$*]: $out"
}

expect_ask master
expect_ask feature missing-repo

out="$("$TMP/lite/worktree.sh" login/sl-1-demo --from-master)"
[[ "$out" == *"apaleo: created "* ]] || fail "create: $out"
[[ "$(git -C "$TMP/lite/apaleo" branch --show-current)" == "master" ]] || fail "parked clone left master"
[[ "$(git -C "$TMP/lite/worktrees/login/sl-1-demo/apaleo" branch --show-current)" == "login/sl-1-demo" ]] || fail "worktree branch"
[[ "$(git -C "$TMP/lite/worktrees/login/sl-1-demo/apaleo" rev-parse HEAD)" == "$(git -C "$TMP/lite/apaleo" rev-parse HEAD)" ]] || fail "worktree is not at master"
if git -C "$TMP/lite/worktrees/login/sl-1-demo/apaleo" rev-parse --abbrev-ref --symbolic-full-name '@{u}' >/dev/null 2>&1; then
  fail "new branch tracks a remote; git push could aim at master"
fi

out="$("$TMP/lite/worktree.sh" login/sl-1-demo apaleo)"
[[ "$out" == *"apaleo: reused "* ]] || fail "reuse: $out"
out="$("$TMP/lite/worktree.sh" login/sl-1-demo --from-master)"
[[ "$out" == *"apaleo: reused "* ]] || fail "from-master reuses an existing checkout: $out"
git -C "$TMP/lite/apaleo" worktree remove "$TMP/lite/worktrees/login/sl-1-demo/apaleo"
expect_ask login/sl-1-demo --from-master

git -C "$TMP/lite/apaleo" checkout -q -b other
expect_ask login/sl-2-other --from-master
git -C "$TMP/lite/apaleo" checkout -q master

echo dirty >> "$TMP/lite/apaleo/README.md"
expect_ask login/sl-3-dirty --from-master
git -C "$TMP/lite/apaleo" checkout -q -- README.md

mkdir -p "$TMP/lite/worktrees/login/sl-4-blocked/apaleo"
echo x > "$TMP/lite/worktrees/login/sl-4-blocked/apaleo/file"
expect_ask login/sl-4-blocked --from-master

# Core loop: specify commits the plan, implement commits code, create-pr pushes.
# The lite folder is its own repo. Those commits must land in the feature checkout.
WALK="$TMP/walk"
git init -q --bare -b master "$WALK/remote.git"
git init -q -b master "$WALK/seed"
git -C "$WALK/seed" config user.email "worktree-test@example.com"
git -C "$WALK/seed" config user.name "worktree test"
mkdir -p "$WALK/seed/src" "$WALK/seed/.github"
echo 'class Hello {}' > "$WALK/seed/src/Hello.cs"
printf '%s\n' '## What and why' '<!-- why -->' > "$WALK/seed/.github/pull_request_template.md"
git -C "$WALK/seed" add .
git -C "$WALK/seed" commit -q -m "seed"
git -C "$WALK/seed" remote add origin "$WALK/remote.git"
git -C "$WALK/seed" push -q origin master
git clone -q -b master "$WALK/remote.git" "$WALK/lite/apaleo"
git -C "$WALK/lite/apaleo" config user.email "worktree-test@example.com"
git -C "$WALK/lite/apaleo" config user.name "worktree test"
cp "$ROOT/worktree.sh" "$WALK/lite/worktree.sh"
chmod +x "$WALK/lite/worktree.sh"
git init -q -b master "$WALK/lite"
git -C "$WALK/lite" config user.email "worktree-test@example.com"
git -C "$WALK/lite" config user.name "worktree test"
printf '%s\n' '/*' '!/.gitignore' '!/worktree.sh' > "$WALK/lite/.gitignore"
git -C "$WALK/lite" add .gitignore worktree.sh
git -C "$WALK/lite" commit -q -m "lite"
parked="$(git -C "$WALK/lite/apaleo" rev-parse HEAD)"
branch="login/sl-9-workflow"
walk_out="$("$WALK/lite/worktree.sh" "$branch" --from-master)"
wt="$WALK/lite/worktrees/$branch/apaleo"
[[ "$walk_out" == *"apaleo: created "* ]] || fail "workflow create: $walk_out"
wt_real="$(cd "$wt" && pwd -P)"
[[ "$(git -C "$wt" rev-parse --show-toplevel)" == "$wt_real" ]] || fail "feature checkout is not its own git root"
[[ "$(git -C "$WALK/lite" rev-parse --show-toplevel)" != "$wt" ]] || fail "lite folder and feature checkout are the same repo"
[[ "$(git -C "$WALK/lite/apaleo" branch --show-current)" == "master" ]] || fail "workflow moved parked master"
[[ "$(git -C "$WALK/lite/apaleo" rev-parse HEAD)" == "$parked" ]] || fail "workflow moved parked HEAD"
mkdir -p "$wt/ai-plans/SL-9"
printf '%s\n' '# SL-9 Add a greeting' '## Tests' '| AC-1 | unit | src/Hello.cs | Hello | true |' > "$wt/ai-plans/SL-9/plan.md"
git -C "$wt" add ai-plans
git -C "$wt" commit -q -m "SL-9 Add plan for a greeting"
echo 'class Hello { void Hi() {} }' > "$wt/src/Hello.cs"
git -C "$wt" add src/Hello.cs
git -C "$wt" commit -q -m "SL-9 Add a greeting"
[[ "$(git -C "$wt" branch --show-current)" == "$branch" ]] || fail "implement commit left the feature branch"
[[ "$(git -C "$WALK/lite" log --oneline)" != *"SL-9"* ]] || fail "feature commit landed on the lite repo"
git -C "$wt" push -q -u origin "$branch"
[[ "$(git --git-dir="$WALK/remote.git" rev-parse "refs/heads/$branch")" == "$(git -C "$wt" rev-parse HEAD)" ]] || fail "push did not update origin"
echo 'class Other {}' > "$WALK/seed/src/Other.cs"
git -C "$WALK/seed" add src/Other.cs
git -C "$WALK/seed" commit -q -m "master moves"
git -C "$WALK/seed" push -q origin master
git -C "$wt" fetch -q origin
git -C "$wt" merge -q --no-edit origin/master
[[ -z "$(git -C "$wt" diff --name-only --diff-filter=U)" ]] || fail "sync-master left conflicts"
[[ "$(git -C "$WALK/lite/apaleo" rev-parse HEAD)" == "$parked" ]] || fail "sync-master moved the parked clone"

echo "ok"
