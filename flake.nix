{
  description = "contingent - ixxie's Framework 13 Ryzen 7040 series";

  outputs =
    inputs@{ nixpkgs, ... }:
    let
      pkgs = nixpkgs.legacyPackages.x86_64-linux;
    in
    {
      nixosConfigurations.contingent = nixpkgs.lib.nixosSystem {
        specialArgs = { inherit inputs; };
        modules = [
          ./lib/secret.nix
          ./host
          ./home
        ];
      };

      formatter.x86_64-linux = pkgs.nixfmt;

      devShells.x86_64-linux.default = pkgs.mkShell {
        packages = [
          pkgs.bun
          pkgs.gh
          pkgs.nixd
          pkgs.nixfmt
        ];
      };
    };

  inputs = {
    base16 = {
      url = "github:SenchoPens/base16.nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    zapp = {
      url = "github:zsa/zapp";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    claude-code = {
      url = "github:sadjow/claude-code-nix";
      inputs.nixpkgs.follows = "nixpkgs";
      # only read on darwin
      inputs.nixpkgs-darwin.follows = "nixpkgs";
    };
    cyberdeck = {
      url = "git+file:///home/ixxie/projects/playground/cyberdeck";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    home-manager = {
      url = "github:nix-community/home-manager";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    janeway = {
      url = "git+file:///home/ixxie/projects/community/janeway";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    niri = {
      url = "github:sodiboo/niri-flake";
      inputs.nixpkgs.follows = "nixpkgs";
      # only builds niri-stable, which we don't use
      inputs.nixpkgs-stable.follows = "nixpkgs";
    };
    nixos-hardware = {
      url = "github:NixOS/nixos-hardware/master";
      # Module-only flake, so following costs nothing and drops a second,
      # stale nixpkgs from the lock. (Not so for flakes whose prebuilt
      # packages we want from a binary cache — see niri.)
      inputs.nixpkgs.follows = "nixpkgs";
    };
    nixpkgs.url = "github:nixos/nixpkgs/nixos-unstable";
    sops-nix = {
      url = "github:Mic92/sops-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    # vitro = {
    #   url = "path:/home/ixxie/repos/lab/vitro";
    #   inputs.nixpkgs.follows = "nixpkgs";
    # };
    zen-browser = {
      url = "github:0xc000022070/zen-browser-flake";
      # Its package is upstream's binary run through wrapFirefox, so following
      # costs no build; its home module borrows home-manager's firefox module.
      inputs.nixpkgs.follows = "nixpkgs";
      inputs.home-manager.follows = "home-manager";
    };
  };
}
