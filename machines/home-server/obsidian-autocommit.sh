#!/usr/bin/env bash
set -euo pipefail

# Run from the root of the vault checkout. The systemd unit serializes runs.
email=$1
export GIT_TERMINAL_PROMPT=0

die() {
  printf '%s\n' "$*" >&2
  exit 1
}

[[ $(git rev-parse --show-prefix) == "" ]] || die "Run from the vault checkout root."
[[ $(git symbolic-ref --quiet --short HEAD) == main ]] ||
  die "Vault sync expects a checked-out main branch; nothing changed."

for state in MERGE_HEAD CHERRY_PICK_HEAD REVERT_HEAD rebase-merge rebase-apply sequencer BISECT_LOG; do
  state_path=$(git rev-parse --git-path "$state")
  [[ ! -e $state_path ]] || die "Git operation in progress ($state); resolve it before syncing."
done

git fetch --no-tags origin refs/heads/main
remote_main=$(git rev-parse --verify 'FETCH_HEAD^{commit}')

git_as_sync() {
  git -c user.name=home-server -c "user.email=$email" "$@"
}

if git merge-base --is-ancestor "$remote_main" HEAD; then
  : # Already current, or retrying a previously committed local change.
elif git merge-base --is-ancestor HEAD "$remote_main"; then
  # Git refuses overlapping tracked or untracked edits. Protect ignored files, too.
  git_as_sync merge --ff-only --no-autostash --no-overwrite-ignore "$remote_main" ||
    die "Could not fast-forward vault main; local edits need review. No auto-commit or push."
else
  status=$(git status --porcelain --untracked-files=normal)
  [[ -z $status ]] || die "Vault branches diverged while local edits are present; review before syncing."

  # Check the merge without touching the live Syncthing worktree or index.
  git merge-tree --write-tree HEAD "$remote_main" >/dev/null ||
    die "Vault branches cannot merge cleanly; resolve the divergence manually. No auto-commit or push."
  git_as_sync merge --no-edit --no-autostash --no-overwrite-ignore "$remote_main" ||
    die "Vault merge stopped; inspect git status before retrying. No auto-commit or push."
fi

git add -A
if git diff --cached --quiet; then
  :
else
  diff_status=$?
  [[ $diff_status -eq 1 ]] || die "Could not inspect the staged vault changes."
  git_as_sync commit -m "auto: $(date -u +%Y-%m-%dT%H:%M:%SZ)"
fi

# A competing remote update rejects this ordinary push. The next run fetches
# again and retries even if all local changes were already committed.
if [[ $(git rev-parse HEAD) != "$remote_main" ]]; then
  git push --no-force --no-follow-tags origin HEAD:refs/heads/main
fi
