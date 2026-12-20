{
  config,
  lib,
  pkgs,
  ...
}:
{
  assertions = [
    {
      assertion = with config.services; prometheus.exporters.node.enable -> tailscale.enable;
      message = "config.services.prometheus.exporters.node.enable requires tailscale";
    }
  ];

  services.prometheus.exporters.node = {
    enable = true;
    listenAddress = "0.0.0.0";
    port = 9100;
    enabledCollectors = [
      "systemd"
      "processes"
    ];
    extraFlags = [ "--web.disable-exporter-metrics" ];
  };
  networking.firewall.interfaces =
    lib.mkIf (with config.services; tailscale.enable && prometheus.exporters.node.enable)
      {
        ${config.services.tailscale.interfaceName}.allowedTCPPorts = [
          config.services.prometheus.exporters.node.port
        ];
      };
}
