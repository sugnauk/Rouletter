#!/usr/bin/env bash
# Steam store screenshots at 1920x1080, from the scripted smoke tours (tools/ui_smoke.gd):
# the feature tour (a big TAKE x MULT count, the OBSCENE and LEGENDARY titles, the Casebook,
# the home screen) and the night-14 run (a packed felt, the Cage). Picks the clean frames into
# docs/store/screenshots/ as 01..NN.png. Needs xvfb-run and a Godot 4.7 binary:
#   GODOT=/path/to/godot tools/store_shots.sh
set -euo pipefail
cd "$(dirname "$0")/.."
GODOT=${GODOT:-godot}
work=$(mktemp -d)
trap 'rm -rf "${work:?}"' EXIT
out=docs/store/screenshots
mkdir -p "$out"
for mode in features late; do
  mkdir -p "$work/$mode"
  timeout 600 xvfb-run -a -s "-screen 0 1920x1080x24" "$GODOT" --path . --windowed --resolution 1920x1080 \
    -- smoke="$work/$mode" "$mode" profile="user://store_$mode.json" > "$work/$mode.log" 2>&1 || true
done
n=0
for pick in features/f06_count_done late/late_table features/f09_title_obscene late/late_cage \
            features/f11_legendary_mid features/f13_casebook_titles features/f19_home_decor features/f02_info_felt; do
  if [ -f "$work/$pick.png" ]; then
    n=$((n + 1))
    cp "$work/$pick.png" "$out/$(printf %02d $n)_$(basename "$pick").png"
  else
    echo "missing: $pick (see $work/${pick%%/*}.log)" >&2
  fi
done
echo "$n screenshots in $out"
