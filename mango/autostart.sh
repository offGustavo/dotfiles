#!/usr/bin/env bash
# Mango autostart: the same session programs as niri/scripts/start.sh,
# minus niri-float-sticky (Mango has toggleglobal for sticky windows).

systemctl --user start gnome-keyring-daemon.service &
disown

# mangobar (bar) + swaync (notifications), in place of quickshell
killall mangobar swaync >/dev/null 2>&1
mangobar & disown
swaync & disown

killall wayscriber
wayscriber -d &
disown

"$(which start-swaybg.lua)"
