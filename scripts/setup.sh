#!/usr/bin/env bash
set -euo pipefail
sudo apt-get update -y
sudo apt-get install -y openssh-server
sudo mkdir -p /var/run/sshd
if [ -n "${SSH_PASSWORD:-}" ]; then
  echo "$(whoami):${SSH_PASSWORD}" | sudo chpasswd
fi
sudo sed -i 's/^#\?PasswordAuthentication.*/PasswordAuthentication yes/' /etc/ssh/sshd_config
sudo sed -i 's/^#\?PermitRootLogin.*/PermitRootLogin no/' /etc/ssh/sshd_config
sudo /usr/sbin/sshd -p 2222 || true
curl -fsSL https://tailscale.com/install.sh | sh
if [ -n "${TS_AUTHKEY:-}" ]; then
  sudo tailscaled --tun=userspace-networking --socks5-server=localhost:1055 &
  sleep 3
  sudo tailscale up --authkey="${TS_AUTHKEY}" --hostname=antigem-host --ssh || true
  tailscale ip -4 || true
fi
echo "SSH ready on port 2222. Connect AntiGem to the Tailscale IP above."
