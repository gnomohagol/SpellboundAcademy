#!/bin/bash
# Ensayo aislado con la voz elegida. No comparte partidas ni recursos importados.
set -euo pipefail
cd "$(dirname "$0")/.."
stage=$(mktemp -d)
trap 'rm -rf "$stage"' EXIT
cp -r project.godot academy.{gd,tscn} art data jugar.sh tests test.sh "$stage/"
cp -r voice_candidates/archimago "$stage/voice"
python3 -B tools/animation/prepare.py "$stage"
python3 -B - "$stage" <<'PY'
import sys
from pathlib import Path
from tools.check_data import check
errors = check(Path(sys.argv[1]))
if errors:
    sys.exit("\n".join(errors))
PY
export XDG_DATA_HOME="${XDG_DATA_HOME:-$HOME/.local/share}/spellbound-archimago"
if [[ ${1:-} == --test ]]; then
    "$stage/test.sh"
    cp tools/animation/check_rig.gd "$stage/"
    XDG_DATA_HOME="$stage/rigdata" SPELL_TEST=1 timeout 15 "$stage/jugar.sh" --headless --script check_rig.gd | grep -x "RIG PASS"
else
    "$stage/jugar.sh"
fi
