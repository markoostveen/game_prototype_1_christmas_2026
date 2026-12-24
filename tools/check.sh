#!/usr/bin/env bash
# Dev helper: refresh the import cache, then compile every script.
# separate user data, so tests never touch a real save
data="${TMPDIR:-/tmp}/plenty-dev-data"; mkdir -p "$data"; export XDG_DATA_HOME="$data"
cd "$(dirname "${BASH_SOURCE[0]}")/.."
g() { if [ -n "${GODOT:-}" ]; then "$GODOT" "$@"; else flatpak run --filesystem=/tmp --command=env org.godotengine.Godot XDG_DATA_HOME="$data" godot "$@"; fi; }
g --headless --path . --import >/dev/null 2>&1
g --headless --path . res://tests/check_scripts.tscn 2>&1 | grep -E 'SCRIPT ERROR|gd:[0-9]|BROKEN|^check' | grep -v backtrace | head -40
