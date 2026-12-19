# AntiGem Host (GitHub Codespaces + Tailscale)

Free SSH host for the AntiGem app, no credit card.

## Setup
1. In repo Settings > Secrets and variables > Codespaces, add TS_AUTHKEY and SSH_PASSWORD.
2. Install Tailscale on the phone, same tailnet.
3. Open Codespaces from the Code button.
4. In AntiGem: host = Tailscale IP printed in terminal, port 2222, user vscode, password = SSH_PASSWORD.

Never commit keys or passwords to this public repo.
