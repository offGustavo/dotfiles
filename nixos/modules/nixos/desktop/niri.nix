# Niri and the Wayland tools around it
{ pkgs, ... }:
{
  programs.niri.enable = true;

  programs.dux-shell = {
    enable = false;
    systemd.enable = false; # started from the niri config instead
  };

  security.polkit.enable = true;

  # Store application secrets in the GNOME Keyring
  services.gnome.gnome-keyring.enable = true;

  security.pam.services.swaylock = { };

  environment.systemPackages = with pkgs; [
    xwayland-satellite
    waybar
    quickshell
    fuzzel
    rofimoji
    wlr-which-key
    swaynotificationcenter
    libnotify
    swaybg
    wlsunset
    hyprlock
    hyprpicker
    wayscriber
    wtype
    wl-clipboard
    brightnessctl

    adw-bluetooth
    nmgui
    gsettings-desktop-schemas
    xdg-desktop-portal-gtk
  ];
}
