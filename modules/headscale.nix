{ config, pkgs, ... }:
{
  services.headscale = {
    enable = true;
    port = 8080;

    settings = {
      server_url = "https://hs.thinkerhub.org";
      listen_addr = "127.0.0.1:8080";
      metrics_listen_addr = "127.0.0.1:9091";

      # IP range assigned to members on the tailnet
      ip_prefixes = [ "100.64.0.0/10" ];

      dns = {
        magic_dns   = true;
        base_domain = "thinkerhub.org";
        nameservers.global = [ "1.1.1.1" "8.8.8.8" ];
      };

      noise.private_key_path = "/var/lib/headscale/noise_private.key";

      database = {
        type = "sqlite3";
        sqlite.path = "/var/lib/headscale/db.sqlite";
      };

      log.level = "info";

      # how long before nodes need to re-auth
      ephemeral_node_inactivity_timeout = "30m";
    };
  };

  # headscale CLI available everywhere
  environment.systemPackages = [ pkgs.headscale ];
}

# ---------------------------------------------------------------
# ADMIN CHEATSHEET
#
# create user (one per member):
#   headscale users create ettan
#
# generate auth key for member to join:
#   headscale preauthkeys create --user ettan --reusable --expiration 24h
#
# list all nodes on the tailnet:
#   headscale nodes list
#
# kick a member (remove their node):
#   headscale nodes delete --identifier <id>
#
# remove user entirely:
#   headscale users delete ettan
#
# member runs this on their machine to join:
#   tailscale up --login-server https://hs.thinkerhub.org --authkey <key>
# ---------------------------------------------------------------
