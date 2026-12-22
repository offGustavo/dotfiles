# Machine-specific settings for the "Nitro" host (example).
#
# To set up the real machine:
#   1. Install NixOS on it.
#   2. Copy its /etc/nixos/hardware-configuration.nix over the placeholder here.
#   3. Set system.stateVersion to the version you installed.
#   4. sudo nixos-rebuild switch --flake .#Nitro
{ hostname, ... }:
{
  imports = [
    ./hardware-configuration.nix
  ];

  networking.hostName = hostname;

  boot.loader.systemd-boot.enable = true;
  boot.loader.efi.canTouchEfiVariables = true;

  zramSwap.enable = true;

  # First NixOS version installed on this machine. Do NOT change it, see
  # https://nixos.org/manual/nixos/stable/options#opt-system.stateVersion
  system.stateVersion = "26.05";
}
