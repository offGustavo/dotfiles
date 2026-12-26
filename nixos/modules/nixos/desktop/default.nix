{ pkgs, lib, ... }:
{
  imports = [
    ./gnome.nix
    ./niri.nix
    ./x11.nix
    ./hints.nix
  ];

  # Display manager / greeter
  services.displayManager.ly.enable = true;

  # GNOME and KDE both set an askPassword, pick one so they don't conflict
  # programs.ssh.askPassword = lib.mkForce "${pkgs.seahorse.out}/libexec/seahorse/ssh-askpass";

  # environment.systemPackages = with pkgs; [ ];

  # Other desktops that have been used on this machine:
  #
  # KDE Plasma
  # services.displayManager.sddm.enable = true;
  # services.displayManager.sddm.wayland.enable = true;
  # services.desktopManager.plasma6.enable = true;
  #
  # COSMIC
  # services.displayManager.cosmic-greeter.enable = true;
  # services.desktopManager.cosmic.enable = true;
  # services.system76-scheduler.enable = true;
}
