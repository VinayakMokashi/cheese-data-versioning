#!/usr/bin/env bash
# data-versioning README "Create an Updated Dataset Version: dataset_v21", the part run INSIDE the container:
# "Add the changed dataset to DVC" = `dvc add cheese_dataset` + `dvc push`.
# Added (read-only): the same remote guard as for the first version before `dvc push`, and `dvc diff dataset_v20`
# to show what changed since the first version. DVC_NO_ANALYTICS=1 as before (no file changes).
set -euo pipefail
cd "$(dirname "$0")/.."    # the repo folder
sh docker-shell.sh <<'EOF'
export DVC_NO_ANALYTICS=1
set -e
echo "--- pictures now in cheese_dataset (the mounted images/ folder): $(ls cheese_dataset | wc -l)"
echo "--- dvc status before adding:"; dvc status
echo "=== Add the changed dataset to DVC: dvc add cheese_dataset ==="
dvc add cheese_dataset
echo "--- cheese_dataset.dvc:"; cat cheese_dataset.dvc
echo "--- dvc diff dataset_v20 (what changed since the first version):"; dvc diff dataset_v20
if grep -q 'cheese-app-data-versioning' .dvc/config; then echo "STOP: the course's bucket is in .dvc/config"; exit 1; fi
grep -q 'url = gs://harvard-mlops-cheese-versioning/dvc_store' .dvc/config || { echo "STOP: my bucket is not the remote"; exit 1; }
echo "guard passed: the only remote is gs://harvard-mlops-cheese-versioning/dvc_store"
echo "=== Push the updated dataset to GCS: dvc push ==="
dvc push
echo "--- dvc status -c (local cache vs remote):"; dvc status -c
echo "--- git status inside the container:"; git status --short
exit
EOF
