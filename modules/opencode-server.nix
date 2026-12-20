{ config, lib, pkgs, ... }: {
  assertions = [
    {
      assertion = config.services.tailscale.enable;
      message = "opencode server requires tailscale";
    }
    {
      assertion = config.my.tailscaleAddr != null;
      message = "opencode server requires tailscale";
    }
  ];

  my.secrets.files.opencode-env = { };

  environment.systemPackages = [ pkgs.opencode ];
  systemd.services.opencode = {
    description = "OpenCode server";
    wantedBy = [ "multi-user.target" ];
    after = [ "network-online.target" ];
    wants = [ "network-online.target" ];
    path = with pkgs; [
      bash
      coreutils
      config.nix.package
    ];
    serviceConfig = {
      User = "kamil";
      WorkingDirectory = "/home/kamil";
      ExecStart = "${pkgs.opencode}/bin/opencode serve --hostname ${toString config.my.tailscaleAddr} --port 4096";
      EnvironmentFile = config.my.secrets.files.opencode-env.path;
      Restart = "on-failure";
      RestartSec = 5;
    };
  };

  networking.firewall.interfaces = lib.mkIf (with config.services; tailscale.enable) {
    ${config.services.tailscale.interfaceName}.allowedTCPPorts = [
      4096
    ];
  };
}
