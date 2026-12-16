#!/usr/bin/env bash
# Raw trailer clips: records the scripted smoke tours with Godot's movie writer (fixed 60 fps,
# so slow machines still give smooth clips) into docs/store/trailer/*.avi (MJPEG + WAV audio).
# Cut the trailer from these in any video editor; see docs/store/README.md.
#   GODOT=/path/to/godot tools/trailer.sh [WIDTHxHEIGHT] [tour ...]
# Tours: features (the count, titles, Cage, Casebook), moments (slow-mo ball landings),
# late (a night-14 felt), styles (Pawn Shop cosmetics), tour (title to Cage).
# TRAILER_ARGS=nomusic records sound effects only (tools/cut_trailer.sh lays the music under).
set -euo pipefail
cd "$(dirname "$0")/.."
GODOT=${GODOT:-godot}
res=${1:-1920x1080}
shift || true
tours=("$@")
[ ${#tours[@]} -eq 0 ] && tours=(features moments late styles tour)
out=docs/store/trailer
mkdir -p "$out"
work=$(mktemp -d)
trap 'rm -rf "${work:?}"' EXIT
for t in "${tours[@]}"; do
  echo "recording $t at $res..."
  timeout 1800 xvfb-run -a -s "-screen 0 ${res}x24" "$GODOT" --path . --windowed --resolution "$res" \
    --write-movie "$out/$t.avi" --fixed-fps 60 \
    -- smoke="$work" "$t" ${TRAILER_ARGS:-} profile="user://trailer_$t.json" > "$work/$t.log" 2>&1 || echo "  ($t exited early; see the clip)"
  ls -lh "$out/$t.avi" 2>/dev/null || echo "  no clip for $t" >&2
done
