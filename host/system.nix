# corpus:article/architecture
{
  pkgs,
  inputs,
  ...
}:
let
  label = builtins.getEnv "NIXOS_LABEL";
in
{
  imports = [ inputs.sops-nix.nixosModules.sops ];
  sops = {
    defaultSopsFile = ../secrets.yaml;
    age.keyFile = "/home/ixxie/.config/sops/age/keys.txt";
  };
  # host
  system.stateVersion = "24.05";
  system.nixos.label = if label != "" then label else "unlabeled";
  networking = {
    hostName = "contingent";
    networkmanager.enable = true;
    enableIPv6 = true;
  };
  security.sudo.wheelNeedsPassword = false;

  boot = {
    # Use latest kernel
    kernelPackages = pkgs.linuxPackages_latest;
    # Use the gummiboot efi boot loader.
    loader = {
      systemd-boot.enable = true;
      # The ESP is 512M and the disk has no free space to grow it into, so
      # cap the generations that keep a kernel + initrd there. At ~25M each,
      # 10 leaves the partition half empty; unbounded fills it in ~20.
      systemd-boot.configurationLimit = 10;
      efi.canTouchEfiVariables = true;
    };
    tmp.cleanOnBoot = true;
  };

  # `nix develop -c` execs into its command, so its TMPDIR is never removed;
  # agents running pytest+postgres this way leaked ~230G into /tmp
  systemd.tmpfiles.rules = [ "e /tmp/nix-shell.* - - - 3d" ];

  # driverless printing and scanning (IPP Everywhere / eSCL), over the
  # network via mDNS and over USB via ipp-usb
  services.printing.enable = true;
  services.avahi = {
    enable = true;
    nssmdns4 = true;
    openFirewall = true;
  };
  services.ipp-usb.enable = true;
  hardware.sane = {
    enable = true;
    extraBackends = [ pkgs.sane-airscan ];
  };

  # environment
  time.timeZone = "Europe/Helsinki";
  i18n.defaultLocale = "en_IE.UTF-8";

  # nix-ld for running unpatched binaries
  programs.nix-ld.enable = true;

  # enable swap file
  swapDevices = [
    {
      device = "/var/lib/swapfile";
      size = 64 * 1024;
    }
  ];

  # docker daemon
  virtualisation.docker.enable = true;
}
