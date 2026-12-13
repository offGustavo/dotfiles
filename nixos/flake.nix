{
  inputs = {
    # nixpkgs.url = "github:NixOS/nixpkgs/nixos-26.05"; # stable
    nixpkgs-unstable.url = "github:NixOS/nixpkgs/nixos-unstable";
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

    # home-manager = {
    #   url = "github:nix-community/home-manager/release-26.05";
    #   inputs.nixpkgs.follows = "nixpkgs";
    # };
  };

  outputs =
    {
      self,
      nixpkgs,
      nix-flatpak,
      # home-manager,
      ...
    }@inputs:
    let
      system = "x86_64-linux";
    in
    {
      nixosConfigurations.nixos = nixpkgs.lib.nixosSystem {
        inherit system;
        specialArgs = { inherit inputs; };
        modules = [
          nix-flatpak.nixosModules.nix-flatpak
          inputs.lanzaboote.nixosModules.lanzaboote
          inputs.nixos-eac.nixosModules.default
          ./configuration.nix
          ./boot.nix
          # home-manager.nixosModules.default
          # {
          #   home-manager = {
          #     useGlobalPkgs = true;
          #     useUserPackages = true;
          #     extraSpecialArgs = { inherit inputs; };
          #     users.gustavo = ./home.nix;
          #   };
          # }
        ];
      };
    };
}
