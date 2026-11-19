# corpus:article/architecture
{
  config,
  pkgs,
  inputs,
  ...
}: let
  # Linux Chromium keeps Vulkan and WebGPU off, so WebGPU pages report a
  # missing driver even though RADV is installed. The flags are added from an
  # outer wrapper: nixpkgs' own wrapper appends its Wayland --enable-features
  # after commandLineArgs, and Chromium honours only the last occurrence, so
  # WaylandWindowDecorations is restated here to survive.
  chromiumGpu = pkgs.symlinkJoin {
    name = "chromium-webgpu";
    paths = [pkgs.chromium];
    nativeBuildInputs = [pkgs.makeWrapper];
    postBuild = ''
      for bin in chromium chromium-browser; do
        rm $out/bin/$bin
        makeWrapper ${pkgs.chromium}/bin/$bin $out/bin/$bin \
          --add-flags "--enable-unsafe-webgpu" \
          --add-flags "--enable-features=Vulkan,VulkanFromANGLE,DefaultANGLEVulkan,WaylandWindowDecorations"
      done
    '';
  };
  niri = config.programs.niri.package;
  qualia = "3d9f90cf-9ad0-43ba-8ede-fbf6d522557a";
  # URLs that belong to work: Zen routes them to the Qualia space
  workUrls = {
    "GitLab" = "^https://([a-z0-9-]+\\.)?gitlab\\.(com|io)/";
    "Stripe dashboard" = "^https://dashboard\\.stripe\\.com/";
  };
  # Work routes naming private identifiers, kept out of the public repo: sops
  # renders them at activation, in the shape Zen's routing file stores
  secretRoutes = config.sops.templates."zen-work-routes.json".path;
in {
  environment.systemPackages = with pkgs; [
    firefox
    chromiumGpu
    tor-browser
  ];

  sops.secrets.infisical-work-org.owner = "ixxie";
  sops.templates."zen-work-routes.json" = {
    owner = "ixxie";
    content = builtins.toJSON [
      {
        id = "spaces/Qualia/Infisical org";
        reference = "^https://eu\\.infisical\\.com/organizations/${config.sops.placeholder.infisical-work-org}/";
        matchType = "regex";
        openIn = "{${qualia}}";
      }
    ];
  };

  home-manager.users.ixxie = { config, lib, ... }: let
    zen = config.programs.zen-browser;
    # the URL handler: routes links to the Zen window on the current workspace
    zenHere = pkgs.writeShellApplication {
      name = "zen-here";
      runtimeInputs = [ zen.finalPackage niri pkgs.jq ];
      text = builtins.readFile ./zen-here.sh;
    };
    # Upserts the secret routes into the profile's routing file, through the
    # zen module's own state writer so it shares its lock guard and backup
    mkStateUpdater = import "${inputs.zen-browser}/hm-module/lib/state-writer.nix" { inherit pkgs lib; };
    profileDir = "${zen.profilesPath}/${zen.profiles.default.path}";
    addSecretRoutes = mkStateUpdater {
      name = "zen-secret-routes";
      logPrefix = "zen-secret-routes";
      subject = "secret routes";
      skipSubject = "secret routes";
      stateFile = "${profileDir}/zen-space-routing.jsonlz4";
      lockFile = "${profileDir}/.parentlock";
      slurpfiles.secret = secretRoutes;
      jqFilterFile = pkgs.writeText "zen-secret-routes.jq" ''
        ($secret[0]) as $add
        | ($add | map(.id)) as $ids
        | (if type == "object" then . else {} end)
        | .routes = ([(.routes // [])[] | select(.id as $id | $ids | index($id) | not)] + $add)
      '';
    };
  in {
    imports = [
      inputs.zen-browser.homeModules.default
    ];
    home.packages = [ zenHere ];
    # runs after the module's own space routing (priority 30), which creates
    # the file and, without force, leaves undeclared routes like these alone
    programs.zen-browser.activationFragments.default = [
      {
        priority = 31;
        requiresLock = true;
        skipSubject = "secret routes";
        text = ''
          if ! ${addSecretRoutes}; then
            echo "zen-secret-routes: failed to add the secret work routes"
          fi
        '';
      }
    ];
    programs.zen-browser = {
      enable = true;
      policies.Preferences = {
        "widget.use-xdg-desktop-portal.file-picker" = {
          Value = 1;
          Status = "locked";
        };
      };
      # One profile, one browser process: spaces keep scopes apart, and a
      # space's container keeps its logins apart
      profiles.default = {
        id = 0;
        isDefault = true;
        path = "3z6zu2kv.Default Profile";
        # Spaces merge into what Zen already has, so undeclared ones stay
        spaces."Qualia" = {
          id = qualia;
          icon = "🦾";
          # Firefox's built-in Work container, left undeclared: declaring
          # containers hands containers.json to home-manager wholesale
          container = 2;
          # after General (1000), before cella (3000)
          position = 2000;
          theme = {
            type = "gradient";
            colors = [
              {
                red = 232;
                green = 143;
                blue = 125;
                algorithm = "floating";
                type = "explicit-lightness";
                lightness = 50;
              }
            ];
            opacity = 0.8;
          };
          routes = lib.mapAttrs (_: reference: {
            inherit reference;
            matchType = "regex";
          }) workUrls;
        };
      };
    };
  };
}
