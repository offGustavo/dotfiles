#!/usr/bin/env bash
#
# terminal application launcher using fzf
# Based on: https://gitlab.com/FlyingWombat/my-scripts/blob/master/sway-launcher
# [sway-launcher-desktop](https://gist.github.com/Biont/40ef59652acf3673520c7a03c9f22d2a)

shopt -s nullglob
if [[ "$1" == 'describe' ]]; then
  shift
  if [[ $2 == 'command' ]]; then
    title=$1
    readarray arr < <(whatis -l "$1" 2>/dev/null)
    description="${arr[0]}"
    description="${description#* - }"
  else
    title=$(sed -ne '/^Name=/{s/^Name=//;p;q}' "$1")
    description=$(sed -ne '/^Comment=/{s/^Comment=//;p;q}' "$1")
  fi
  echo -e "\033[33m$title\033[0m"
  echo "${description:-No description}"
  exit
fi

# Open in a floating terminal when started outside one (keybind, bar click)
[[ -t 0 && -t 1 ]] || exec fzf-menu --run "$0" "$@"

HIST_FILE="${XDG_CACHE_HOME:-$HOME/.cache}/${0##*/}-history.txt"

# Application dirs from the XDG base dir spec (works on NixOS, where
# /usr/share/applications doesn't exist)
DIRS=()
IFS=: read -ra _data_dirs <<<"${XDG_DATA_HOME:-$HOME/.local/share}:${XDG_DATA_DIRS:-/usr/local/share:/usr/share}"
for _d in "${_data_dirs[@]}"; do
  [[ -n "$_d" && -d "$_d/applications" ]] && DIRS+=("$_d/applications")
done

GLYPH_COMMAND="  "
GLYPH_DESKTOP="  "

touch "$HIST_FILE"
readarray HIST_LINES <"$HIST_FILE"
FZFPIPE=$(mktemp)
PIDFILE=$(mktemp)
trap 'rm "$FZFPIPE" "$PIDFILE"' EXIT INT

# Append Launcher History, removing usage count
(printf '%s' "${HIST_LINES[@]#* }" >>"$FZFPIPE") &

# Load and append Desktop entries
(
  # Earlier dirs take precedence: keep only the first file for each desktop ID
  declare -A seen
  files=()
  for dir in "${DIRS[@]}"; do
    for f in "$dir/"*.desktop; do
      id=${f##*/}
      [[ -n "${seen[$id]}" ]] && continue
      seen[$id]=1
      files+=("$f")
    done
  done
  ((${#files[@]})) && awk -v pre="$GLYPH_DESKTOP" -F= '
                BEGINFILE{application=0;block="";a=0}
                /^\[Desktop Entry\]/{block="entry"}
                /^Type=Application/{application=1}
                /^\[Desktop Action/{
                  sub("^\\[Desktop Action ", "");
                  sub("\\]$", "");
                  block="action";
                  a++;
                  actions[a,"key"]=$0
                }
                /^Name=/{
                if(block=="action") {
                    actions[a,"name"]=$2;
                } else {
                    name=$2
                }
                }
                ENDFILE{
                  if (application){
                      print FILENAME "\034desktop\034\033[33m" pre name "\033[0m";
                      if (a>0)
                          for (i=1; i<=a; i++)
                              print FILENAME "\034desktop\034\033[33m" pre name "\033[0m (" actions[i, "name"] ")\034" actions[i, "key"]
                  }
                }' \
      "${files[@]}" </dev/null >>"$FZFPIPE"
) &

# Load and append command list
(
  IFS=:
  read -ra path <<<"$PATH"
  for dir in "${path[@]}"; do
    [[ -n "$dir" && -d "$dir" ]] || continue
    for f in "$dir/"*; do
      [[ -x "$f" && ! -d "$f" ]] && printf '%s\n' "$f"
    done
  done |
    awk -F / -v pre="$GLYPH_COMMAND" '{print $NF "\034command\034\033[31m" pre "\033[0m" $NF;}' |
    sort -u >>"$FZFPIPE"
) &

COMMAND_STR=$(
  (
    tail -n +0 -f "$FZFPIPE" &
    echo $! >"$PIDFILE"
  ) |
    fzf +s -x -d '\034' --nth ..3 --with-nth 3 \
      --preview "$0 describe {1} {2}" \
      --info=inline-right \
      --ansi \
      --layout=reverse \
      --bind ctrl-d:preview-half-page-down,ctrl-u:preview-half-page-up
  kill -9 "$(<"$PIDFILE")" | tail -n1
) || exit 1

[ -z "$COMMAND_STR" ] && exit 1

# update history
for i in "${!HIST_LINES[@]}"; do
  if [[ "${HIST_LINES[i]}" == *" $COMMAND_STR"$'\n' ]]; then
    HIST_COUNT=${HIST_LINES[i]%% *}
    HIST_LINES[$i]="$((HIST_COUNT + 1)) $COMMAND_STR"$'\n'
    match=1
    break
  fi
done
if ! ((match)); then
  HIST_LINES+=("1 $COMMAND_STR"$'\n')
fi

printf '%s' "${HIST_LINES[@]}" | sort -nr >"$HIST_FILE"

command='echo "nope"'
# shellcheck disable=SC2086
readarray -d $'\034' -t PARAMS <<<${COMMAND_STR}
# COMMAND_STR is "<string>\034<type>"
case ${PARAMS[1]} in
desktop)
  # Define the search pattern that specifies the block to search for within the .desktop file
  PATTERN="^\\\\[Desktop Entry\\\\]"
  if [[ -n ${PARAMS[3]} ]]; then
    PATTERN="^\\\\[Desktop Action ${PARAMS[3]%?}\\\\]"
  fi
  # 1. We see a line starting [Desktop, but we're already searching: deactivate search again
  # 2. We see the specified pattern: start search
  # 3. We see an Exec= line during search: remove field codes and set variable
  # 3. We see a Path= line during search: set variable
  # 4. Finally, build command line
  command=$(awk -v pattern="${PATTERN}" -F= '
                BEGIN{a=0;exec=0; path=0}
                   /^\[Desktop/{
                    if(a){
                      a=0
                    }
                   }
                  $0 ~ pattern{
                   a=1
                  }
                  /^Exec=/{
                    if(a && !exec){
                      sub("^Exec=", "");
                      gsub(" ?%[cDdFfikmNnUuv]", "");
                      exec=$0;
                    }
                  }
                  /^Path=/{
                    if(a && !path){
                      path=$2
                    }
                   }

                END{
                  if(path){
                    print "cd " path " &&"
                  }
                  print exec
                }' "${PARAMS[0]}")

  # Use gtk-launch if available for better desktop integration
  if command -v gtk-launch >/dev/null 2>&1; then
    # Extract the desktop file basename without path
    desktop_file=$(basename "${PARAMS[0]}")
    # If it's a desktop action, we can't use gtk-launch directly
    if [[ -z ${PARAMS[3]} ]]; then
      command="gtk-launch ${desktop_file%.desktop}"
    fi
  fi
  ;;
command)
  command="${PARAMS[0]}"
  ;;
esac

# Execute the command in its own session so it survives the launcher's
# terminal closing (a plain `&` + disown still gets SIGHUP from the pty)
if [[ -n "$command" && "$command" != "echo \"nope\"" ]]; then
  setsid -f sh -c "$command" </dev/null >/dev/null 2>&1
fi

