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
    kitty
    st
    dmenu
  ];

  services.xserver = {
    enable = true;
    desktopManager.xterm.enable = false;

    windowManager = {
      dwm = {
        enable = true;
        # Use Super (Mod4) instead of Alt (Mod1) as the modifier key
        package = pkgs.dwm.overrideAttrs (old: {
          postPatch = (old.postPatch or "") + ''
            substituteInPlace config.def.h \
              --replace-fail "#define MODKEY Mod1Mask" "#define MODKEY Mod4Mask"
          '';
        });
        # Status bar: show date and time (dwm displays the root window name)
        extraSessionCommands = ''
          while true; do
            ${pkgs.xsetroot}/bin/xsetroot -name "$(${pkgs.coreutils}/bin/date '+%a %d %b %Y  %H:%M')"
            ${pkgs.coreutils}/bin/sleep 30
          done &
        '';
      };
      oxwm.enable = true;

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
