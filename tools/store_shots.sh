#!/usr/bin/env bash
# Steam store screenshots at 1920x1080, from the scripted smoke tours (tools/ui_smoke.gd):
# the trailer's reel (the nudge, its count and the PAID, the Cage, an Enforcer), the feature tour
# (a long TAKE x MULT count, the home screen) and a night-14 felt. Picks the clean frames into
# docs/store/screenshots/ as 01..NN.png. Needs xvfb-run and a Godot 4.7 binary:
#   GODOT=/path/to/godot tools/store_shots.sh
set -euo pipefail
cd "$(dirname "$0")/.."
GODOT=${GODOT:-godot}
work=$(mktemp -d)
trap 'rm -rf "${work:?}"' EXIT
out=docs/store/screenshots
mkdir -p "$out"
for mode in features late nudge cage boss; do   # side by side: each has its own window
  mkdir -p "$work/$mode"
  case $mode in nudge|cage|boss) args=(reel "part=$mode") ;; *) args=("$mode") ;; esac
  timeout 600 xvfb-run -a -s "-screen 0 1920x1080x24" "$GODOT" --path . --windowed --resolution 1920x1080 \
    -- smoke="$work/$mode" "${args[@]}" clean profile="user://store_$mode.json" > "$work/$mode.log" 2>&1 &
done
wait
rm -f "$out"/[0-9][0-9]_*.png
n=0
for pick in nudge/reel_nudge nudge/reel_total late/late_table cage/reel_cage features/f06_count_done \
            nudge/reel_paid boss/reel_boss features/f19_home_decor; do
  if [ -f "$work/$pick.png" ]; then
    n=$((n + 1))
    cp "$work/$pick.png" "$out/$(printf %02d $n)_$(basename "$pick").png"
  else
    echo "missing: $pick (see $work/${pick%%/*}.log)" >&2
  fi
done
echo "$n screenshots in $out"
