{ config, lib, ... }:
let
  cfg = config.my.secrets;
  secrets = lib.attrValues cfg.files;
in
{
  options.my.secrets = {
    dir = lib.mkOption {
      type = lib.types.str;
      default = "/var/lib/secrets";
    };
    files = lib.mkOption {
      default = { };
      type = lib.types.attrsOf (
        lib.types.submodule (
          { name, ... }: {
            options = {
              owner = lib.mkOption {
                type = lib.types.str;
                default = "root";
              };
              mode = lib.mkOption {
                type = lib.types.str;
                default = "0400";
              };
              path = lib.mkOption {
                type = lib.types.str;
                default = "${cfg.dir}/${name}";
              };
            };
          }
        )
      );
    };
  };

  config = {
    users.groups.secrets.members = lib.unique (lib.remove "root" (map (s: s.owner) secrets));

    systemd.tmpfiles.rules = [
      "d ${cfg.dir} 0750 root secrets -"
    ]
    ++ map (s: "z ${s.path} ${s.mode} ${s.owner} secrets -") secrets;

    system.preSwitchChecks.secrets = ''
      files=(${lib.escapeShellArgs (map (s: s.path) secrets)})
      ok=1
      for f in "''${files[@]}"; do
        [ -s "$f" ] || { echo "secret is missing or empty: $f" >&2; ok=0; }
      done
      [ "$ok" = 1 ]
    '';
  };
}
