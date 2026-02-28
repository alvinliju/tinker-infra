# ---------------------------------------------------------------
# BASE VM CONFIG
# This is the NixOS configuration that runs INSIDE each member VM.
# Deploy it to a member VM with:
#   nixos-rebuild switch --flake .#member-vm \
#     --target-host root@192.168.122.10
# ---------------------------------------------------------------

{ config, pkgs, ... }:
{
  boot.loader.grub = {
    enable  = true;
    device  = "/dev/vda";
  };

  # tailscale client — member connects to headscale tailnet
  services.tailscale.enable = true;

  services.openssh = {
    enable = true;
    settings.PasswordAuthentication = false;
  };

  nix.settings.experimental-features = [ "nix-command" "flakes" ];

  environment.systemPackages = with pkgs; [
    git vim curl wget htop tmux
    python3 nodejs
  ];

  # prometheus node exporter — host can scrape metrics
  services.prometheus.exporters.node = {
    enable = true;
    port   = 9100;
  };

  networking.firewall = {
    enable = true;
    allowedTCPPorts = [ 22 9100 ];
  };

  system.stateVersion = "24.05";
}
