#!/usr/bin/env bash
#
# Launch an application, or search the web for what was typed if nothing
# matches.

SEARCH_ENGINE="https://www.google.com/search?q="

# Open in a floating terminal when started outside one (keybind, bar click)
[[ -t 0 && -t 1 ]] || exec fzf-menu --run "$0" "$@"

shopt -s nullglob

# "<desktop id>\t<name>" for every visible application, first one of each id wins
list_apps() {
  local -A seen
  local dir f id files=()
  IFS=: read -ra dirs <<<"${XDG_DATA_HOME:-$HOME/.local/share}:${XDG_DATA_DIRS:-/usr/local/share:/usr/share}"
  for dir in "${dirs[@]}"; do
    for f in "$dir/applications/"*.desktop; do
      id=${f##*/}
      [[ -n "${seen[$id]}" ]] && continue
      seen[$id]=1
      files+=("$f")
    done
  done
  ((${#files[@]})) || return
  awk -F= '
    BEGINFILE { entry = 0; name = ""; hidden = 0 }
    /^\[/ { entry = ($0 == "[Desktop Entry]") }
    entry && /^Name=/ && name == "" { name = substr($0, 6) }
    entry && /^(NoDisplay|Hidden)=true/ { hidden = 1 }
    ENDFILE {
      if (name != "" && !hidden) {
        id = FILENAME; sub(".*/", "", id); sub("\\.desktop$", "", id)
        print id "\t" name
      }
    }' "${files[@]}" | sort -t $'\t' -k2,2 -f
}

# Enter picks the highlighted app, or prints the query when nothing matches
selected=$(list_apps | fzf --no-preview -d $'\t' --with-nth 2 \
  --bind enter:accept-or-print-query --prompt "Run or Search: ") || exit 0
[[ -n "$selected" ]] || exit 0

if [[ "$selected" == *$'\t'* ]]; then
  setsid -f gtk-launch "${selected%%$'\t'*}" >/dev/null 2>&1
else
  query=$(jq -rn --arg q "$selected" '$q | @uri')
  setsid -f xdg-open "${SEARCH_ENGINE}${query}" >/dev/null 2>&1
fi
