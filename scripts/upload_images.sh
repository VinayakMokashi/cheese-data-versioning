#!/usr/bin/env bash
# data-versioning README: "upload some pictures in the images folder in your GCS Bucket" (Step 3, for the first
# dataset version) and "Upload more images to your bucket" (Step 4, for the second), done with gcloud instead of
# the web console. Pictures: the data-labeling tutorial's 21 cheese images (cheeses_unlabeled.zip,
# unzipped into ../dataset/ next to this repo), split 15 + 6.
#   bash scripts/upload_images.sh v20   # Image_1-10 (incl. Image_3.png) + Image_19-22  -> 15 pictures
#   bash scripts/upload_images.sh v21   # Image_23 + Image_49-53                        ->  6 pictures
set -euo pipefail
cd "$(dirname "$0")/../../dataset/cheeses_unlabeled"    # the unzipped images, next to the repo
ts() { date '+%F %T'; }
B=harvard-mlops-cheese-versioning
case "${1:-}" in
  v20) FILES=(Image_1.jpg Image_2.jpg Image_3.jpg Image_3.png Image_4.jpg Image_5.jpg Image_6.jpg Image_7.jpg
              Image_8.jpg Image_9.jpg Image_10.jpg Image_19.jpg Image_20.jpg Image_21.jpg Image_22.jpg) ;;
  v21) FILES=(Image_23.jpg Image_49.jpg Image_50.jpg Image_51.jpg Image_52.jpg Image_53.jpg) ;;
  *) echo "usage: $0 v20|v21" >&2; exit 2 ;;
esac
echo "[$(ts)] upload ${#FILES[@]} pictures for $1 to gs://$B/images/"
gcloud storage cp "${FILES[@]}" "gs://$B/images/"
echo "[$(ts)] pictures now in gs://$B/images/: $(gcloud storage ls "gs://$B/images/" | tr -d '\r' | grep -Eci '\.(jpg|png)$')"
gcloud storage ls -l "gs://$B/**" | tr -d '\r' | tail -1
