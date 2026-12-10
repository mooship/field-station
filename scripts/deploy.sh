#!/bin/sh
# Run on the VM by a systemd timer (see README, Hosting): fast-forward to origin/main and
# recreate the container only when something changed.
set -eu
cd "$(dirname "$0")/.."
old=$(git rev-parse HEAD)
git pull --ff-only -q
# Gatus reads config/ once, so recreate it only when that or the compose file changed.
if [ "$old" != "$(git rev-parse HEAD)" ] && ! git diff --quiet "$old" HEAD -- config compose.yaml; then
  docker compose up -d --quiet-pull --force-recreate
else
  docker compose up -d --quiet-pull
fi
docker image prune -f >/dev/null
