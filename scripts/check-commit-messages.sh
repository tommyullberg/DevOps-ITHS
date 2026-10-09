#!/usr/bin/env bash
# Check that commit messages follow Conventional Commits.
# In a pull request, every commit in it is checked. Otherwise only the latest commit.
set -euo pipefail

PATTERN="^(feat|fix|docs|chore|refactor|test|ci|build|style|perf)(\([a-zA-Z0-9_ -]+\))?!?: .+"
EXCEPTION_PATTERN="^(Merge|Revert) "

if [ -n "${BASE_REF:-}" ]; then
  COMMITS=$(git log --format="%s" "origin/$BASE_REF..HEAD")
else
  COMMITS=$(git log -1 --format="%s")
fi

FAIL=0

echo "==> Checking the commit messages"
while IFS= read -r msg; do
  # Skip empty lines if any
  if [ -z "$msg" ]; then
    continue
  fi

  # Git's own messages for merges and reverts are fine as they are.
  if [[ "$msg" =~ $EXCEPTION_PATTERN ]]; then
    echo "  ok    $msg (Exception)"
    continue
  fi

  if [[ "$msg" =~ $PATTERN ]]; then
    echo "  ok    $msg"
  else
    echo "  FAIL  $msg"
    FAIL=1
  fi
done <<< "$COMMITS"

if [ "$FAIL" -ne 0 ]; then
  echo "Error: One or more commit messages violate the Conventional Commits rules."
  exit "$FAIL"
fi

echo "All commit messages passed the check."
exit 0