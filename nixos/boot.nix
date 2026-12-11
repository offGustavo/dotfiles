{
  pkgs,
  lib,
  inputs,
  ...
}:
let
  # Turn these on one at a time, rebuilding and rebooting in between.
  useCachyKernel = false; # stage 2
  useSecureBoot = false; # stage 3
  useEac = false; # stage 4 (needs useSecureBoot)
in
{
  # Stage 1: binary cache only
  nix.settings = {
    extra-substituters = [ "https://cache.lantian.pub/lantian" ];
    extra-trusted-public-keys = [ "lantian:WVGO7vsRMSEN+h7Lp7kv6SAmrkEXgUGbbXm7jMDjBuQ=" ];
  };

  boot.loader.efi.canTouchEfiVariables = true;

  # Stage 2: CachyOS kernel
  nixpkgs.overlays = lib.optionals useCachyKernel [
    inputs.nix-cachyos-kernel.overlays.pinned
  ];
  boot.kernelPackages = lib.mkIf useCachyKernel pkgs.cachyosKernels.linuxPackages-cachyos-latest;

  # Stage 3: Secure Boot
  boot.loader.systemd-boot.enable = lib.mkIf useSecureBoot (lib.mkForce false);
  boot.lanzaboote = lib.mkIf useSecureBoot {
    enable = true;
    pkiBundle = "/var/lib/sbctl";
    autoGenerateKeys.enable = useEac;
    autoEnrollKeys.enable = useEac;
    autoEnrollKeys.includeMicrosoftKeys = true;
  };

  # Stage 4: EAC
  eac = lib.mkIf useEac {
    enable = true;
    autoEnrollKeys.enable = true;
  };
}
