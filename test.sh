#!/bin/bash
set -eu
cd "$(dirname "$0")"
tmp=$(mktemp -d /tmp/spellbound.XXXXXXXX)
trap 'rm -rf "$tmp"' EXIT
export XDG_DATA_HOME="$tmp" SPELL_TEST=1
python3 tools/check_data.py
python3 tests/voice_pacing.py
python3 tests/speech_sync.py
for script in tests/smoke.gd tests/progress_test.gd tests/enrolment_test.gd tests/coach_test.gd tests/battle_test.gd tests/equipment_test.gd tests/forest_test.gd tests/expedition_test.gd tests/adventure_test.gd tests/pets_test.gd tests/nursery_test.gd tests/pet_effect_test.gd tests/companion_fx_test.gd tests/enemy_attack_test.gd tests/enemy_fx_test.gd tests/spell_fx_test.gd tests/cast_pose_test.gd tests/realm_test.gd tests/save_slots_test.gd tests/overworld_test.gd tests/frontier_test.gd tests/fauna_test.gd tests/chain_test.gd tests/paths_test.gd tests/grimoire_test.gd tests/spoils_test.gd tests/soundtrack_test.gd tests/codexbook_test.gd tests/satchel_test.gd tests/trials_test.gd tests/legend_test.gd tests/regalia_test.gd tests/decor_test.gd; do
	export XDG_DATA_HOME="$tmp/$(basename "$script" .gd)"
	mkdir -p "$XDG_DATA_HOME"
	timeout 30 ./jugar.sh --headless --script "$script" | tee "$tmp/log"
	grep -qx PASS "$tmp/log"
done
