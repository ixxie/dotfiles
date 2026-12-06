# corpus:article/architecture
{pkgs, ...}: {
  # Hetzner Cloud, its token reaching one command at a time:
  # `yo with hetzner -- hcloud server list`. The token can delete the
  # servers and the Storage Box with every backup, so no shell holds it.
  yo.services.hetzner.HCLOUD_TOKEN = "hetzner-api-key";

  home-manager.users.ixxie.home.packages = with pkgs; [
    hcloud
    nixos-anywhere
  ];
}
