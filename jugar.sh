#!/bin/bash
set -eu
cd "$(dirname "$0")"
engine="${GODOT:-$HOME/.local/opt/spellbound/Godot_v4.4.1-stable_linux.x86_64}"
if [[ ! -x "$engine" ]]; then engine=$(command -v godot4 || command -v godot); fi
if [[ ! -d .godot/imported ]]; then "$engine" --headless --import; fi
exec "$engine" "$@"
