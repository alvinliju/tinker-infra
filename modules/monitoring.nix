{ config, pkgs, ... }:
{
  # prometheus — scrapes metrics from host + VMs
  services.prometheus = {
    enable = true;
    port   = 9090;

    exporters.node = {
      enable         = true;
      port           = 9100;
      enabledCollectors = [
        "cpu" "diskstats" "filesystem"
        "loadavg" "meminfo" "netdev"
        "systemd" "time" "vmstat"
      ];
    };

    scrapeConfigs = [
      {
        job_name = "thinkerhub-host";
        static_configs = [{
          targets = [ "localhost:9100" ];
        }];
      }
      # add member VM exporters here as you create them
      # {
      #   job_name = "vm-ettan";
      #   static_configs = [{ targets = [ "192.168.122.10:9100" ]; }];
      # }
    ];
  };

  # grafana — dashboards
  # access: https://metrics.thinkerhub.org
  # default login: admin / admin (change on first login)
  services.grafana = {
    enable = true;
    settings = {
      server = {
        domain    = "metrics.thinkerhub.org";
        http_port = 3000;
        http_addr = "127.0.0.1";
      };
      security = {
        admin_user     = "admin";
        # change this after first login
        admin_password = "changeme";
      };
    };
  };
}
