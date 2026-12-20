# user, ssh and sudo
{
  config,
  pkgs,
  lib,
  ...
}:
{
  assertions = [
    {
      assertion = with config.services; openssh.enable -> tailscale.enable;
      message = "config.services.openssh.enable requires tailscale";
    }
  ];

  users = {
    mutableUsers = lib.mkForce false;
    users.kamil = {
      isNormalUser = true;
      extraGroups = [ "wheel" ];
      hashedPasswordFile = config.my.secrets.files.user-kamil-passwd-hash.path;
      openssh.authorizedKeys.keys = [
        # Yubikey #34041826 PIV 9a (personal)
        "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIILwX0GTzl4v7unG4N+Zy0JcLUJiVmlA02CdadnN18xz Yubikey #34041826 PIV 9a (personal)"

        # Yubikey #17674952 PIV 9a (work)
        "ecdsa-sha2-nistp384 AAAAE2VjZHNhLXNoYTItbmlzdHAzODQAAAAIbmlzdHAzODQAAABhBCz8zM7NNS4K6Ny2wz/iRyagMD3fLNVV5fYVkhrNDgk6WV0zIqwapkjSyR3Im8/s93RZef7pqEwmqho2WekHdrjIzmCVl+NnUJ25yPuHb5V3vLiuPUdgVyEMiusZv+XlrQ== Yubikey #17674952 PIV 9a (work)"

        # phone
        "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAINrTaXf5AVooNl+oIi8Op9gQBeqQ6Z+5LvuzXv6TNsOk u0_a291@localhost"
      ];
    };
  };

  my.secrets.files.user-kamil-passwd-hash = { };

  security = {
    sudo.wheelNeedsPassword = lib.mkForce true;
    pam = {
      sshAgentAuth.enable = true;
      services.sudo.sshAgentAuth = true;
    };
  };

  services = {
    openssh = {
      enable = lib.mkDefault false;
      openFirewall = false;
      settings = {
        PermitRootLogin = "no";
        PasswordAuthentication = false;
        KbdInteractiveAuthentication = false;
        PubkeyAuthentication = true;
        AuthenticationMethods = "publickey";
        X11Forwarding = false;
        AllowUsers = [ config.users.users.kamil.name ];
      };
    };
  };

  networking.firewall.interfaces =
    lib.mkIf (with config.services; tailscale.enable && openssh.enable)
      {
        ${config.services.tailscale.interfaceName}.allowedTCPPorts = [ 22 ];
      };
}
