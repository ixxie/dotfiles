# corpus:article/architecture
# corpus:guide/secrets
# corpus:decision/26-12-06-services-reach-a-command-through-yo-with
{config, lib, ...}: let
  cfg = config.yo.services;
  secrets = lib.unique (lib.concatMap lib.attrValues (lib.attrValues cfg));
in {
  options.yo.services = lib.mkOption {
    type = lib.types.attrsOf (lib.types.attrsOf lib.types.str);
    default = {};
    description = ''
      Per service, the environment variables `yo with <service> -- <cmd>`
      sets for that one command, each mapped to the sops secret it reads.
    '';
    example = {hetzner.HCLOUD_TOKEN = "hetzner-api-key";};
  };

  config = lib.mkIf (cfg != {}) {
    sops.secrets = lib.genAttrs secrets (_: {
      owner = "ixxie";
      mode = "0400";
    });

    # names and paths only, never a value: yo reads the files itself
    environment.etc."yo/services.json".text = builtins.toJSON (
      lib.mapAttrs (_: lib.mapAttrs (_: s: config.sops.secrets.${s}.path)) cfg
    );
  };
}
