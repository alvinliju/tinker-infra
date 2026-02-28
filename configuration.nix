{ config, pkgs, lib, ... }:

let
  # automatically import all member files from members/
  memberFiles = lib.filesystem.listFilesRecursive ./members;
  memberModules = map (f: import f) (
    lib.filter (f: lib.hasSuffix ".nix" (toString f)) memberFiles
  );
in
{
  imports = [
    ./modules/networking.nix
    ./modules/headscale.nix
    ./modules/nginx.nix
    ./modules/services.nix
    ./modules/virtualization.nix
    ./modules/autodeploy.nix
    ./modules/monitoring.nix
  ] ++ memberModules;

  boot.loader.systemd-boot.enable = true;
  boot.loader.efi.canTouchEfiVariables = true;

  nix = {
    settings = {
      experimental-features = [ "nix-command" "flakes" ];
      auto-optimise-store = true;
    };
    gc = {
      automatic = true;
      dates = "weekly";
      options = "--delete-older-than 30d";
    };
  };

  environment.systemPackages = with pkgs; [
    git vim curl wget htop tmux
    headscale
  ];

  time.timeZone = "Asia/Kolkata";

  system.stateVersion = "24.05";
}
