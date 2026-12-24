#!/usr/bin/env bash
# Run the headless simulation tests.
# separate user data, so tests never touch a real save
data="${TMPDIR:-/tmp}/plenty-dev-data"; mkdir -p "$data"; export XDG_DATA_HOME="$data"
cd "$(dirname "${BASH_SOURCE[0]}")/.."
if [ -n "${GODOT:-}" ]; then run=("$GODOT"); else run=(flatpak run --filesystem=/tmp --command=env org.godotengine.Godot XDG_DATA_HOME="$data" godot); fi
"${run[@]}" --headless --path . res://tests/test_sim.tscn 2>&1 | grep -vE '^\s*$|^Godot Engine|icon.png|image_loader'
exit "${PIPESTATUS[0]}"
