#!/usr/bin/env bash
# data-versioning README Step 3 "Run docker-shell.sh": `cd data-versioning` then `sh docker-shell.sh`.
# No terminal here, so read-only checks are piped into the container's shell (docker-shell.sh uses -i then).
# Interactive use, as in the README:  cd data-versioning && sh docker-shell.sh
set -euo pipefail
cd "$(dirname "$0")/.."    # the repo folder
sh docker-shell.sh <<'EOF'
echo "=== checks inside the container ==="
echo "working folder: $(pwd)"
echo "--- mounts (gcsfuse on /mnt/gcs_data, bind mount on /app/cheese_dataset):"
mount | grep -E 'gcs_data|cheese_dataset'
echo "--- bucket folders seen through gcsfuse:"; ls /mnt/gcs_data
echo "--- pictures in /app/cheese_dataset: $(ls /app/cheese_dataset | wc -l)"
ls /app/cheese_dataset | sort -V | tr '\n' ' '; echo
echo "--- tools:"; dvc --version; git --version
echo "--- git identity from the mounted ~/.gitconfig (values not shown):"
for k in user.name user.email; do git config --get "$k" >/dev/null && echo "  $k: set" || echo "  $k: MISSING"; done
echo "--- repo as seen inside (.dvc/config names the DVC remote; the course repo ships the course's bucket there):"
cat .dvc/config
git status --short
echo "=== end of checks ==="
exit
EOF
