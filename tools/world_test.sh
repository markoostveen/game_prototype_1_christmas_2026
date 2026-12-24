#!/usr/bin/env bash
# Headless gameplay tests, one process per island number. usage: tools/world_test.sh [island...]
# separate user data, so tests never touch a real save
data="${TMPDIR:-/tmp}/plenty-dev-data"; mkdir -p "$data"; export XDG_DATA_HOME="$data"
cd "$(dirname "${BASH_SOURCE[0]}")/.." || exit 1
if [ -n "${GODOT:-}" ]; then run=("$GODOT"); else run=(flatpak run --filesystem=/tmp --command=env org.godotengine.Godot XDG_DATA_HOME="$data" godot); fi
[ $# -eq 0 ] && set -- 7 12 999
for s in "$@"; do
  ( timeout 100 "${run[@]}" --headless --path . res://tests/test_world.tscn -- --shot /tmp x "$s" 2>&1 | grep -E 'FAIL|note:|SCRIPT ERROR|checks|crash' ) &
done; wait
