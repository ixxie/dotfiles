# corpus:article/architecture
{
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
in {
  environment.systemPackages = with pkgs; [
    firefox
    chromiumGpu
    tor-browser
  ];

  home-manager.users.ixxie = {
    imports = [
      inputs.zen-browser.homeModules.default
    ];
    programs.zen-browser = {
      enable = true;
      policies.Preferences = {
        "widget.use-xdg-desktop-portal.file-picker" = {
          Value = 1;
          Status = "locked";
        };
      };
    };
  };
}
