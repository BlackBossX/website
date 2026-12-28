#!/usr/bin/env bash
set -euo pipefail
: "${REVISION:?full commit SHA required}"
[[ "$REVISION" =~ ^[0-9a-f]{40}$ ]]
bash scripts/ci/install-scanner.sh trivy
trivy="$HOME/.local/bin/trivy"
# Fetch the advisory database now; scanner/download failures block the job.
"$trivy" image --download-db-only
for stage in deps builder; do
  docker build --target "$stage" -f apps/booking/Dockerfile -t "tcte-booking-$stage:$REVISION" .
  "$trivy" image --scanners vuln --severity HIGH,CRITICAL --exit-code 1 --format json --output "booking-$stage-trivy.json" "tcte-booking-$stage:$REVISION"
done
docker build --target build -f infra/docker/website/Dockerfile -t "tcte-website-build:$REVISION" .
"$trivy" image --scanners vuln --severity HIGH,CRITICAL --exit-code 1 --format json --output website-build-trivy.json "tcte-website-build:$REVISION"
docker build -f apps/booking/Dockerfile -t "tcte-booking:$REVISION" .
docker build -f infra/docker/website/Dockerfile -t "tcte-website:$REVISION" .
for image in "tcte-booking:$REVISION" "tcte-website:$REVISION"; do
  "$trivy" image --scanners vuln --severity HIGH,CRITICAL --exit-code 1 --format json --output "${image%%:*}-trivy.json" "$image"
done
export POSTGRES_USER=scan POSTGRES_PASSWORD=scan POSTGRES_DB=scan
# The database and gateway also ship; scan their exact pinned image references.
for service in postgres gateway; do
  image=$(docker compose -f docker-compose.production.yml config --no-env-resolution --format json | jq -r ".services.$service.image")
  "$trivy" image --scanners vuln --severity HIGH,CRITICAL --exit-code 1 --format json --output "$service-trivy.json" "$image"
done
