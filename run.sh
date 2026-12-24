#!/usr/bin/env bash
# Start PLENTY on Linux: the exported build if there is one, otherwise the project through Godot 4.7+.
cd "$(dirname "${BASH_SOURCE[0]}")" || exit 1
if [ -x build/linux/plenty.x86_64 ] && [ "${1:-}" != "--dev" ]; then exec build/linux/plenty.x86_64; fi
if [ "${1:-}" = "--dev" ]; then shift; fi
if [ -n "${GODOT:-}" ]; then run=("$GODOT")
elif command -v godot >/dev/null; then run=(godot)
elif flatpak info org.godotengine.Godot >/dev/null 2>&1; then run=(flatpak run org.godotengine.Godot)
else echo "Godot 4.7 or newer is needed: https://godotengine.org/download (or set GODOT=/path/to/godot)"; exit 1; fi
[ -d .godot/imported ] || "${run[@]}" --headless --path . --import
exec "${run[@]}" --path . "$@"
