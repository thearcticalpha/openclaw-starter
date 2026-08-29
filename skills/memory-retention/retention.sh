#!/usr/bin/env bash
# retention.sh - commit and push agent memory. Safe to call from a session-end hook.
#
# Design contract: this script ALWAYS exits 0. A failing backup must never block the
# agent from exiting. Failures are recorded in .BACKUP_FAILED instead of being raised,
# so surface that marker somewhere you will actually see it.
#
# Usage: retention.sh [REPO_DIR]
#   REPO_DIR defaults to $AGENT_MEMORY_DIR, then to this script's own repo root.

set -uo pipefail

REPO="${1:-${AGENT_MEMORY_DIR:-}}"
if [ -z "$REPO" ]; then
  REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")" && git rev-parse --show-toplevel 2>/dev/null)" || REPO=""
fi

MARKER="$REPO/.BACKUP_FAILED"

fail() {
  # Record and move on. Never propagate a non-zero status.
  [ -n "$REPO" ] && [ -d "$REPO" ] && printf '%s | %s\n' "$(date '+%Y-%m-%d %H:%M:%S')" "$1" >> "$MARKER"
  echo "memory-retention: $1" >&2
  exit 0
}

[ -n "$REPO" ] && [ -d "$REPO/.git" ] || fail "not a git repo: ${REPO:-<unresolved>}"
cd "$REPO" || fail "cannot cd to $REPO"

BRANCH="$(git symbolic-ref --quiet --short HEAD 2>/dev/null || echo main)"

git add -A || fail "git add failed"

# Exits 0 when nothing is staged, so commit only runs when there is real change.
if git diff --staged --quiet; then
  echo "memory-retention: nothing to commit"
else
  git commit -q -m "auto: $(date '+%Y-%m-%d %H:%M:%S')" || fail "commit failed"
fi

# Nothing to push to. Local git history is still a valid backup, so this is success.
REMOTES="$(git remote)"
if [ -z "$REMOTES" ]; then
  rm -f "$MARKER"
  echo "memory-retention: committed locally (no remotes configured)"
  exit 0
fi

# Rebase before pushing or a second machine will diverge and stay diverged.
if git ls-remote --exit-code origin >/dev/null 2>&1; then
  git pull --rebase --quiet origin "$BRANCH" 2>/dev/null || {
    git rebase --abort 2>/dev/null || true
    fail "pull --rebase failed, likely a conflict. Resolve manually in $REPO"
  }
fi

PUSH_FAILED=""
for remote in $REMOTES; do
  # -u on first push sets upstream, so 'git status -sb' can report ahead/behind later.
  if git rev-parse --abbrev-ref "$BRANCH@{upstream}" >/dev/null 2>&1; then
    git push --quiet "$remote" "$BRANCH" 2>/dev/null || PUSH_FAILED="$PUSH_FAILED $remote"
  else
    git push --quiet -u "$remote" "$BRANCH" 2>/dev/null || PUSH_FAILED="$PUSH_FAILED $remote"
  fi
done

if [ -n "$PUSH_FAILED" ]; then
  fail "push failed to:$PUSH_FAILED (check auth with 'gh auth status', or network)"
fi

# Clean slate only once a full cycle succeeds.
rm -f "$MARKER"
echo "memory-retention: backed up to$(printf ' %s' $REMOTES)"
exit 0
