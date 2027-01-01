#!/bin/bash

set -e

# CHANGED: Windows Git Bash: stop it rewriting /app, /secrets, /etc/gitconfig and /dev/fuse (no effect elsewhere)
export MSYS_NO_PATHCONV=1

export BASE_DIR=$(pwd)
export SECRETS_DIR=$(pwd)/../secrets/
export GCS_BUCKET_NAME="harvard-mlops-cheese-versioning"   # CHANGED: my own bucket (was cheese-app-data-versioning)
export GCP_PROJECT="harvard-mlops"                          # CHANGED: my own project (was ac215-project)
export GCP_ZONE="us-central1-a"
export GOOGLE_APPLICATION_CREDENTIALS="/secrets/data-service-account.json"


echo "Building image"
docker build -t data-version-cli -f Dockerfile .

echo "Running container"
# CHANGED: -ti only when there is a terminal; piped commands (no terminal) run with -i
if [ -t 0 ]; then TI="-ti"; else TI="-i"; fi
docker run --rm --name data-version-cli $TI \
--privileged \
--cap-add SYS_ADMIN \
--device /dev/fuse \
-v "$BASE_DIR":/app \
-v "$SECRETS_DIR":/secrets \
-v ~/.gitconfig:/etc/gitconfig \
-e GOOGLE_APPLICATION_CREDENTIALS=$GOOGLE_APPLICATION_CREDENTIALS \
-e GCP_PROJECT=$GCP_PROJECT \
-e GCP_ZONE=$GCP_ZONE \
-e GCS_BUCKET_NAME=$GCS_BUCKET_NAME data-version-cli