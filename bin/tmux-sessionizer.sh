#!/usr/bin/env bash

# set -xe

if [[ $# -eq 1 ]]; then
  selected=$(zoxide query "$1")
else
  selected=$(zoxide query -l | fzf-tmux -p)
  selected=$(echo "$selected" | cut -d' ' -f2)
fi

if [[ -z "$selected" ]]; then
  echo "No path!"
  exit 0
fi

selected_name=$(basename "$selected" | tr . _)
tmux_running=$(pgrep tmux)

if [[ -z "$TMUX" ]] && [[ -z "$tmux_running" ]]; then
  tmux new-session -s "$selected_name" -c "$selected" -e "NVIM_IN_TMUX=1" "nvim"
  exit 0
fi

if [[ -n "$tmux_running" ]]; then
  if ! tmux has-session -t="$selected_name" 2>/dev/null; then
    tmux new-session -ds "$selected_name" -c "$selected" -e "NVIM_IN_TMUX=1" "nvim"
  fi

  if [[ -n "$TMUX" ]]; then
    tmux switch-client -t "$selected_name"
  else
    tmux attach-session -t "$selected_name"
  fi
fi
