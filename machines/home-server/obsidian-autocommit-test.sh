#!/usr/bin/env bash
set -euo pipefail

script=$(cd "$(dirname "$0")" && pwd)/obsidian-autocommit.sh
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
export GIT_CONFIG_NOSYSTEM=1 GIT_CONFIG_GLOBAL=/dev/null GIT_AUTHOR_NAME=Test GIT_AUTHOR_EMAIL=test@example.invalid
export GIT_COMMITTER_NAME=$GIT_AUTHOR_NAME GIT_COMMITTER_EMAIL=$GIT_AUTHOR_EMAIL

setup() {
  dir=$tmp/$1
  mkdir "$dir"
  git init -q --bare -b main "$dir/origin"
  git clone -q "$dir/origin" "$dir/peer"
  (
    cd "$dir/peer"
    printf 'base\n' > note.md
    printf 'ignored.md\n' > .gitignore
    git add -A && git commit -qm base && git push -q origin main
  )
  git clone -q "$dir/origin" "$dir/vault"
  cd "$dir/vault"
  before=$(git rev-parse HEAD)
}

remote_commit() (
  cd "$dir/peer"
  printf '%s\n' "$2" > "$1"
  git add -f -- "$1"
  git commit -qm remote
  git push -q origin main
)

remote_head() { git --git-dir="$dir/origin" rev-parse main; }
sync_vault() { bash "$script" test@example.invalid; }
must_fail() {
  if sync_vault; then
    echo "Expected sync to fail in $dir" >&2
    exit 1
  fi
}

setup fast-forward
remote_commit note.md remote
upstream=$(remote_head)
printf 'local\n' > local.md
sync_vault
[[ $(cat note.md) == remote && $(cat local.md) == local ]]
[[ $(git rev-parse HEAD^) == "$upstream" && $(git rev-parse HEAD) == "$(remote_head)" ]]

setup clean-fast-forward
remote_commit note.md remote
sync_vault
[[ $(cat note.md) == remote && $(git rev-parse HEAD) == "$(remote_head)" ]]

setup overlapping-edits
remote_commit note.md remote
printf 'local\n' > note.md
must_fail
[[ $(cat note.md) == local && $(git rev-parse HEAD) == "$before" ]]
git diff --cached --quiet

setup ignored-collision
remote_commit ignored.md remote
printf 'ignored local\n' > ignored.md
must_fail
[[ $(cat ignored.md) == 'ignored local' && $(git rev-parse HEAD) == "$before" ]]

setup merge-divergence
printf 'local\n' > local.md
git add -A && git commit -qm local
local_commit=$(git rev-parse HEAD)
remote_commit note.md remote
upstream=$(remote_head)
sync_vault
[[ $(git rev-parse HEAD^1) == "$local_commit" && $(git rev-parse HEAD^2) == "$upstream" ]]
[[ $(cat note.md) == remote && $(cat local.md) == local && $(git rev-parse HEAD) == "$(remote_head)" ]]

setup conflicting-divergence
printf 'local\n' > note.md
git add -A && git commit -qm local
local_commit=$(git rev-parse HEAD)
remote_commit note.md remote
upstream=$(remote_head)
must_fail
[[ $(cat note.md) == local && $(git rev-parse HEAD) == "$local_commit" && $(remote_head) == "$upstream" ]]
[[ -z $(git status --porcelain) && ! -e .git/MERGE_HEAD ]]

setup push-retry
printf '#!/bin/sh\nexit 1\n' > "$dir/origin/hooks/pre-receive"
chmod +x "$dir/origin/hooks/pre-receive"
printf 'local\n' > local.md
must_fail
local_commit=$(git rev-parse HEAD)
[[ $local_commit != "$before" && $(remote_head) == "$before" && -z $(git status --porcelain) ]]
rm "$dir/origin/hooks/pre-receive"
sync_vault
[[ $(remote_head) == "$local_commit" ]]

setup fetch-failure
git remote set-url origin "$dir/missing"
printf 'local\n' > local.md
must_fail
[[ $(git rev-parse HEAD) == "$before" && $(cat local.md) == local ]]
git diff --cached --quiet

setup wrong-branch
git switch -qc other
printf 'local\n' > local.md
must_fail
[[ $(git rev-parse HEAD) == "$before" && $(cat local.md) == local ]]
git diff --cached --quiet

echo "All 9 Obsidian auto-sync scenarios passed."
