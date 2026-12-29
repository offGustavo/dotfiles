# Mango: dwl-based Wayland compositor with tags and a scroller layout
# (https://github.com/DreamMaoMao/mangowc). Config: ~/dotfiles/mango
#
# The Wayland tools in niri.nix (waybar, fuzzel, swaybg, ...) are system-wide,
# so they are available in a Mango session too.
{ pkgs, inputs, ... }:
{
  # Installs mango, sets up the wlr/gtk portals and adds the session to SDDM
  programs.mango.enable = true;

  environment.systemPackages = with pkgs; [
    grim # screenshots (niri has them built in); slurp comes with the wlr portal
    slurp
    fuzzel
    quickshell # bar + notifications, config: ~/dotfiles/quickshell
    # inputs.mangobar.packages.${pkgs.stdenv.hostPlatform.system}.mangobar # bar, config: ~/dotfiles/mangobar
    # swaynotificationcenter # notifications (mangobar has none), config: ~/dotfiles/swaync
  ];
}
