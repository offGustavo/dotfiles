# SomeWM: AwesomeWM ported to Wayland, compatible with the Awesome Lua API
# (https://github.com/trip-zip/somewm). Config: ~/.config/somewm/rc.lua, falls
# back to /etc/xdg/somewm/rc.lua.
#
# The Wayland tools in niri.nix (waybar, fuzzel, swaybg, ...) are system-wide,
# so they are available in a SomeWM session too.
{
  pkgs,
  lib,
  inputs,
  ...
}:
let
  # somewm-csd.patch: a client.client_side_decorations property, and windows
  # get the decoration mode they ask for, so rc.lua puts titlebars only on
  # windows that do not draw their own
  somewm = inputs.somewm.packages.${pkgs.stdenv.hostPlatform.system}.somewm.overrideAttrs (old: {
    patches = (old.patches or [ ]) ++ [ ./somewm-csd.patch ];
  });
in
{
  environment.systemPackages = [ somewm ];

  # Adds somewm.desktop to the wayland-sessions the greeter lists
  services.displayManager.sessionPackages = [ somewm ];
  services.displayManager.defaultSession = "somewm";

  # somewm ships a .portal file for the wlr portal (screenshots, screencast);
  # mango.nix already turns the wlr portal on, but keep this module standalone
  xdg.portal = {
    enable = true;
    wlr.enable = true;
    extraPortals = [ pkgs.xdg-desktop-portal-gtk ];
    config.somewm.default = [
      "wlr"
      "gtk"
    ];
  };

  programs.xwayland.enable = true;
}
