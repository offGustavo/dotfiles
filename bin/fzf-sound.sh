#!/usr/bin/env bash
#
# Pick the default audio output (or input, with --input) with fzf

# Open in a floating terminal when started outside one (keybind, bar click)
[[ -t 0 && -t 1 ]] || exec fzf-menu --run "$0" "$@"

if [[ "$1" == "--input" ]]; then
  class="Audio/Source" key="default.audio.source" title="Audio Input"
else
  class="Audio/Sink" key="default.audio.sink" title="Audio Output"
fi

# "<id>\t<marker> <description>", the current default marked with "*"
devices=$(pw-dump | jq -r --arg class "$class" --arg key "$key" '
  ([.[] | select(.type == "PipeWire:Interface:Metadata" and .props."metadata.name" == "default")
    | .metadata[] | select(.key == $key) | .value.name] | first) as $default
  | .[] | select(.type == "PipeWire:Interface:Node") | .info.props
  | select(."media.class" == $class)
  | "\(."object.id")\t\(if ."node.name" == $default then "*" else " " end) \(."node.description" // ."node.name")"')

if [[ -z "$devices" ]]; then
  notify-send "$title" "No devices found"
  exit 1
fi

selected=$(fzf --no-preview -d $'\t' --with-nth 2 --prompt "$title: " <<<"$devices") || exit 0

wpctl set-default "${selected%%$'\t'*}"
notify-send "$title" "Switched to: ${selected#*$'\t'? }"
