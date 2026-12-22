# Shared system modules. Host-specific settings live in ../../hosts/<host>.
{ inputs, ... }:
{
  imports = [
    inputs.lanzaboote.nixosModules.lanzaboote
    inputs.nixos-eac.nixosModules.default

    ./nix.nix
    ./locale.nix
    ./networking.nix
    ./hardware.nix
    ./audio.nix
    ./fonts.nix
    ./users.nix
    ./home-manager.nix
    ./desktop
    ./programs.nix
    ./flatpak.nix
    ./packages.nix
    ./editors.nix
    ./development.nix
    ./gaming.nix
    ./virtualisation.nix
  ];
}
