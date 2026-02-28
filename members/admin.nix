{ config, pkgs, ... }:
{
  # ---------------------------------------------------------------
  # ADMIN USER
  # Update the SSH pubkey below with your actual key:
  #   cat ~/.ssh/id_ed25519.pub
  # ---------------------------------------------------------------
  users.users.admin = {
    isNormalUser = true;
    description  = "ThinkerHub Admin";
    extraGroups  = [ "wheel" "libvirtd" "kvm" ];
    openssh.authorizedKeys.keys = [
      "ssh-ed25519 AAAA_REPLACE_WITH_YOUR_PUBKEY admin@thinkerhub"
    ];
  };

  # passwordless sudo for admin (needed for autodeploy too)
  security.sudo.wheelNeedsPassword = false;
}
