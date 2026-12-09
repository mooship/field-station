#!/bin/sh
# Run on the VM by a systemd timer (see README, Hosting): fast-forward to origin/main and
# recreate the container only when something changed.
set -eu
cd "$(dirname "$0")/.."
old=$(git rev-parse HEAD)
git pull --ff-only -q
if [ "$old" = "$(git rev-parse HEAD)" ]; then
  docker compose up -d --quiet-pull
else
  docker compose up -d --quiet-pull --force-recreate
fi
