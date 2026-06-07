#!/bin/bash
# Commit and push workspace changes.
# Usage: bash .scripts/commit-push.sh "<short message>"
# Used by the bot at the end of any turn where workspace files changed.

set -e
cd /root/workout

msg="${1:-auto: workspace update}"

git add -A

# nothing to commit -> exit quietly
if git diff --cached --quiet; then
  echo 'no changes to commit'
  exit 0
fi

# show what is about to be committed
echo '--- staged ---'
git diff --cached --stat | tail -10

# commit (pre-commit hook enforces append-only on muscle ledgers)
if ! git commit -m "$msg" 2>&1 | tee /tmp/last-commit.log; then
  echo 'COMMIT REJECTED. See above. Working tree intact, changes NOT pushed.' >&2
  exit 2
fi

# push (only if remote exists)
if git remote -v | grep -q origin; then
  git push origin HEAD 2>&1 | tee /tmp/last-push.log
else
  echo 'no remote origin configured yet, commit local only'
fi
