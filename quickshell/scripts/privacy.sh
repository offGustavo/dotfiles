#!/usr/bin/env bash
# Privacy state for the bar, GNOME-style: who is using the microphone,
# camera, screen and location right now.
#   {"mic":["Firefox"],"cam":[],"screen":[],"loc":false}
# Needs pw-dump, jq; optional fuser (psmisc) and busctl.

${PW_DUMP:-pw-dump} 2>/dev/null | jq -c '
  def app: .info.props as $p
    | ($p."application.name" // $p."application.process.binary" // $p."node.description" // $p."node.name" // "Unknown");
  def isCamera: (.info.props."device.api" // "") as $a | ($a == "v4l2" or $a == "libcamera");
  def sources($links; $byId): .id as $id
    | [$links[] | select(.["input-node-id"] == $id) | $byId[(.["output-node-id"] | tostring)] | select(. != null)];

  [.[] | select(.type == "PipeWire:Interface:Node")] as $nodes
  | [.[] | select(.type == "PipeWire:Interface:Link") | .info] as $links
  | ($nodes | map({key: (.id | tostring), value: .}) | from_entries) as $byId
  | ($nodes | map(select(.info.props."media.class" == "Stream/Input/Audio"
                       and ((.info.props."stream.monitor" // false) | not)
                       and ((.info.props."stream.capture.sink" // false) | not)
                       and ((.info.props."node.name" // "") | test("peak|monitor"; "i") | not)))) as $micStreams
  | ($nodes | map(select(.info.props."media.class" == "Stream/Input/Video"))) as $vidStreams
  | ($vidStreams | map(select(any(sources($links; $byId)[]; isCamera)) | app) | unique) as $cam
  | ($vidStreams | map(select(any(sources($links; $byId)[]; isCamera | not)) | app)) as $castApps
  | ($nodes | map(select(.info.props."media.class" == "Video/Source" and (isCamera | not) and .info.state == "running")) | length) as $casts
  | {
      "mic": ($micStreams | map(app) | unique),
      "cam": $cam,
      "screen": (($castApps + (if $casts > 0 and ($castApps | length) == 0 then ["Screen cast"] else [] end)) | unique),
      "micBusy": any($nodes[]; ((.info.props."media.class" // "") | startswith("Audio/Source")) and .info.state == "running"),
      "camBusy": any($nodes[]; isCamera and .info.state == "running")
    }
' | {
  read -r json || json='{"mic":[],"cam":[],"screen":[],"micBusy":false,"camBusy":false}'

  # programs opening the camera directly (not through PipeWire)
  direct=""
  if command -v fuser >/dev/null 2>&1 && ls /dev/video* >/dev/null 2>&1; then
    for pid in $(fuser /dev/video* 2>/dev/null); do
      name=$(cat "/proc/$pid/comm" 2>/dev/null) && [ "$name" != pipewire ] && [ "$name" != wireplumber ] && direct="$direct$name\n"
    done
  fi

  loc=false
  busctl get-property --system org.freedesktop.GeoClue2 /org/freedesktop/GeoClue2/Manager \
    org.freedesktop.GeoClue2.Manager InUse 2>/dev/null | grep -q true && loc=true

  printf '%s' "$json" | jq -c --arg direct "$(printf "$direct")" --argjson loc "$loc" '
    .cam = ((.cam + ($direct | split("\n") | map(select(. != "")))) | unique)
    | .mic = (if (.mic | length) == 0 and .micBusy then ["Unknown app"] else .mic end)
    | .cam = (if (.cam | length) == 0 and .camBusy then ["Unknown app"] else .cam end)
    | .loc = $loc
    | del(.micBusy, .camBusy)'
}
