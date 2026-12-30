{
  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";

    home-manager = {
      url = "github:nix-community/home-manager";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    nix-flatpak.url = "github:gmodena/nix-flatpak/?ref=latest";
    wayscriber.url = "github:devmobasa/wayscriber";

    # no nixpkgs.follows, so the build matches the binary cache
    neovim-nightly-overlay.url = "github:nix-community/neovim-nightly-overlay";

    niri.url = "github:sodiboo/niri-flake";
    # no niri.inputs.nixpkgs.follows

    # no nixpkgs.follows here, so the kernel matches the binary cache
    nix-cachyos-kernel.url = "github:xddxdd/nix-cachyos-kernel/release";

    lanzaboote = {
      url = "github:nix-community/lanzaboote/v1.1.0";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    nixos-eac.url = "github:jaxxen-dev/nixos-eac";

    # Keyboard-driven GUI navigation (see modules/desktop/hints.nix)
    hints = {
      url = "github:AlfredoSequeida/hints/stable";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # Status bar for Mango (see modules/desktop/mango.nix)
    mangobar = {
      url = "github:mangowm/mangobar";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # AwesomeWM on Wayland (see modules/desktop/somewm.nix)
    somewm = {
      url = "github:trip-zip/somewm";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs =
    { nixpkgs, ... }@inputs:
    let
      user = "gustavo";

      mkHost =
        hostname:
        nixpkgs.lib.nixosSystem {
          specialArgs = { inherit inputs user hostname; };
          modules = [
            ./hosts/${hostname}
            ./modules
          ];
        };
    in
    {
      nixosConfigurations = {
        FrankenNix = mkHost "FrankenNix";
        Nitro = mkHost "Nitro";
      };
    };
}
