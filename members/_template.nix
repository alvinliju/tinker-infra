# ---------------------------------------------------------------
# MEMBER TEMPLATE
# To add a new member:
#   1. cp members/_template.nix members/<username>.nix
#   2. Replace all USERNAME placeholders
#   3. Set their SSH pubkey
#   4. Set VM_IP (increment from last member, start at 192.168.122.10)
#   5. Adjust vcpu/mem/disk to match what you want to give them
#   6. git add members/<username>.nix && git commit -m "add <username>"
#   7. git push — server rebuilds in 5 mins, VM is live
#
# To kick a member:
#   git rm members/<username>.nix && git push
# ---------------------------------------------------------------

{ config, pkgs, lib, ... }:

let
  username = "USERNAME";    # change this
  vmIp     = "192.168.122.10"; # change this (increment per member)
  vmMac    = "52:54:00:00:00:01"; # change last octet per member
  vcpus    = 2;
  memMb    = 2048;
  diskGb   = 20;
in
{
  # --- host user account (for SSH jump into their VM) ---
  users.users.${username} = {
    isNormalUser = true;
    description  = "ThinkerHub member";
    openssh.authorizedKeys.keys = [
      "ssh-ed25519 AAAA_REPLACE_WITH_MEMBER_PUBKEY ${username}@thinkerhub"
    ];
  };

  # --- VM definition ---
  systemd.services."vm-${username}" = {
    description = "VM for ${username}";
    wantedBy    = [ "multi-user.target" ];
    after       = [ "libvirtd.service" "network.target" ];
    requires    = [ "libvirtd.service" ];

    script = ''
      DISK="/var/lib/vms/${username}.qcow2"

      # create disk if it doesnt exist yet
      if [ ! -f "$DISK" ]; then
        echo "creating disk for ${username}..."
        ${pkgs.qemu}/bin/qemu-img create -f qcow2 "$DISK" ${toString diskGb}G
      fi

      # define VM in libvirt if not already defined
      if ! ${pkgs.libvirt}/bin/virsh dominfo ${username} &>/dev/null; then
        ${pkgs.libvirt}/bin/virsh define /dev/stdin <<EOF
<domain type='kvm'>
  <name>${username}</name>
  <memory unit='MiB'>${toString memMb}</memory>
  <vcpu>${toString vcpus}</vcpu>
  <os>
    <type arch='x86_64'>hvm</type>
    <boot dev='hd'/>
  </os>
  <features><acpi/><apic/></features>
  <cpu mode='host-passthrough'/>
  <devices>
    <disk type='file' device='disk'>
      <driver name='qemu' type='qcow2'/>
      <source file='$DISK'/>
      <target dev='vda' bus='virtio'/>
    </disk>
    <interface type='network'>
      <mac address='${vmMac}'/>
      <source network='default'/>
      <model type='virtio'/>
    </interface>
    <console type='pty'/>
    <channel type='unix'>
      <target type='virtio' name='org.qemu.guest_agent.0'/>
    </channel>
  </devices>
</domain>
EOF
      fi

      # start VM if not running
      if ! ${pkgs.libvirt}/bin/virsh domstate ${username} | grep -q running; then
        ${pkgs.libvirt}/bin/virsh start ${username}
      fi
    '';

    preStop = ''
      ${pkgs.libvirt}/bin/virsh shutdown ${username} || true
      sleep 10
    '';

    serviceConfig = {
      Type            = "oneshot";
      RemainAfterExit = true;
      User            = "root";
    };
  };

  # resource limits via cgroups — member cant hog the host
  systemd.slices."vm-${username}" = {
    sliceConfig = {
      CPUQuota             = "${toString (vcpus * 100)}%";
      MemoryMax            = "${toString memMb}M";
      MemoryHigh           = "${toString (memMb - 256)}M";
      IOReadBandwidthMax   = "/ 100M";
      IOWriteBandwidthMax  = "/ 100M";
    };
  };

  # SSH jump — member SSHes to host, auto forwarded to their VM
  # member runs: ssh USERNAME@thinkerhub.org
  # lands in their VM at ${vmIp}
  services.openssh.extraConfig = lib.mkAfter ''
    Match User ${username}
      ForceCommand ${pkgs.openssh}/bin/ssh \
        -o StrictHostKeyChecking=no \
        -o UserKnownHostsFile=/dev/null \
        -i /var/lib/vms/${username}-vm-key \
        ${username}@${vmIp}
  '';
}
