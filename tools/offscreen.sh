#!/usr/bin/env bash
# Dev helper (Linux only): run Godot on the real GPU without opening a window on your desktop.
# usage: tools/offscreen.sh [-s WxH] [-t seconds] <godot args...>      needs: gamescope, Godot flatpak or $GODOT
# separate user data, so tests never touch a real save
data="${TMPDIR:-/tmp}/plenty-dev-data"; mkdir -p "$data"; export XDG_DATA_HOME="$data"
set -u
here="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
size=1280x720; limit=120
while getopts "s:t:" o; do case $o in s) size=$OPTARG;; t) limit=$OPTARG;; *) exit 2;; esac; done
shift $((OPTIND-1))
w=${size%x*}; h=${size#*x}
if [ -n "${GODOT:-}" ]; then run=("$GODOT"); else run=(flatpak run --filesystem=/tmp --command=env org.godotengine.Godot XDG_DATA_HOME="$data" godot); fi
timeout "$limit" gamescope --backend headless -W "$w" -H "$h" -w "$w" -h "$h" -r "${FPS:-0}" -- "${run[@]}" --path "$here" --resolution "$size" "$@" 2>&1 \
  | grep -vE '\[gamescope\]|xkbcomp|XKEYBOARD|keysym|^> |^\s*$|NVVM|failed to read Wayland|Vulkan 1\.|Godot Engine v|not fatal to the X'
