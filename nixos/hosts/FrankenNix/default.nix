# Machine-specific settings for the "FrankenNix" host.
{ hostname, ... }:
{
  imports = [
    ./hardware-configuration.nix
    ./boot.nix
  ];

  networking.hostName = hostname;

  zramSwap.enable = true;

  # AMD GPU (Xorg and Wayland)
  services.xserver.videoDrivers = [
    "modesetting"
    "amdgpu"
    "vesa"
    "fbdev"
  ];

  # First NixOS version installed on this machine. Do NOT change it, see
  # https://nixos.org/manual/nixos/stable/options#opt-system.stateVersion
  system.stateVersion = "26.05";
}
