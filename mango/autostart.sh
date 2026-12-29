#!/usr/bin/env bash
# Mango autostart: the same session programs as niri/scripts/start.sh,
# minus niri-float-sticky (Mango has toggleglobal for sticky windows).

systemctl --user start gnome-keyring-daemon.service &
disown

# quickshell: bar, quick settings and notifications (~/dotfiles/quickshell)
# killall mangobar swaync >/dev/null 2>&1
# mangobar & disown
# swaync & disown
qs kill >/dev/null 2>&1
qs -d >/dev/null 2>&1

killall wayscriber
wayscriber -d &
disown

"$(which start-swaybg.lua)"
