#!/bin/bash
set -eu
cd "$(dirname "$0")"
base="${XDG_DATA_HOME:-$HOME/.local/share}"
export XDG_DATA_HOME="$base/spellbound-aprendices"
exec ./jugar.sh "$@"
