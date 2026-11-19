# corpus:article/architecture
{
  pkgs,
  inputs,
  ...
}: let
  niri = pkgs.niri-unstable.overrideAttrs (old: {
    patches = (old.patches or []) ++ [./niri/ipc-tile-pos.patch];
  });
  # give every column that is mostly on screen an equal share of the view
  even = pkgs.writeShellApplication {
    name = "niri-even";
    runtimeInputs = [niri pkgs.jq];
    text = ''
      ws=$(niri msg -j workspaces | jq '.[] | select(.is_focused) | .id')
      view=$(niri msg -j focused-output | jq '.logical.width')
      wins=$(niri msg -j windows | jq --argjson ws "$ws" \
        '[.[] | select(.workspace_id == $ws and (.is_floating | not))]')
      focus=$(jq '.[] | select(.is_focused) | .layout.pos_in_scrolling_layout[0]' <<<"$wins")
      if [[ -z $focus ]]; then
        exit 0
      fi
      mapfile -t cols < <(jq -r --argjson view "$view" '
        map(select(.layout.tile_pos_in_workspace_view != null) | {
          c: .layout.pos_in_scrolling_layout[0],
          x: .layout.tile_pos_in_workspace_view[0],
          w: .layout.tile_size[0]
        })
        | group_by(.c)
        | map({c: .[0].c, x: (map(.x) | min), w: (map(.w) | max)})
        | map(select(([.x + .w, $view] | min) - ([.x, 0] | max) > .w / 2))
        | .[].c' <<<"$wins")
      if ((''${#cols[@]} == 0)); then
        cols=("$focus")
      fi

      pct=$(jq -n "100 / ''${#cols[@]}")
      for c in "''${cols[@]}"; do
        niri msg action focus-column "$c"
        niri msg action set-column-width "$pct%"
      done

      # widths now sum to the view, so whichever edge niri aligns to, every
      # column ends up fully visible and centering snaps them flush
      niri msg action focus-column "''${cols[0]}"
      niri msg action center-visible-columns
      if [[ " ''${cols[*]} " == *" $focus "* ]]; then
        niri msg action focus-column "$focus"
      fi
    '';
  };
  vimAliases = binds: let
    inherit (pkgs.lib) any filterAttrs mapAttrs' nameValuePair splitString concatStringsSep;
    arrowMap = {
      Left = "H";
      Down = "J";
      Up = "K";
      Right = "L";
    };
    tokensOf = name: splitString "+" name;
    hasArrow = name: any (t: arrowMap ? ${t}) (tokensOf name);
    replaceArrow = name:
      concatStringsSep "+" (map (t: arrowMap.${t} or t) (tokensOf name));
    aliased =
      mapAttrs'
      (n: v: nameValuePair (replaceArrow n) v)
      (filterAttrs (n: _: hasArrow n) binds);
  in
    aliased // binds;
in {
  nixpkgs.overlays = [
    # nixpkgs removed the libdisplay-info_0_2 alias (2026-08-04) but niri-flake
    # still asserts on it; re-provide the real 0.2.0 until upstream catches up.
    (_: prev: {
      libdisplay-info_0_2 = prev.libdisplay-info.overrideAttrs (_: rec {
        version = "0.2.0";
        src = prev.fetchFromGitLab {
          domain = "gitlab.freedesktop.org";
          owner = "emersion";
          repo = "libdisplay-info";
          tag = version;
          hash = "sha256-6xmWBrPHghjok43eIDGeshpUEQTuwWLXNHg7CnBUt3Q=";
        };
      });
    })
    inputs.niri.overlays.niri
  ];
  environment.systemPackages = with pkgs; [
    xwayland-satellite-unstable
    playerctl
    libinput
    wl-clipboard-rs
    cliphist
    # names the focused workspace after what it is for, e.g. `niri-mark qualia`
    (writeShellApplication {
      name = "niri-mark";
      runtimeInputs = [ niri jq ];
      text = builtins.readFile ./niri-mark.sh;
    })
  ];

  voyager = {
    enable = true;
    layout = {
      hash_id = "dPW0En";
    };
  };

  programs.niri = {
    enable = true;
    package = niri;
  };

  # portals
  xdg.portal = {
    enable = true;
    xdgOpenUsePortal = true;
    wlr.enable = true;
    extraPortals = with pkgs; [
      xdg-desktop-portal-wlr
      xdg-desktop-portal-gnome
      xdg-desktop-portal-gtk
    ];
    config.niri = {
      default = pkgs.lib.mkForce ["gtk"];
      # screencast via gnome, which talks niri's native Mutter ScreenCast API.
      # the wlr backend hands out tiled+DCC amd dmabufs that discord's vulkan
      # importer reads once and never re-syncs, so shares froze on frame one.
      # gnome also exposes window sources; wlr only ever offered whole monitors.
      "org.freedesktop.impl.portal.ScreenCast" = "gnome";
      "org.freedesktop.impl.portal.Screenshot" = "wlr";
    };
  };

  hardware.graphics.enable = true;

  home-manager.users.ixxie = {
    config,
    lib,
    ...
  }: {
    imports = [
      inputs.niri.homeModules.config
    ];
    # niri wakes the monitors on its own at the next input
    services.swayidle = {
      enable = true;
      timeouts = [
        {
          timeout = 600;
          command = "${niri}/bin/niri msg action power-off-monitors";
        }
      ];
    };
    programs = {
      niri = {
        package = niri;
        settings = {
          spawn-at-startup = [
            {command = ["wl-paste" "--watch" "cliphist" "store"];}
            {command = ["wl-paste" "--type" "image" "--watch" "cliphist" "store"];}
          ];
          environment = {
            NIXOS_OZONE_WL = "1";
            QT_QPA_PLATFORM = "wayland";
          };
          xwayland-satellite = {
            enable = true;
            path = lib.getExe pkgs.xwayland-satellite-unstable;
          };
          outputs = {
            eDP-1 = {
              position = {
                x = 0;
                y = 0;
              };
            };
            DP-2 = {
              position = {
                x = 1440;
                y = 0;
              };
            };
          };
          input = {
            keyboard = {
              xkb = {
                layout = "us";
                variant = "altgr-intl";
                options = "compose:altgr";
              };
            };
            touchpad = {
              tap = true;
              natural-scroll = true;
            };
          };
          prefer-no-csd = true;
          layout = {
            gaps = 8;
            preset-column-widths = map (n: {proportion = n / 8.0;}) (lib.range 1 8);
            preset-window-heights = [
              {proportion = 1. / 3.;}
              {proportion = 1. / 2.;}
              {proportion = 2. / 3.;}
            ];
            focus-ring = {
              enable = true;
              active.gradient = {
                from = "#c5beba";
                to = "#bac1c5";
                angle = -45;
              };
              width = 1;
            };
            border.enable = false;
          };
          window-rules = [
            {
              matches = [{title = "filepicker";}];
              open-floating = true;
              open-focused = true;
              opacity = 1.0;
            }
            {
              matches = [];
              geometry-corner-radius = {
                bottom-left = 10.0;
                bottom-right = 10.0;
                top-left = 10.0;
                top-right = 10.0;
              };
              clip-to-geometry = true;
            }
          ];
          binds = with config.lib.niri.actions;
            vimAliases {
              # apps
              "Mod+Return".action.spawn = "ghostty";
              "Mod+Space".action.spawn = ["cyberdeck" "launcher"];
              # session
              "Mod+Alt+P".action.spawn = "shutdown now";
              "Mod+Alt+R".action.spawn = "shutdown -r now";
              "Mod+Alt+Q".action = quit;
              # workspaces
              "Mod+Tab".action = toggle-overview;
              "Mod+Shift+Up".action = move-workspace-up;
              "Mod+Shift+Down".action = move-workspace-down;
              "Mod+1".action.focus-workspace = 1;
              "Mod+2".action.focus-workspace = 2;
              "Mod+3".action.focus-workspace = 3;
              "Mod+4".action.focus-workspace = 4;
              "Mod+5".action.focus-workspace = 5;
              "Mod+6".action.focus-workspace = 6;
              "Mod+7".action.focus-workspace = 7;
              "Mod+8".action.focus-workspace = 8;
              "Mod+9".action.focus-workspace = 9;
              "Mod+Shift+1".action.move-column-to-workspace = 1;
              "Mod+Shift+2".action.move-column-to-workspace = 2;
              "Mod+Shift+3".action.move-column-to-workspace = 3;
              "Mod+Shift+4".action.move-column-to-workspace = 4;
              "Mod+Shift+5".action.move-column-to-workspace = 5;
              "Mod+Shift+6".action.move-column-to-workspace = 6;
              "Mod+Shift+7".action.move-column-to-workspace = 7;
              "Mod+Shift+8".action.move-column-to-workspace = 8;
              "Mod+Shift+9".action.move-column-to-workspace = 9;
              # sizing
              "Mod+F".action = maximize-column;
              "Mod+Shift+F".action = fullscreen-window;
              "Mod+BackSpace".action = close-window;
              "Mod+C".action = center-column;
              "Mod+P".action.spawn = lib.getExe even;
              "Mod+Shift+W".action = switch-preset-column-width;
              "Mod+Shift+H".action = switch-preset-window-height;
              "Mod+Ctrl+H".action = reset-window-height;
              "Mod+Minus".action.set-column-width = "-10%";
              "Mod+Equal".action.set-column-width = "+10%";
              "Mod+Shift+Minus".action.set-window-height = "-10%";
              "Mod+Shift+Equal".action.set-window-height = "+10%";
              # focus
              "Mod+Left".action = focus-column-left-or-last;
              "Mod+Right".action = focus-column-right-or-first;
              "Mod+Down".action = focus-window-or-workspace-down;
              "Mod+Up".action = focus-window-or-workspace-up;
              "Mod+Alt+Left".action = focus-monitor-left;
              "Mod+Alt+Down".action = focus-monitor-down;
              "Mod+Alt+Up".action = focus-monitor-up;
              "Mod+Alt+Right".action = focus-monitor-right;
              "Mod+WheelScrollUp".action = focus-column-left-or-last;
              "Mod+WheelScrollDown".action = focus-column-right-or-first;
              "Mod+Shift+WheelScrollUp".action = focus-window-or-workspace-up;
              "Mod+Shift+WheelScrollDown".action = focus-window-or-workspace-down;
              "Mod+U".action = focus-workspace-down;
              "Mod+I".action = focus-workspace-up;
              # move
              "Mod+Ctrl+Left".action = move-column-left;
              "Mod+Ctrl+Down".action = move-window-down-or-to-workspace-down;
              "Mod+Ctrl+Up".action = move-window-up-or-to-workspace-up;
              "Mod+Ctrl+Right".action = move-column-right;
              "Mod+Ctrl+Alt+Left".action = move-column-to-monitor-left;
              "Mod+Ctrl+Alt+Down".action = move-column-to-monitor-down;
              "Mod+Ctrl+Alt+Up".action = move-column-to-monitor-up;
              "Mod+Ctrl+Alt+Right".action = move-column-to-monitor-right;
              "Mod+Shift+U".action = move-column-to-workspace-down;
              "Mod+Shift+I".action = move-column-to-workspace-up;
              # float
              "Mod+V".action = toggle-window-floating;
              "Mod+Shift+V".action = switch-focus-between-floating-and-tiling;
              # tabs
              "Mod+T".action = toggle-column-tabbed-display;
              "Mod+BracketLeft".action = consume-or-expel-window-left;
              "Mod+BracketRight".action = consume-or-expel-window-right;
              "Mod+Comma".action = consume-window-into-column;
              "Mod+Period".action = expel-window-from-column;
              # screenshots (handled by cyberdeck screenshot module)
              "Mod+Print".action.spawn = ["cyberdeck" "screenshot" "snip"];
              # janeway overlay
              "Mod+K".action.spawn = ["jw" "toggle"];
              # fn
              "XF86AudioLowerVolume".action.spawn = ["cyberdeck" "audio" "down"];
              "XF86AudioRaiseVolume".action.spawn = ["cyberdeck" "audio" "up"];
              "XF86AudioMute".action.spawn = ["cyberdeck" "audio" "mute"];
              "XF86MonBrightnessDown".action.spawn = ["cyberdeck" "brightness" "down"];
              "XF86MonBrightnessUp".action.spawn = ["cyberdeck" "brightness" "up"];
              "XF86AudioPlay".action.spawn = ["cyberdeck" "media" "play"];
              "XF86AudioNext".action.spawn = ["cyberdeck" "media" "next"];
              "XF86AudioPrev".action.spawn = ["cyberdeck" "media" "prev"];
            };
          hotkey-overlay.skip-at-startup = true;
        };
      };
    };
  };
}
