#!/usr/bin/env bash
# Raw trailer clips: records scripted tours (tools/ui_smoke.gd) with Godot's movie writer (fixed
# 60 fps, so slow machines still give smooth clips) into docs/store/trailer/*.avi (MJPEG + WAV
# audio), sound effects only: tools/cut_trailer.sh lays the music under. Only the seconds the
# trailer uses are drawn (the tours' "FILM from to" lines), and each clip is cut down to them.
#   GODOT=/path/to/godot tools/trailer.sh [WIDTHxHEIGHT] [clip ...]
# Clips: opener, ace, glass, rod, mirrors, finale (tools/trailer_felts.gd: an item's close-up,
# then a spin on a felt built around it), cage (the counters open, a buy, a reroll), boss (an
# Enforcer's entrance), nudge (a ball nudged home), climb (a crowded count), late (a night-14 felt).
# Each clip gets a .marks file: the moments tools/cut_trailer.sh cuts to. JOBS clips record at once.
set -euo pipefail
cd "$(dirname "$0")/.."
GODOT=${GODOT:-godot}
res=${1:-1920x1080}
shift || true
clips=("$@")
[ ${#clips[@]} -eq 0 ] && clips=(opener ace glass rod mirrors finale cage boss)
out=docs/store/trailer
mkdir -p "$out"
work=$(mktemp -d)
trap 'rm -rf "${work:?}"' EXIT
record() {
  local c=$1 args n from to _
  case $c in
    climb) args=(features film=4.15-13.0) ;;
    late) args=(late film=3.0-4.9) ;;
    *) args=(reel "part=$c") ;;
  esac
  echo "recording $c at $res..."
  timeout 3000 xvfb-run -a -s "-screen 0 ${res}x24" "$GODOT" --path . --windowed --resolution "$res" \
    --write-movie "$work/$c.avi" --fixed-fps 60 \
    -- smoke="$work" "${args[@]}" nomusic clean profile="user://trailer_$c.json" > "$work/$c.log" 2>&1 || echo "  ($c exited early; see the clip)"
  grep -E "SCRIPT ERROR" -A2 "$work/$c.log" || true
  n=0
  : > "$work/$c.txt"
  while read -r _ from to; do   # MJPEG: every frame stands alone, so the cuts are exact copies
    n=$((n + 1))
    ffmpeg -nostdin -v error -y -ss "$from" -t "$(echo "$to - $from" | bc)" -i "$work/$c.avi" -c copy "$work/${c}_$n.avi"
    echo "file '$work/${c}_$n.avi'" >> "$work/$c.txt"
  done < <(grep "^FILM" "$work/$c.log")
  [ "$n" -gt 0 ] || { echo "  no film for $c" >&2; return 0; }
  ffmpeg -nostdin -v error -y -f concat -safe 0 -i "$work/$c.txt" -c copy "$out/$c.avi"
  grep "^MARK" "$work/$c.log" | cut -d' ' -f2- > "$out/$c.marks" || true
  ls -lh "$out/$c.avi"
}
for c in "${clips[@]}"; do
  while [ "$(jobs -rp | wc -l)" -ge "${JOBS:-3}" ]; do wait -n; done
  record "$c" &
done
wait
