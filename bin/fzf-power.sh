#!/usr/bin/env bash
#
# Power menu with fzf

# Open in a floating terminal when started outside one (keybind, bar click)
[[ -t 0 && -t 1 ]] || exec fzf-menu --run "$0" "$@"

log_out() {
  case "${XDG_CURRENT_DESKTOP,,}" in
  *niri*) niri msg action quit --skip-confirmation ;;
  *hyprland*) hyprctl dispatch exit ;;
  *i3*) i3-msg exit ;;
  *awesome*) echo 'awesome.quit()' | awesome-client ;;
  *) loginctl terminate-session "${XDG_SESSION_ID:-self}" ;;
  esac
}

CHOICE=$(printf '%s\n' Poweroff Reboot Suspend "Log out" "Power Profile" |
  fzf --no-preview --prompt "Power Management: ")

case "$CHOICE" in
"Poweroff") systemctl poweroff ;;
"Reboot") systemctl reboot ;;
"Suspend") systemctl suspend ;;
"Log out") log_out ;;
"Power Profile")
  CHOICE2=$(printf '%s\n' "Power Saver" Balanced Performance |
    fzf --no-preview --prompt "Power Profile ($(powerprofilesctl get)): ")
  case "$CHOICE2" in
  "Power Saver") powerprofilesctl set power-saver ;;
  "Balanced") powerprofilesctl set balanced ;;
  "Performance") powerprofilesctl set performance ;;
  esac
  ;;
esac
