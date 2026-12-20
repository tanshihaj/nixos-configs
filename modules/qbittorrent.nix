# qbittorrent server and web access to it
{ config, ... }:
{
  services.qbittorrent = {
    enable = true;
    user = "kamil";
    group = "users";
    serverConfig = {
      LegalNotice.Accepted = true;
      Preferences = {
        WebUI = {
          Address = "127.0.0.1";
          LocalHostAuth = false;
          ServerDomains = "qbittorrent.zaripov.vpn";
        };
      };
    };
  };

  # fixme: remove hardcodes
  services.nginx = {
    enable = true;
    recommendedProxySettings = true;

    defaultListen = [
      {
        addr = config.my.tailscaleAddr;
        port = 80;
        ssl = false;
      }
    ];
    virtualHosts."qbittorrent.zaripov.vpn" = {
      locations."/" = {
        proxyPass = "http://127.0.0.1:${toString config.services.qbittorrent.webuiPort}";
      };
    };
  };
}
