#!/usr/bin/env bash
# Move the focused window like awesome's group.move:
# inside a column (tabbed group) move it up/down; at the edge
# expel it out of the column, or consume it into the next one.
#
# usage: move-window.sh down|up

dir="${1:-down}"

read -r ws col row < <(niri msg -j focused-window |
	jq -r '[.workspace_id, (.layout.pos_in_scrolling_layout // [0,0] | .[])] | @tsv')

# Floating or no window: plain move
if [ -z "$col" ] || [ "$col" = 0 ]; then
	niri msg action "move-window-$dir"
	exit
fi

count=$(niri msg -j windows |
	jq --argjson ws "$ws" --argjson col "$col" \
		'[.[] | select(.workspace_id == $ws and .layout.pos_in_scrolling_layout[0]? == $col)] | length')

if [ "$dir" = down ]; then
	if [ "$row" -lt "$count" ]; then
		niri msg action move-window-down
	else
		niri msg action consume-or-expel-window-right
	fi
else
	if [ "$row" -gt 1 ]; then
		niri msg action move-window-up
	else
		niri msg action consume-or-expel-window-left
	fi
fi
