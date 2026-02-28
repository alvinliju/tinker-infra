# tinker-infra

Self-hosted cloud infrastructure for [thinkerhub.org](https://thinkerhub.org).  
Every change is a git commit. No manual state. No snowflakes.

```
git push → server rebuilds → done
```

---

## Architecture

```
internet
   ↓
cloudflare (thinkerhub.org DNS)
   ↓
cloudflare tunnel  ← solves no static IP
   ↓
NixOS host
   ├── headscale        (your own tailnet at hs.thinkerhub.org)
   ├── nginx            (reverse proxy, SSL via ACME)
   ├── mattermost       (chat.thinkerhub.org)
   ├── gitea            (git.thinkerhub.org)
   ├── grafana          (metrics.thinkerhub.org)
   └── libvirt/KVM
       ├── member-1 VM  (ssh member@thinkerhub.org)
       ├── member-2 VM
       └── ...
```

---

## Prerequisites

- Fresh NixOS install on your server  
- A Cloudflare account with `thinkerhub.org` added  
- `cloudflared` installed on your local machine  
- Your SSH keypair (`~/.ssh/id_ed25519`)

---

## Bootstrap (one time only)

### 1. Add your SSH key

Edit `members/admin.nix` and replace the pubkey placeholder:

```bash
cat ~/.ssh/id_ed25519.pub
# paste output into members/admin.nix
```

### 2. Set up Cloudflare Tunnel

On your local machine:

```bash
brew install cloudflared          # or apt install cloudflared

cloudflared tunnel login
cloudflared tunnel create thinkerhub

# copy credentials to server
scp ~/.cloudflared/<tunnel-id>.json \
  root@<server-ip>:/var/lib/cloudflared/tunnel-credentials.json
```

In Cloudflare DNS dashboard, add CNAMEs:

```
hs.thinkerhub.org       CNAME  <tunnel-id>.cfargotunnel.com
chat.thinkerhub.org     CNAME  <tunnel-id>.cfargotunnel.com
git.thinkerhub.org      CNAME  <tunnel-id>.cfargotunnel.com
metrics.thinkerhub.org  CNAME  <tunnel-id>.cfargotunnel.com
```

### 3. Update repo URL

Edit `modules/autodeploy.nix` and set `REPO_URL` to your actual GitHub repo.

### 4. Run bootstrap

```bash
# push your changes first
git add . && git commit -m "initial config" && git push

# then on the server (one time only)
ssh root@<server-ip>
git clone https://github.com/YOUR_ORG/tinker-infra /etc/nixos
cd /etc/nixos
nixos-rebuild switch --flake .#thinkerhub
```

Done. From now on everything is `git push`.

---

## Daily Workflows

### Add a member

```bash
cp members/_template.nix members/ettan.nix
vim members/ettan.nix
# fill in: username, vmIp, vmMac, pubkey, resources

git add members/ettan.nix
git commit -m "add member: ettan"
git push
# VM is live within 5 minutes
```

### Kick a member

```bash
git rm members/ettan.nix
git commit -m "remove member: ettan"
git push
# user and VM gone on next rebuild
```

### Change member resources

```bash
vim members/ettan.nix   # edit vcpus / memMb / diskGb
git commit -am "bump ettan to 4 vcpu"
git push
```

### Add a new service

```bash
vim modules/services.nix  # add your service
git commit -am "add <service>"
git push
```

---

## Headscale (your tailnet)

```bash
# ssh into host first
ssh admin@<server-ip>

# create a user for a member
headscale users create ettan

# generate auth key (send this to member)
headscale preauthkeys create --user ettan --reusable --expiration 24h

# list all nodes
headscale nodes list

# remove a node
headscale nodes delete --identifier <id>
```

Member joins the tailnet with:

```bash
tailscale up --login-server https://hs.thinkerhub.org --authkey <key>
```

After that they can SSH directly into their VM:

```bash
ssh ettan@thinkerhub.org   # jumps to their VM automatically
```

---

## Monitoring

```bash
# watch deploy logs
journalctl -u autodeploy -f

# trigger deploy manually
systemctl start autodeploy

# rollback last deploy
nixos-rebuild switch --rollback

# check all services
systemctl status mattermost gitea headscale grafana cloudflared

# list running VMs
virsh list --all
```

Grafana dashboard at `https://metrics.thinkerhub.org`  
Default login: `admin / changeme` (change on first login)

---

## Repo Structure

```
tinker-infra/
├── flake.nix                  # entrypoint, pinned deps
├── flake.lock                 # locked dep versions
├── configuration.nix          # imports all modules + members
├── hardware-configuration.nix # auto-generated from server hardware
├── bootstrap.sh               # one-time server setup script
├── modules/
│   ├── networking.nix         # firewall, cloudflared, SSH
│   ├── headscale.nix          # self-hosted tailscale control server
│   ├── nginx.nix              # reverse proxy + SSL
│   ├── services.nix           # mattermost, gitea
│   ├── virtualization.nix     # KVM/QEMU/libvirt
│   ├── autodeploy.nix         # git poll + nixos-rebuild
│   └── monitoring.nix         # prometheus + grafana
├── members/
│   ├── _template.nix          # copy this for each new member
│   └── admin.nix              # admin user
└── vms/
    └── base-vm.nix            # base NixOS config for member VMs
```

---

## Phase Roadmap

```
phase 1 (now)   base NixOS + autodeploy + SSH working
phase 2         cloudflare tunnel → domains live
phase 3         headscale → members on tailnet
phase 4         first member VM spinning up
phase 5         mattermost + gitea live
phase 6         migrate this repo to gitea, cut github
phase 7         webhook replaces 5-min polling
phase 8         monitoring dashboards per VM
```

---

## Troubleshooting

**Deploy not running:**
```bash
systemctl status autodeploy
journalctl -u autodeploy -f
```

**Service not starting:**
```bash
systemctl status <service>
journalctl -u <service> -n 50
```

**VM not starting:**
```bash
virsh list --all
virsh start <username>
virsh console <username>
```

**Rollback a bad push:**
```bash
nixos-rebuild switch --rollback
# or pick a specific generation
nix-env --list-generations --profile /nix/var/nix/profiles/system
nixos-rebuild switch --profile /nix/var/nix/profiles/system-<N>-link
```
