{ config, pkgs, ... }:
{
  services.nginx = {
    enable = true;
    recommendedProxySettings = true;
    recommendedTlsSettings   = true;
    recommendedGzipSettings  = true;

    virtualHosts = {

      "hs.thinkerhub.org" = {
        forceSSL    = true;
        enableACME  = true;
        locations."/" = {
          proxyPass       = "http://127.0.0.1:8080";
          proxyWebsockets = true;
        };
      };

      "chat.thinkerhub.org" = {
        forceSSL    = true;
        enableACME  = true;
        locations."/" = {
          proxyPass       = "http://127.0.0.1:8065";
          proxyWebsockets = true;
        };
      };

      "git.thinkerhub.org" = {
        forceSSL   = true;
        enableACME = true;
        locations."/" = {
          proxyPass = "http://127.0.0.1:3001";
        };
      };

      "metrics.thinkerhub.org" = {
        forceSSL   = true;
        enableACME = true;
        locations."/" = {
          proxyPass = "http://127.0.0.1:3000";
        };
      };

    };
  };

  security.acme = {
    acceptTerms = true;
    defaults.email = "admin@thinkerhub.org";
  };
}
