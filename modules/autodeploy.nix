{ config, pkgs, ... }:
{
  # polls github every 5 mins
  # when new commit detected: git pull + nixos-rebuild switch
  # change REPO_URL below to your actual repo
  # after migrating to gitea: update REPO_URL to gitea URL

  systemd.services.autodeploy = {
    description = "autodeploy from git on new commits";
    startAt     = "*:0/5"; # every 5 minutes

    environment = {
      REPO_URL  = "https://github.com/YOUR_ORG/tinker-infra"; # UPDATE THIS
      NIX_PATH  = "";
      HOME      = "/root";
    };

    script = ''
      set -e
      NIXOS_DIR="/etc/nixos"

      # clone if first time
      if [ ! -d "$NIXOS_DIR/.git" ]; then
        ${pkgs.git}/bin/git clone $REPO_URL $NIXOS_DIR
      fi

      cd $NIXOS_DIR

      ${pkgs.git}/bin/git fetch origin main

      LOCAL=$(${pkgs.git}/bin/git rev-parse HEAD)
      REMOTE=$(${pkgs.git}/bin/git rev-parse origin/main)

      if [ "$LOCAL" != "$REMOTE" ]; then
        COMMIT=$(${pkgs.git}/bin/git log origin/main -1 --pretty='%s by %an')
        echo "$(date): deploying: $COMMIT"
        ${pkgs.git}/bin/git pull origin main
        /run/current-system/sw/bin/nixos-rebuild switch \
          --flake .#thinkerhub
        echo "$(date): deploy complete"
      else
        echo "$(date): up to date, nothing to deploy"
      fi
    '';

    serviceConfig = {
      Type           = "oneshot";
      User           = "root";
      StandardOutput = "journal";
      StandardError  = "journal";
    };
  };
}

# ---------------------------------------------------------------
# USEFUL COMMANDS
#
# watch deploy logs live:
#   journalctl -u autodeploy -f
#
# trigger deploy manually:
#   systemctl start autodeploy
#
# rollback last deploy:
#   nixos-rebuild switch --rollback
#
# list all generations:
#   nix-env --list-generations --profile /nix/var/nix/profiles/system
# ---------------------------------------------------------------
