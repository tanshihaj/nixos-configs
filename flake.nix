{
  description = "My NixOS configs backup";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-26.11";
  };

  outputs =
    {
      self,
      nixpkgs,
      flake-utils,
      ...
    }:
    ({
      nixosModules = {
        base =
          {
            config,
            pkgs,
            lib,
            ...
          }:
          {
            imports = [
              ./modules/user-ssh.nix
              ./modules/secrets.nix
            ];

            options.my.tailscaleAddr = lib.mkOption {
              type = lib.types.nullOr lib.types.str;
              default = null;
            };

            config.environment.systemPackages = with pkgs; [
              # admin
              file
              htop
              iw
              lm_sensors
              lsof
              mtr
              ncdu
              nix-tree
              pciutils
              pstree
              tcpdump
              tio
              tmux
              usbutils
              vim
              wget

              # dev
              gcc
              gdb
              git
              lazygit
              gnumake
              nixfmt-rfc-style
              nodejs_24
              openssl
              patchelf
              python3
            ];

            config.nix = {
              settings = {
                trusted-substituters = [ "https://cache.nixos.org" ];
                trusted-users = [ config.users.users.kamil.name ];
                # require-sigs = false;
                experimental-features = [
                  "nix-command"
                  "flakes"
                ];
              };
              extraOptions = ''
                builders-use-substitutes = true
              '';
            };

            config.services.tailscale.enable = true;

            config.networking.domain = "zaripov.net";

            config.system.stateVersion = "25.05";
          };

        server =
          { config, pkgs, ... }:
          {
            imports = [
              ./modules/ejabberd
              ./modules/headscale
              ./modules/monitoring-server.nix
              ./modules/security-nginx-authelia.nix
            ];

            services.openssh.enable = true;

            my.tailscaleAddr = "100.64.0.6";

            systemd.network = {
              enable = true;
              networks.enp1s0 = {
                matchConfig.Name = "enp1s0";
                networkConfig.DHCP = "ipv4";
              };
            };

            networking = {
              hostName = "server";
              useDHCP = false;
              firewall = {
                enable = true;
                # todo: move to the nginx module
                interfaces.enp1s0.allowedTCPPorts = [
                  80
                  443
                ];
                interfaces.enp1s0.allowedUDPPorts = [
                  config.services.tailscale.port
                ];

                # todo: move to the nginx module
                interfaces.${config.services.tailscale.interfaceName}.allowedTCPPorts = [
                  80
                  443
                ];
              };
            };

            security = {
              acme = {
                acceptTerms = true;
                certs."zaripov.net" = {
                  email = "kamil@zaripov.net";
                  extraDomainNames = [
                    # FIXME: move to the ejabberd module
                    "upload.zaripov.net"
                    "conference.zaripov.net"
                    "pubsub.zaripov.net"
                  ];
                };
              };
            };

            services = {
              tailscale.useRoutingFeatures = "server";
            };

            # move to the nginx & ejabberd intersection
            users.groups.nginx.members = [ "ejabberd" ];
          };

        laptop =
          {
            config,
            pkgs,
            lib,
            ...
          }:
          {
            imports = [
              ./modules/piv-ssh-agent.nix
              ./modules/monitoring-client.nix
            ];
            environment.systemPackages = with pkgs; [
              # admin
              resources
              wireshark
              yubioath-flutter

              # dev
              cargo
              dfu-util
              kicad-small
              rust-analyzer
              rustc
              rustfmt
              tio
              vscodium
              zig
              zls
              vscode

              # misc
              chromium
              firefox
              telegram-desktop
              whatsapp-electron
              dino
              zoom-us
              mpv
              jellyfin-media-player
              stm32cubemx
              transmission_4-gtk

              # de
              gnomeExtensions.appindicator
              gnomeExtensions.dash-to-dock
            ];

            my.tailscaleAddr = "100.64.0.10";

            networking = {
              hostName = "laptop";
              # domain = "zaripov.net";
              networkmanager.enable = true;
              firewall.interfaces.${config.services.tailscale.interfaceName}.allowedTCPPorts = [
                9100 # node exporter
              ];
            };

            programs.dconf.profiles.user.databases = [
              {
                settings = {
                  "org/gnome/shell" = {
                    enabled-extensions = with pkgs; [
                      gnomeExtensions.appindicator.extensionUuid
                      gnomeExtensions.dash-to-dock.extensionUuid
                    ];
                  };
                  "org/gnome/shell/extensions/dash-to-dock" = {
                    dock-fixed = true;
                    dock-position = "LEFT";
                    extend-height = true;
                  };
                };
              }
            ];

            services = {
              tailscale.useRoutingFeatures = "client";

              pcscd.enable = true;

              fprintd.enable = true;
              displayManager.gdm.enable = true;
              desktopManager.gnome.enable = true;
            };
            virtualisation.docker.enable = true;
            programs.steam.enable = true;
            programs.sysdig.enable = true;

            # sorry RMS but I like to play GTA
            nixpkgs.config.allowUnfreePredicate =
              pkg:
              builtins.elem (lib.getName pkg) [
                "steam"
                "steam-unwrapped"
                "zoom"
                "stm32cubemx"
                "vscode"
              ];

            # nix.distributedBuilds = true;
            # nix.buildMachines = [
            #   {
            #     hostName = "server";
            #     sshUser = "kamil";
            #     sshKey = "/home/kamil/.ssh/id_ed25519";
            #     system = "aarch64-linux";
            #     maxJobs = 12;
            #     supportedFeatures = [
            #       "kvm"
            #       "benchmark"
            #       "big-parallel"
            #     ];
            #   }
            # ];

            # services.fprintd.enable = true;
            # security.pam.services.login.fprintAuth = true;
            # security.pam.services.sudo.fprintAuth = true;
            # security.pam.services.polkit-1.fprintAuth = true;
            # security.pam.services.sddm.fprintAuth = true;

            users.users.kamil = {
              extraGroups = [
                "docker"
              ];
            };
          };

        builder =
          { config, pkgs, ... }:
          {
            imports = [
              ./modules/qbittorrent.nix
              ./modules/monitoring-client.nix
              ./modules/opencode-server.nix
            ];
            services = {
              openssh.enable = true;
              logind.settings.Login = {
                HandleLidSwitch = "ignore";
                HandleLidSwitchExternalPower = "ignore";
                HandleLidSwitchDocked = "ignore";
              };
            };

            my.tailscaleAddr = "100.64.0.2";

            networking = {
              hostName = "builder";
              useDHCP = false;
              firewall = {
                enable = true;
                interfaces = {
                  wlp0s20f3.allowedUDPPorts = [
                    config.services.tailscale.port
                  ];
                };
              };
            };

            # mount and share storage
            fileSystems."/mnt/storage" = {
              device = "/dev/disk/by-partuuid/b35c235d-01";
              fsType = "ext4";
              options = [ "nofail" ];
            };
            services.nfs.server = {
              enable = true;
              exports = ''
                /mnt/storage 10.0.0.0/24(rw,sync,no_subtree_check)
              '';
            };
            networking.firewall.interfaces.wlp0s20f3.allowedTCPPorts = [ 2049 ];
          };

        platform-hetzner-ampere = import ./platforms/hetzner-ampere/default.nix;
        platform-thinkpad-x13-gen4 = import ./platforms/thinkpad-x13-gen4/default.nix;
        platform-framework-laptop-13-pro = import ./platforms/framework-laptop-13-pro.nix;
      };

      templates = {
        server = {
          path = ./templates/server;
        };
        laptop = {
          path = ./templates/laptop;
        };
      };
    })
    // (flake-utils.lib.eachDefaultSystem (
      system:
      let
        pkgs = import nixpkgs { inherit system; };
      in
      {
        formatter = pkgs.nixfmt-tree;
      }
    ));
}
