#!/bin/bash
set -eu
cd "$(dirname "$0")"
base="${XDG_DATA_HOME:-$HOME/.local/share}"
export XDG_DATA_HOME="$base/spellbound-aprendices"
path="godot/app_userdata/Spellbound Academy/apprentices.cfg"
src="$base/spellbound-archimago/$path"
dest="$XDG_DATA_HOME/$path"
if [[ -f "$src" && ! -e "$dest" ]]; then
    mkdir -p "$(dirname "$dest")"
    cp -n -- "$src" "$dest"
fi
exec ./jugar.sh "$@"
