# Mango: dwl-based Wayland compositor with tags and a scroller layout
# (https://github.com/DreamMaoMao/mangowc). Config: ~/dotfiles/mango
#
# The Wayland tools in niri.nix (waybar, fuzzel, swaybg, ...) are system-wide,
# so they are available in a Mango session too.
{ pkgs, lib, inputs, ... }:
{
  # Installs mango, sets up the wlr/gtk portals and adds the session to SDDM
  programs.mango.enable = true;

  # Screen sharing/recording with a niri-like picker (monitors *and* windows).
  # Mango speaks ext-image-copy-capture + ext-foreign-toplevel-list, so the wlr
  # portal can capture single windows; it just needs a chooser that prints
  # "Monitor: <output>" or "Window: <toplevel id>". The portal runs as a systemd
  # user service with a bare PATH, hence writeShellApplication's runtimeInputs.
  xdg.portal.wlr.settings.screencast = {
    chooser_type = "simple";
    chooser_cmd = lib.getExe (
      pkgs.writeShellApplication {
        name = "mango-share-picker";
        runtimeInputs = with pkgs; [
          fuzzel
          jq
          lswt
          wlr-randr
        ];
        text = ''
          # Lines: "<label>\t<portal answer>"; fuzzel shows the label only
          entries=$(
            {
              wlr-randr --json | jq -r '.[] | select(.enabled) |
                "󰍹  Monitor  \(.name)  \(.make // "") \(.model // "")\tMonitor: \(.name)"'
              lswt -j | jq -r '.toplevels[] |
                "  \(."app-id" // "?")  —  \(.title // "")\tWindow: \(.identifier)"'
            }
          )
          [ -n "$entries" ] || exit 0

          idx=$(cut -f1 <<<"$entries" |
            fuzzel --dmenu --index --prompt "Share: " --width 70 \
              --no-exit-on-keyboard-focus-loss) || exit 0
          [ -n "$idx" ] && [ "$idx" -ge 0 ] || exit 0

          sed -n "$((idx + 1))p" <<<"$entries" | cut -f2
        '';
      }
    );
  };

  environment.systemPackages = with pkgs; [
    grim # screenshots (niri has them built in); slurp comes with the wlr portal
    slurp
    fuzzel
    quickshell # bar + notifications, config: ~/dotfiles/quickshell
    # inputs.mangobar.packages.${pkgs.stdenv.hostPlatform.system}.mangobar # bar, config: ~/dotfiles/mangobar
    # swaynotificationcenter # notifications (mangobar has none), config: ~/dotfiles/swaync
  ];
}
