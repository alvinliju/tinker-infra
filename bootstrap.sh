#!/usr/bin/env bash
# ---------------------------------------------------------------
# ThinkerHub Bootstrap Script
# Run this ONCE on a fresh NixOS server to get everything going.
# After this runs, all changes go through git push.
#
# Usage:
#   chmod +x bootstrap.sh
#   ssh root@<your-server-ip> "bash -s" < bootstrap.sh
# ---------------------------------------------------------------

set -euo pipefail

REPO_URL="https://github.com/YOUR_ORG/tinker-infra" # UPDATE THIS
NIXOS_DIR="/etc/nixos"

echo "================================================"
echo "  ThinkerHub Bootstrap"
echo "================================================"

# sanity check
if [ "$EUID" -ne 0 ]; then
  echo "run as root"
  exit 1
fi

echo ""
echo "→ installing git..."
nix-env -iA nixos.git

echo ""
echo "→ backing up existing nixos config..."
if [ -d "$NIXOS_DIR" ]; then
  cp -r "$NIXOS_DIR" "/etc/nixos-backup-$(date +%Y%m%d%H%M%S)"
fi

echo ""
echo "→ cloning tinker-infra repo..."
rm -rf "$NIXOS_DIR"
git clone "$REPO_URL" "$NIXOS_DIR"

echo ""
echo "→ copying hardware-configuration.nix..."
# if you ran nixos-generate-config before, copy it in
if [ -f "/etc/nixos-backup-*/hardware-configuration.nix" ]; then
  cp /etc/nixos-backup-*/hardware-configuration.nix "$NIXOS_DIR/"
else
  nixos-generate-config --show-hardware-config > "$NIXOS_DIR/hardware-configuration.nix"
fi

echo ""
echo "→ creating VM storage directory..."
mkdir -p /var/lib/vms
chmod 750 /var/lib/vms

echo ""
echo "→ creating cloudflared credentials directory..."
mkdir -p /var/lib/cloudflared

echo ""
echo "================================================"
echo "  BEFORE RUNNING NIXOS-REBUILD:"
echo "================================================"
echo ""
echo "  1. Update your SSH pubkey in members/admin.nix"
echo "     Your key: $(cat ~/.ssh/id_ed25519.pub 2>/dev/null || echo 'no key found — generate one with ssh-keygen')"
echo ""
echo "  2. Update REPO_URL in modules/autodeploy.nix"
echo ""
echo "  3. Copy cloudflare tunnel credentials:"
echo "     scp ~/.cloudflared/<tunnel-id>.json root@server:/var/lib/cloudflared/tunnel-credentials.json"
echo ""
echo "  4. Update hardware-configuration.nix if the auto-generated one looks wrong"
echo ""
read -p "  Ready to deploy? (y/n) " -n 1 -r
echo ""

if [[ $REPLY =~ ^[Yy]$ ]]; then
  echo ""
  echo "→ running nixos-rebuild switch..."
  cd "$NIXOS_DIR"
  nixos-rebuild switch --flake .#thinkerhub
  echo ""
  echo "✓ Bootstrap complete!"
  echo ""
  echo "  Services starting up:"
  echo "  - headscale:   systemctl status headscale"
  echo "  - mattermost:  systemctl status mattermost"
  echo "  - gitea:       systemctl status gitea"
  echo "  - grafana:     systemctl status grafana"
  echo "  - autodeploy:  systemctl status autodeploy"
  echo ""
  echo "  Now set up cloudflare tunnel DNS:"
  echo "  CNAME *.thinkerhub.org → <your-tunnel-id>.cfargotunnel.com"
else
  echo ""
  echo "Bootstrap paused. When ready:"
  echo "  cd /etc/nixos && nixos-rebuild switch --flake .#thinkerhub"
fi
