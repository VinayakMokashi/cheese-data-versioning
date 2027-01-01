#!/usr/bin/env bash
# data-versioning README "Create the first dataset version", the part run INSIDE the container:
# Initialize DVC, Add the GCS remote registry, Add the dataset to DVC, Push the dataset to GCS.
# The commands are piped into the container's shell (no terminal here); typed by hand they are the same.
# CHANGED vs the README:
#   - `dvc init` refuses because the course repo already ships a DVC setup (remote = the course's
#     gs://cheese-app-data-versioning/dvc_store), so `dvc init -f` starts DVC over; then the README's
#     `dvc remote add -d ...` works as written, with my bucket.
#   - A guard stops everything before `dvc push` unless .dvc/config names my bucket and not the course's.
#   - DVC_NO_ANALYTICS=1: DVC sends anonymous usage reports by default; off for this session (no file changes).
set -euo pipefail
cd "$(dirname "$0")/.."    # the repo folder
sh docker-shell.sh <<'EOF'
export DVC_NO_ANALYTICS=1
echo "=== Initialize DVC: dvc init (as in the README) ==="
dvc init || echo "(refused, as expected: the repo already has the course's DVC setup)"
set -e
echo "=== dvc init -f (start DVC over; drops the course's remote) ==="
dvc init -f
echo "=== Add the GCS remote registry ==="
dvc remote add -d cheese_dataset gs://harvard-mlops-cheese-versioning/dvc_store
cat .dvc/config
dvc remote list
if grep -q 'cheese-app-data-versioning' .dvc/config; then echo "STOP: the course's bucket is still in .dvc/config"; exit 1; fi
grep -q 'url = gs://harvard-mlops-cheese-versioning/dvc_store' .dvc/config || { echo "STOP: my bucket is not the remote"; exit 1; }
echo "guard passed: the only remote is gs://harvard-mlops-cheese-versioning/dvc_store"
echo "=== Add the dataset to DVC: dvc add cheese_dataset ==="
dvc add cheese_dataset
echo "--- cheese_dataset.dvc:"; cat cheese_dataset.dvc
echo "=== Push the dataset to GCS: dvc push ==="
dvc push
echo "--- dvc status -c (local cache vs remote):"; dvc status -c
echo "--- pictures still in cheese_dataset: $(ls cheese_dataset | wc -l)"
echo "--- git status inside the container:"; git status --short
exit
EOF
