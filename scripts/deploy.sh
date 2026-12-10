#!/bin/sh
# Run by the VM's systemd timer (README, Hosting): fast-forward to main, recreate on change.
set -eu
cd "$(dirname "$0")/.."
old=$(git rev-parse HEAD)
git pull --ff-only -q
# Gatus reads config/ once, so recreate only when config or compose changed.
if [ "$old" != "$(git rev-parse HEAD)" ] && ! git diff --quiet "$old" HEAD -- config compose.yaml; then
  docker compose up -d --quiet-pull --force-recreate
else
  docker compose up -d --quiet-pull
fi
docker image prune -f >/dev/null
