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
