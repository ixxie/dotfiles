# corpus:article/architecture
{pkgs, ...}:
with pkgs; {
  environment.systemPackages = [
    # krita  # broken: lager fails to find boost_system with Boost 1.89
    inkscape
  ];
  fonts.packages = with pkgs; [
    source-code-pro
    google-fonts
  ];
}
