#!/usr/bin/env bash
set -euo pipefail

# Idempotent: safe to run on create (postCreate) and every start (postStart).

# Install openssh-server only if sshd is missing.
if [ ! -x /usr/sbin/sshd ]; then
  sudo apt-get update -y
  sudo apt-get install -y openssh-server
fi

sudo mkdir -p /var/run/sshd
if [ -n "${SSH_PASSWORD:-}" ]; then
  echo "$(whoami):${SSH_PASSWORD}" | sudo chpasswd
fi
sudo sed -i 's/^#\?PasswordAuthentication.*/PasswordAuthentication yes/' /etc/ssh/sshd_config
sudo sed -i 's/^#\?PermitRootLogin.*/PermitRootLogin no/' /etc/ssh/sshd_config

# Start sshd only if it is not already running.
if pgrep -x sshd >/dev/null; then
  :
else
  sudo /usr/sbin/sshd -p 2222 || true
fi

# Install Tailscale only if it is missing.
if command -v tailscale >/dev/null 2>&1 && command -v tailscaled >/dev/null 2>&1; then
  :
else
  curl -fsSL https://tailscale.com/install.sh | sh
fi

if [ -n "${TS_AUTHKEY:-}" ]; then
  # Start tailscaled (detached, so it survives postCreate/postStart) only if not running.
  if pgrep -x tailscaled >/dev/null; then
    :
  else
    nohup sudo tailscaled --tun=userspace-networking --socks5-server=localhost:1055 > /tmp/tailscaled.log 2>&1 &
    sleep 3
  fi
  sudo tailscale up --authkey="${TS_AUTHKEY}" --hostname=antigem-host --ssh || true
  tailscale ip -4 || true
fi

echo "SSH ready on port 2222. Connect AntiGem to the Tailscale IP above."

# --- AntiGem bridge persistence (append to scripts/setup.sh) ---
# Idempotent: does nothing (and no network) when bridge + tmux already exist.
# Only runs the heavy install after a codespace rebuild/delete, when
# ~/.antigem/agy_ide_bridge is gone. agy itself is NOT installed here:
# AntiGem docs say to install agents from the app's Settings buttons,
# which also sign them in and set them up for the bridge.

if ! command -v tmux >/dev/null 2>&1; then
  sudo apt-get update && sudo apt-get install -y tmux git curl
fi

if [ ! -x "$HOME/.antigem/agy_ide_bridge" ]; then
  if ! command -v go >/dev/null 2>&1 && [ ! -x /usr/local/go/bin/go ]; then
    curl -fsSL https://go.dev/dl/go1.26.12.linux-amd64.tar.gz -o /tmp/go.tgz
    sudo tar -C /usr/local -xzf /tmp/go.tgz
  fi
  export PATH="/usr/local/go/bin:$PATH"
  rm -rf /tmp/antigem-src
  git clone --depth 1 https://github.com/antigem/antigem /tmp/antigem-src
  # Pin to the version the current bridge was built from (v2.0.9-standalone).
  # Update this when the AntiGem app updates, so bridge and app match.
  git -C /tmp/antigem-src fetch --depth 1 origin a2d1a86 || true
  git -C /tmp/antigem-src checkout a2d1a86 || true
  cp /tmp/antigem-src/version.json /tmp/antigem-src/agy_ide_bridge/pkg/buildinfo/version.json
  mkdir -p "$HOME/.antigem"
  (cd /tmp/antigem-src/agy_ide_bridge && CGO_ENABLED=0 go build -o "$HOME/.antigem/agy_ide_bridge" .)
  chmod +x "$HOME/.antigem/agy_ide_bridge"
fi
