{ config, pkgs, ... }:
{
  networking = {
    hostName = "thinkerhub";

    firewall = {
      enable = true;
      # only 22, 80, 443 exposed to internet
      # everything else is via headscale tailnet
      allowedTCPPorts = [ 22 80 443 ];
      trustedInterfaces = [
        "tailscale0"
        "virbr0"       # libvirt VM bridge
      ];
      # NAT for VMs to reach internet
      extraCommands = ''
        iptables -A FORWARD -i virbr0 -o eth0 -j ACCEPT
        iptables -A FORWARD -i eth0 -o virbr0 -j ACCEPT
        iptables -t nat -A POSTROUTING -s 192.168.122.0/24 -j MASQUERADE
      '';
    };

    nat = {
      enable = true;
      externalInterface = "eth0"; # update if your NIC is different (ip a to check)
      internalInterfaces = [ "virbr0" ];
    };
  };

  # cloudflared tunnel — solves no static IP problem
  # thinkerhub.org routes to this machine regardless of IP
  services.cloudflared = {
    enable = true;
    tunnels = {
      thinkerhub = {
        # get this from: cloudflared tunnel create thinkerhub
        # then: scp ~/.cloudflared/<tunnel-id>.json root@server:/var/lib/cloudflared/
        credentialsFile = "/var/lib/cloudflared/tunnel-credentials.json";
        default = "http_status:404";
        ingress = {
          "hs.thinkerhub.org"      = "http://localhost:8080";
          "chat.thinkerhub.org"    = "http://localhost:8065";
          "git.thinkerhub.org"     = "http://localhost:3001";
          "metrics.thinkerhub.org" = "http://localhost:3000";
        };
      };
    };
  };

  # SSH — pubkey only, no passwords
  services.openssh = {
    enable = true;
    settings = {
      PasswordAuthentication = false;
      PermitRootLogin = "no";
      X11Forwarding = false;
    };
  };
}
