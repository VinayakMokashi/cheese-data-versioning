#!/usr/bin/env bash
# data-versioning README "Update Git to track the DVC metadata", run OUTSIDE the container (Git Bash),
# up to the tag; the push (`git push --atomic origin main <tag>`) comes after the checks in the README's running notes.
#   git status; git add .; git commit -m "Track initial cheese dataset with DVC"
#   git tag -a dataset_v20 -m "First version of cheese dataset"
# CHANGED: `git reset -q` before `git add .`: `dvc init` inside the container staged .dvcignore with mode 755
#          (files on the Windows bind mount look executable in Linux); resetting the index to the last commit
#          first keeps the normal mode (core.filemode=false here), so the commit has no mode change.
# Safety: stops if the staged changes hold key material or an email, or touch files other than the expected ones.
# Commit and tag use your git identity (~/.gitconfig); no co-author line.
# Usage (from the repo folder):  bash scripts/commit_version.sh "<commit message>" <tag> "<tag message>"
set -euo pipefail
cd "$(dirname "$0")/.."    # the repo folder
MSG="${1:?commit message}"; TAG="${2:?tag}"; TAGMSG="${3:?tag message}"
EXPECTED='^(\.dvc/config|\.dvcignore|\.dvc/\.gitignore|\.gitignore|cheese_dataset\.dvc|docker-shell\.sh)$'

git status --short
git reset -q
git add .
echo "--- staged:"; git diff --cached --stat --summary
if git diff --cached --summary | grep -q 'mode change'; then echo "STOP: a mode change is staged"; exit 1; fi
if git diff --cached --name-only | grep -Ev "$EXPECTED"; then echo "STOP: unexpected file staged (listed above)"; exit 1; fi
if git diff --cached | grep -Eiq 'PRIVATE KEY|private_key|"type": "service_account"|AIza[0-9A-Za-z_-]{20}|[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.(com|org|edu|net|io)'; then
  echo "STOP: key material or an email address in the staged changes"; exit 1; fi
echo "scan passed: no key material or email address in the staged changes"
git --no-pager diff --cached

git commit -q -m "$MSG"
git tag -a "$TAG" -m "$TAGMSG"
echo "--- commit:"; git --no-pager log -1 --format='%h %s%n  author: %an (email hidden)%n  committer: %cn%n  body lines: %b' | sed 's/body lines: $/body lines: none (no co-author line)/'
echo "--- tag:"; git --no-pager tag -n1 -l "$TAG"; git --no-pager show -s --format='  tagger/commit: %h' "$TAG^{commit}"
git status --short --branch
