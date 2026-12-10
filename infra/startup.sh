#!/bin/bash
# Runs as root on every boot (Terraform: metadata startup-script), so it must be idempotent.
# It builds the box from a fresh Debian 13: Docker, Tailscale, a clone of this repo and
# the systemd timer that deploys main. Joining the tailnet is the one manual step (README).
set -euo pipefail
export DEBIAN_FRONTEND=noninteractive

REPO=https://github.com/mooship/gatus.git
HOME_DIR=/opt/status # the name from before the rename to Okapi; moving it would mean re-cloning
CLONE=$HOME_DIR/gatus
NAME=$(curl -fsS -H 'Metadata-Flavor: Google' \
  http://metadata.google.internal/computeMetadata/v1/instance/attributes/tailscale-hostname)

install -d -m 0755 /etc/apt/keyrings

if ! command -v docker >/dev/null; then
  curl -fsSL https://download.docker.com/linux/debian/gpg -o /etc/apt/keyrings/docker.asc
  echo "deb [arch=$(dpkg --print-architecture) signed-by=/etc/apt/keyrings/docker.asc] https://download.docker.com/linux/debian $(. /etc/os-release && echo "$VERSION_CODENAME") stable" \
    >/etc/apt/sources.list.d/docker.list
  apt-get update -qq
  apt-get install -y -qq docker-ce docker-ce-cli containerd.io docker-compose-plugin git
fi
# 1 GB of RAM and no swap: a spike would make the OOM killer stop the monitor.
if [ ! -f /swapfile ]; then
  fallocate -l 1G /swapfile && chmod 600 /swapfile && mkswap -q /swapfile
fi
grep -q '^/swapfile' /etc/fstab || echo '/swapfile none swap sw 0 0' >>/etc/fstab
swapon -a

# Keep the container logs from filling the 30 GB disk.
if [ ! -f /etc/docker/daemon.json ]; then
  echo '{"log-driver":"json-file","log-opts":{"max-size":"10m","max-file":"3"}}' >/etc/docker/daemon.json
  systemctl restart docker
fi

if ! command -v tailscale >/dev/null; then
  . /etc/os-release
  curl -fsSL "https://pkgs.tailscale.com/stable/debian/$VERSION_CODENAME.noarmor.gpg" -o /usr/share/keyrings/tailscale-archive-keyring.gpg
  curl -fsSL "https://pkgs.tailscale.com/stable/debian/$VERSION_CODENAME.tailscale-keyring.list" -o /etc/apt/sources.list.d/tailscale.list
  apt-get update -qq
  apt-get install -y -qq tailscale
fi

id deploy >/dev/null 2>&1 || useradd --system --create-home --home-dir "$HOME_DIR" --shell /usr/sbin/nologin --groups docker deploy
[ -d "$CLONE/.git" ] || runuser -u deploy -- git clone -q "$REPO" "$CLONE"

# The deploy job runs `tailscale serve`, which a non-root user may do only as operator.
tailscale set --operator=deploy 2>/dev/null || true
if ! tailscale status >/dev/null 2>&1; then
  echo "Not on the tailnet yet: run 'sudo tailscale up --hostname=$NAME'." >&2
fi

# The units were called status-deploy before the rename; remove them so only one deployer runs.
if [ -f /etc/systemd/system/status-deploy.timer ]; then
  systemctl disable --now status-deploy.timer status-deploy.service 2>/dev/null || true
  rm -f /etc/systemd/system/status-deploy.timer /etc/systemd/system/status-deploy.service
fi

cat >/etc/systemd/system/okapi-deploy.service <<UNIT
[Service]
Type=oneshot
User=deploy
SupplementaryGroups=docker
ExecStart=$CLONE/scripts/deploy.sh
UNIT
cat >/etc/systemd/system/okapi-deploy.timer <<'UNIT'
[Timer]
OnBootSec=2min
OnUnitActiveSec=15min
[Install]
WantedBy=timers.target
UNIT
systemctl daemon-reload
systemctl enable --now okapi-deploy.timer
