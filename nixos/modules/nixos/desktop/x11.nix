# X11 window managers: awesome, i3 and EXWM
{ pkgs, ... }:
{

  environment.systemPackages = with pkgs; [
    arandr
    xwallpaper
    flameshot
    xclip
    xcolor
    rofi
    kitty
  ];

  services.xserver = {
    enable = true;
    desktopManager.xterm.enable = false;

    windowManager = {
      awesome = {
        enable = true;
        luaModules = with pkgs.luaPackages; [
          luarocks
          luadbi-mysql
          awesome-wm-widgets
        ];
      };

      # i3 = {
      #   enable = true;
      #   extraPackages = with pkgs; [
      #     i3status
      #     dmenu
      #   ];
      # };

      # TODO: Fix Emacs Window Manager
      # exwm = {
      #   enable = true;
      #   loadScript = ''
      #     (require 'exwm)
      #     (exwm-enable)
      #   '';
      # };
    };
  };
}
