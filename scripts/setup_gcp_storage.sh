#!/usr/bin/env bash
# data-versioning README "Step 2: Set Up GCP Storage and Credentials", done with gcloud instead of the web console.
# - ../secrets/ folder next to this repo: already there from the data-labeling tutorial.
# - Service account data-service-account + Storage Admin + JSON key: already made for data-labeling
#   (same name, same role, same file name), so it is checked and reused, not created again.
# - Bucket: your own harvard-mlops-cheese-versioning, NOT the README/repo's cheese-app-data-versioning.
# Nothing secret is printed: only the first 8 characters of the key ID.
set -euo pipefail
cd "$(dirname "$0")/.."    # the repo folder
ts() { date '+%F %T'; }
P=harvard-mlops
B=harvard-mlops-cheese-versioning
SA=data-service-account@$P.iam.gserviceaccount.com
KEY=../secrets/data-service-account.json

echo "[$(ts)] gcloud project: $(gcloud config get-value project 2>/dev/null)"

echo "[$(ts)] 1. secrets folder next to data-versioning"
ls -d ../secrets
test -f "$KEY" && echo "key file present: $KEY ($(wc -c < "$KEY") bytes)"

echo "[$(ts)] 2. service account and key (reused from data-labeling)"
gcloud iam service-accounts describe "$SA" --project "$P" --format='value(email,disabled)' | tr -d '\r' \
  | awk '{print "service account:", $1, "| disabled:", ($2==""?"False":$2)}'
FILE_KEY=$(python -c "import json,sys; print(json.load(open(sys.argv[1]))['private_key_id'][:8])" "$KEY" | tr -d '\r')
echo "key file's key ID starts with: $FILE_KEY"
echo "user-managed keys on the account (ID prefix, created, disabled):"
gcloud iam service-accounts keys list --iam-account "$SA" --project "$P" --managed-by=user \
  --format='value(name.basename(),validAfterTime,disabled)' | tr -d '\r' \
  | awk -v k="$FILE_KEY" '{m=(substr($1,1,8)==k)?"  <- matches the key file":""; print "  " substr($1,1,8) "...", $2, ($3==""?"False":$3) m}'
echo "project roles held by the account:"
gcloud projects get-iam-policy "$P" --flatten='bindings[].members' \
  --filter="bindings.members:serviceAccount:$SA" --format='value(bindings.role)' | tr -d '\r' | sed 's/^/  /'

echo "[$(ts)] 3. create bucket gs://$B (console defaults: multi-region US, Standard, uniform access, public access prevention)"
gcloud storage buckets create "gs://$B" --project "$P" --location=US --default-storage-class=STANDARD \
  --uniform-bucket-level-access --public-access-prevention

# The console's "Create folder" makes a zero-byte object named "<folder>/"; do the same through the JSON API.
# gcsfuse (Step 3) only sees a folder if such an object exists, which is why the README asks for them.
TOKEN=$(gcloud auth print-access-token)
for f in dvc_store images; do
  echo "[$(ts)] create folder $f/"
  curl -sS --fail -o /dev/null -X POST -H "Authorization: Bearer $TOKEN" -H "Content-Type: application/x-directory" \
    --data-binary "" "https://storage.googleapis.com/upload/storage/v1/b/$B/o?uploadType=media&name=$f%2F"
done
unset TOKEN

echo "[$(ts)] 4. verify"
gcloud storage buckets describe "gs://$B" --format='value(name,location,default_storage_class,uniform_bucket_level_access,public_access_prevention)'
gcloud storage ls -l "gs://$B/**" | tr -d '\r'
