# X11 window managers: awesome and EXWM
{
  pkgs,
  ...
}:
{

  environment.systemPackages = with pkgs; [
    arandr
    xwallpaper
    flameshot
    xclip
    xdotool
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
    };
  };
}
