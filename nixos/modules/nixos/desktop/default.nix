{ pkgs, lib, ... }:
{
  imports = [
    ./niri.nix
    ./mango.nix
    ./x11.nix
    ./hints.nix
  ];

  # environment.systemPackages = with pkgs; [
  #   gnome-tweaks
  #   refine
  # ];


  # GNOME and KDE both set an askPassword, pick one so they don't conflict
  programs.ssh.askPassword = lib.mkForce "${pkgs.seahorse.out}/libexec/seahorse/ssh-askpass";

  # Display manager / greeter
  # services.displayManager.ly.enable = true;

  # services.displayManager.gdm.enable = true;
  # services.desktopManager.gnome.enable = true;

  # environment.systemPackages = with pkgs; [ ];

  # Other desktops that have been used on this machine:
  
  # KDE Plasma
  services.displayManager.sddm.enable = true;
  services.displayManager.sddm.wayland.enable = true;
  services.displayManager.defaultSession = lib.mkForce "plasma";
  services.desktopManager.plasma6.enable = true;


  # COSMIC
  # services.displayManager.cosmic-greeter.enable = true;
  # services.desktopManager.cosmic.enable = true;
  # services.system76-scheduler.enable = true;
}
