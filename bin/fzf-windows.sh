#!/usr/bin/env bash
#
# Window switcher with fzf (niri and i3)

# Open in a floating terminal when started outside one (keybind, bar click)
[[ -t 0 && -t 1 ]] || exec fzf-menu --run "$0" "$@"

# Each lister prints "<id>\t<app> <title>", skipping the fzf-menu window itself
if [[ -n "$NIRI_SOCKET" ]]; then
  windows=$(niri msg -j windows | jq -r '
    sort_by(-(.focus_timestamp.secs // 0), -(.focus_timestamp.nanos // 0))[]
    | select(.app_id != "fzf-menu")
    | "\(.id)\t[\(.workspace_id // "-")] \(.app_id // "?")  \(.title // "")"')
  focus() { niri msg action focus-window --id "$1"; }
elif [[ -n "$I3SOCK" ]] || pgrep -x i3 >/dev/null; then
  windows=$(i3-msg -t get_tree | jq -r '
    .. | objects | select(.window != null and .type == "con")
    | select(.window_properties.class != "fzf-menu")
    | "\(.id)\t\(.window_properties.class // "?")  \(.name // "")"')
  focus() { i3-msg "[con_id=$1] focus" >/dev/null; }
else
  echo "fzf-windows: unsupported window manager" >&2
  exit 1
fi

[[ -n "$windows" ]] || exit 0

selected=$(fzf --no-preview -d $'\t' --with-nth 2 --prompt "Focus window: " <<<"$windows") || exit 0
focus "${selected%%$'\t'*}"
