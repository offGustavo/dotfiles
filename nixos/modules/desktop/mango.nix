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
  #
  # The picker is the keyboard-only Quickshell dialog in
  # ~/dotfiles/quickshell/sharepicker (edits apply without a rebuild); a fuzzel
  # menu is the fallback if it is missing or crashes.
  xdg.portal.wlr.settings.screencast = {
    chooser_type = "simple";
    chooser_cmd = lib.getExe (
      pkgs.writeShellApplication {
        name = "mango-share-picker";
        runtimeInputs = with pkgs; [
          coreutils
          dconf
          fuzzel
          grim
          jq
          lswt
          quickshell
          wlr-randr
        ];
        text = ''
          tmp=$(mktemp -d)
          trap 'rm -rf "$tmp"' EXIT

          dark=false
          case "$(dconf read /org/gnome/desktop/interface/color-scheme 2>/dev/null)" in
            *prefer-dark*) dark=true ;;
          esac

          # Window thumbnails, in parallel, by ext-foreign-toplevel id (the
          # picker can't capture windows itself outside Hyprland)
          tl=$(lswt -j)
          mkdir "$tmp/thumbs"
          for id in $(jq -r '.toplevels[].identifier' <<<"$tl"); do
            timeout 2 grim -s 0.35 -t jpeg -q 80 -T "$id" "$tmp/thumbs/$id.jpg" 2>/dev/null &
          done
          wait

          jq -n --argjson dark "$dark" \
            --argjson outs "$(wlr-randr --json)" \
            --argjson tl "$tl" \
            --arg thumbs "$tmp/thumbs" '{
              dark: $dark,
              monitors: [$outs[] | select(.enabled) | {
                name,
                description: ([.make, .model] | map(select(. != null and . != "Unknown")) | join(" "))
              }],
              windows: [$tl.toplevels[] | {
                id: .identifier, appId: (."app-id" // ""), title: (.title // ""),
                thumb: "\($thumbs)/\(.identifier).jpg"
              }]
            }' >"$tmp/in.json"

          picker="$HOME/.config/quickshell/sharepicker"
          if [ -f "$picker/shell.qml" ]; then
            SHARE_PICKER_IN="$tmp/in.json" SHARE_PICKER_OUT="$tmp/out" \
              qs -p "$picker" >/dev/null 2>&1 || true
            # The picker always writes the file (empty = cancelled)
            if [ -f "$tmp/out" ]; then
              cat "$tmp/out"
              exit 0
            fi
          fi

          # Fallback: fuzzel. Lines: "<label>\t<portal answer>"
          entries=$(jq -r '
            (.monitors[] | "󰍹  Monitor  \(.name)  \(.description)\tMonitor: \(.name)"),
            (.windows[] | "  \(.appId)  —  \(.title)\tWindow: \(.id)")
          ' "$tmp/in.json")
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
