#!/usr/bin/env bash
set -euo pipefail
: "${REVISION:?full commit SHA required}"
[[ "$REVISION" =~ ^[0-9a-f]{40}$ ]]
bash scripts/ci/install-scanner.sh trivy
trivy="$HOME/.local/bin/trivy"
# Fetch the advisory database now; scanner/download failures block the job.
"$trivy" image --download-db-only
scan_status=0
scan_image() {
  local report=$1 image=$2
  # Collect every image's findings, while retaining a failing release result.
  if ! "$trivy" image --scanners vuln --severity HIGH,CRITICAL --exit-code 1 --format json --output "$report" "$image"; then
    scan_status=1
  fi
}
for stage in deps builder; do
  docker build --target "$stage" -f apps/booking/Dockerfile -t "tcte-booking-$stage:$REVISION" .
  scan_image "booking-$stage-trivy.json" "tcte-booking-$stage:$REVISION"
done
docker build --target build -f infra/docker/website/Dockerfile -t "tcte-website-build:$REVISION" .
scan_image website-build-trivy.json "tcte-website-build:$REVISION"
docker build -f apps/booking/Dockerfile -t "tcte-booking:$REVISION" .
docker build -f infra/docker/website/Dockerfile -t "tcte-website:$REVISION" .
for image in "tcte-booking:$REVISION" "tcte-website:$REVISION"; do
  scan_image "${image%%:*}-trivy.json" "$image"
done
# Image-reference inspection must never require a production env file.
export POSTGRES_USER=scan POSTGRES_PASSWORD=scan POSTGRES_DB=scan TCTE_ENV_FILE=/dev/null
# The database and gateway also ship; scan their exact pinned image references.
for service in postgres gateway; do
  image=$(docker compose -f docker-compose.production.yml config --no-env-resolution --format json | jq -r ".services.$service.image")
  scan_image "$service-trivy.json" "$image"
done

exit "$scan_status"
