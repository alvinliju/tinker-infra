{ config, pkgs, ... }:
{
  # KVM/QEMU hypervisor
  virtualisation.libvirtd = {
    enable = true;
    qemu = {
      ovmf.enable    = true;  # UEFI support
      runAsRoot      = false;
      swtpm.enable   = true;  # TPM support
    };
  };

  # VM IP plan
  # 192.168.122.1   = host / gateway
  # 192.168.122.10  = first member VM
  # 192.168.122.11  = second member VM
  # 192.168.122.x   = increment per new member

  environment.systemPackages = with pkgs; [
    qemu
    virtiofsd
    virt-install
    guestfs-tools   # inspect/modify VM images
  ];

  # storage dir for VM disks
  systemd.tmpfiles.rules = [
    "d /var/lib/vms 0750 root libvirtd -"
  ];
}
