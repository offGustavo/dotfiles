#!/usr/bin/env bash
#
# Emoji/character picker: rofimoji with fzf-menu as its dmenu selector.
# Arguments go to rofimoji (default: -a copy).

shim=$(mktemp -d)
trap 'rm -rf "$shim"' EXIT
ln -s "$(command -v fzf-menu)" "$shim/dmenu"

[[ $# -gt 0 ]] || set -- -a copy
PATH="$shim:$PATH" rofimoji --selector dmenu "$@"
