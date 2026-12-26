# X11 window managers: awesome, i3 and EXWM
{
  config,
  pkgs,
  user,
  ...
}:
let
  # Doom Emacs from home/emacs.nix, so EXWM runs with the Doom config
  doomEmacs = config.home-manager.users.${user}.programs.doom-emacs.finalEmacsPackage;
  exwmStart = pkgs.writeText "exwm-start.el" ''
    (require 'exwm)
    (exwm-wm-mode 1)
  '';
in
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

      # i3 = {
      #   enable = true;
      #   extraPackages = with pkgs; [
      #     i3status
      #     dmenu
      #   ];
      # };

      # EXWM (not windowManager.exwm, which starts a plain Emacs without
      # Doom). -l runs after the init file, so Doom's config is loaded first.
      session = [
        {
          name = "exwm";
          start = ''
            ${doomEmacs}/bin/emacs -l ${exwmStart} &
            waitPID=$!
          '';
        }
      ];
    };
  };
}
