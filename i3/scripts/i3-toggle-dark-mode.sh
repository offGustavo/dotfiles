#!/usr/bin/env bash

# Change Theme Globally
toggle-dark-mode.sh

# Read New Theme
CURRENT_SCHEME=$(dconf read /org/gnome/desktop/interface/color-scheme)

I3_DIR="$HOME/.config/i3"
THEME_FILE="$I3_DIR/config"

if [ "$CURRENT_SCHEME" = "'prefer-light'" ]; then
    THEME_SRC="$I3_DIR/theme/light.conf"
else
    THEME_SRC="$I3_DIR/theme/dark.conf"
fi

# BASE
cat << 'EOF' > "$THEME_FILE"
# WARN: AUTOGEN FILE
# Do not edit there, use the included file to edit the config

include ~/.config/i3/src/i3.config

EOF

# Extract the active theme: the name comment right above the first
# uncommented `set` line, followed by all uncommented `set` lines.
# - "# # Name" and "# set ..." lines are treated as disabled/commented-out
# - "# Name" is treated as the theme name
awk '
  /^#[[:space:]]*[^#[:space:]]/ && !/^#[[:space:]]*set[[:space:]]/ { name = $0; next }
  /^[[:space:]]*set[[:space:]]/ {
    if (!printed && name != "") { print name; printed = 1 }
    print
  }
' "$THEME_SRC" >> "$THEME_FILE"

i3-msg reload
