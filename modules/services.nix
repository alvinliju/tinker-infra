{ config, pkgs, ... }:
{
  # ---------------------------------------------------------------
  # MATTERMOST — team chat
  # access: https://chat.thinkerhub.org
  # first run: go to URL and create admin account
  # ---------------------------------------------------------------
  services.mattermost = {
    enable        = true;
    siteUrl       = "https://chat.thinkerhub.org";
    listenAddress = "127.0.0.1:8065";
    extraConfig = {
      TeamSettings.SiteName              = "ThinkerHub";
      ServiceSettings.EnableIncomingWebhooks = true;
      # disable public signups — invite only
      TeamSettings.EnableOpenServer      = false;
    };
  };

  # ---------------------------------------------------------------
  # GITEA — self hosted git
  # access: https://git.thinkerhub.org
  # first run: go to URL and complete setup wizard
  # later: migrate this repo here and update autodeploy remote
  # ---------------------------------------------------------------
  services.gitea = {
    enable  = true;
    appName = "ThinkerHub Git";
    settings = {
      server = {
        DOMAIN   = "git.thinkerhub.org";
        ROOT_URL = "https://git.thinkerhub.org";
        HTTP_PORT = 3001;
        HTTP_ADDR = "127.0.0.1";
      };
      service = {
        DISABLE_REGISTRATION = true; # invite only
      };
      log.LEVEL = "Warn";
    };
  };
}
