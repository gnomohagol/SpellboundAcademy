#!/bin/bash
# Exporta la versión web de una rama o commit: web/export_web.sh <commit> <carpeta de salida>
# No toca el árbol de trabajo: exporta desde `git archive`. Requiere Godot 4.7.2 y sus plantillas web.
set -euo pipefail
here="$(cd "$(dirname "$0")" && pwd)"
repo="$(cd "$here/.." && pwd)"
ref="${1:?commit o rama}"; out="${2:?carpeta de salida}"
G="${GODOT_WEB:-$HOME/Applications/godot/Godot_v4.7.2-stable_linux.x86_64}"
tmp=$(mktemp -d); trap 'rm -rf "$tmp"' EXIT
git -C "$repo" archive "$ref" | tar -x -C "$tmp"
mkdir -p "$tmp/web"
for file in export_presets.cfg web/web_boost.gd web/web_gate.gd; do
    if [[ ! -f "$tmp/$file" ]]; then cp "$repo/$file" "$tmp/$file"; fi
done
# Sincronizar la boca con los clips del commit exportado, no con los de otra rama.
python3 "$repo/tools/refresh_speech.py" "$tmp"
python3 - "$tmp/project.godot" <<'PY'
import sys
p=sys.argv[1]; s=open(p,encoding="utf-8").read()
if 'run/main_scene="res://academy.tscn"' not in s:
    sys.exit("No se reconoce la escena de inicio")
s=s.replace('run/main_scene="res://academy.tscn"','run/main_scene="res://web_gate.tscn"')
s=s.rstrip("\n")+'\n[autoload]\nWebBoost="*res://web/web_boost.gd"\n'
open(p,"w",encoding="utf-8").write(s)
PY
cat > "$tmp/web_gate.tscn" <<'TSCN'
[gd_scene load_steps=2 format=3]
[ext_resource type="Script" path="res://web/web_gate.gd" id="1"]
[node name="WebGate" type="Control"]
script = ExtResource("1")
TSCN
build=$(mktemp -d)
trap 'rm -rf "$tmp" "$build"' EXIT
(
    cd "$tmp"
    "$G" --headless --import >"$build/import.log" 2>&1 || { cat "$build/import.log" >&2; exit 1; }
    "$G" --headless --export-release Web "$build/index.html" >"$build/export.log" 2>&1 || { cat "$build/export.log" >&2; exit 1; }
)
if grep -E '(^|[[:space:]])(SCRIPT )?ERROR:' "$build/"*.log >&2; then exit 1; fi
for ext in html wasm js pck; do
    [[ -s "$build/index.$ext" ]] || { echo "Falta index.$ext" >&2; exit 1; }
done
# A previous offline worker can serve an old pack even on a versioned HTML URL.
# Version network requests while retaining the original virtual filesystem path.
python3 - "$build" "$(git -C "$repo" rev-parse --short "$ref")" <<'PY'
from pathlib import Path
import sys
root, rev = Path(sys.argv[1]), sys.argv[2]
def patch(name, before, after):
    path = root / name
    data = path.read_text()
    if data.count(before) != 1:
        raise SystemExit(f"Unexpected Godot template in {name}: {before}")
    path.write_text(data.replace(before, after))
patch("index.html", 'src="index.js"', f'src="index.js?v={rev}"')
patch("index.js", "this.preloadFile(pack, pack)", f"this.preloadFile(pack + '?v={rev}', pack)")
patch("index.html", '"index.pck":', f'"index.pck?v={rev}":')
for name in ("index.js", "index.pck"):
    patch("index.service.worker.js", f'"{name}"', f'"{name}?v={rev}"')
PY
mkdir -p "$out"
cp "$build"/index* "$out/"
echo "Exportación terminada en $out"
