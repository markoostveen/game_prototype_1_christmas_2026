#!/usr/bin/env bash
# Build both releases into build/. Needs the matching export templates installed in Godot.
cd "$(dirname "${BASH_SOURCE[0]}")/.." || exit 1
if [ -n "${GODOT:-}" ]; then run=("$GODOT"); else run=(flatpak run org.godotengine.Godot); fi
mkdir -p build/linux build/windows; touch build/.gdignore
for p in Linux:build/linux/plenty.x86_64 Windows:build/windows/plenty.exe; do
  "${run[@]}" --headless --path . --export-release "${p%%:*}" "${p#*:}" 2>&1 | grep -E 'ERROR|WARNING|rror:' 
  [ -s "${p#*:}" ] && ls -lh "${p#*:}" || { echo "export failed: $p"; exit 1; }
done
