#!/usr/bin/env bash
# Cuts a draft Steam trailer (1920x1080, 60 fps, H.264 + AAC) from the raw clips that
# tools/trailer.sh records, with text cards, an end card and the game's own music underneath.
#   GODOT=/path/to/godot tools/trailer.sh
#   GODOT=/path/to/godot tools/cut_trailer.sh
# Output: docs/store/trailer/rouletter_trailer.mp4 (git-ignored, like the clips).
# The clips carry no music, so it doesn't jump at every cut; this script lays one
# continuous track (the victory theme, synthesised by scenes/ui/music.gd) under the whole thing.
# Shots are cut to the moments the clips name (<clip>.marks: spot, felt, throw, land, count, total,
# top, paid), and every shot lasts a whole number of the music's beats, so the cuts land on them.
set -euo pipefail
cd "$(dirname "$0")/.."
GODOT=${GODOT:-godot}
dir=docs/store/trailer
out=$dir/rouletter_trailer.mp4
work=$(mktemp -d)
trap 'rm -rf "${work:?}"' EXIT
JERSEY=fonts/Jersey10Rouletter-Regular.ttf
GOLD=0xf2c14e
BG=0x1a1038
FADE=0.15

calc() { awk "BEGIN { printf \"%.4f\", $* }"; }   # (bc writes .5, which ffmpeg refuses)
BEAT=0.483871   # the victory theme's 124 beats a minute

# Shot list: clip NAME in-point beats, or card TEXT beats (_ is a space, | a new line).
# An in-point is a mark with an offset in seconds ("land-1.5"), or plain seconds.
item() {   # an item's close-up, the ball landing, then the count up to its title
  SHOTS+=("clip $1 spot 6" "clip $1 land-0.5 3" "clip $1 total-$2 $3")
}
SHOTS=(
  "clip opener land-0.6 3"                       # straight in: the ball drops...
  "clip opener total-1.0 11"                     # ...and it's millions, LEGENDARY!!!!
  "card THE_WHEEL|IS_ALWAYS_FAIR. 3"
  "card THE_FELT|IS_WHAT_YOU_BUILD. 3"
  "clip cage 0.0 4"                              # the counters open
)
item ace 1.1 8                                   # each bigger than the last
item glass 1.1 8
item rod 1.1 9
item mirrors 1.4 10
SHOTS+=(
  "clip boss 0.0 4"                              # an Enforcer walks in
  "card NOW_ALL_OF_THEM|AT_ONCE. 3"
  "clip finale felt+0.1 2"
  "clip finale land-1.2 5"
  "clip finale total-2.4 17"                     # everything fires, LEGENDARY!!!!, PAID
  "card 372_TRILLION.|ONE_SPIN. 4"
)

# The music: the victory theme, rendered from the game's synthesiser.
cat > "$work/music.gd" <<'EOF'
extends SceneTree
func _init():
	var w: AudioStreamWAV = load("res://scenes/ui/music.gd").synth("victory")
	w.save_to_wav(OS.get_environment("OUT") + "/music.wav")
	quit()
EOF
OUT="$work" "$GODOT" --headless --path . -s "$work/music.gd" > /dev/null 2>&1
test -f "$work/music.wav"

n=0
parts=()
for shot in "${SHOTS[@]}"; do
  read -r kind a b c <<< "$shot"
  if [ "$kind" = clip ]; then
    c=$(calc "$c * $BEAT")
    if [[ $b =~ ^([a-z]+)([+-][0-9.]+)?$ ]]; then
      at=$(awk -v m="${BASH_REMATCH[1]}" '$1 == m { print $2 }' "$dir/$a.marks")
      b=$(calc "$at ${BASH_REMATCH[2]:-+0}")
    fi
  else
    b=$(calc "$b * $BEAT")
  fi
  n=$((n + 1))
  part="$work/$(printf %02d $n).mp4"
  if [ "$kind" = clip ]; then
    src=$dir/$a.avi; start=$b; len=$c
    ffmpeg -v error -y -ss "$start" -t "$len" -i "$src" \
      -vf "scale=1920:1080:flags=neighbor,fps=60,fade=in:d=$FADE,fade=out:st=$(calc "$len - $FADE"):d=$FADE,format=yuv420p" \
      -af "aresample=48000,aformat=channel_layouts=stereo,afade=in:d=$FADE,afade=out:st=$(calc "$len - $FADE"):d=$FADE" \
      -c:v libx264 -crf 16 -preset medium -c:a aac -b:a 192k "$part"
  else
    text=${a//_/ }; len=$b
    IFS='|' read -r -a lines <<< "$text"
    draw=""
    for i in "${!lines[@]}"; do   # one centred drawtext per line, 160 px apart
      printf '%s' "${lines[$i]}" > "$work/card${n}_$i.txt"
      y=$(calc "540 + ($i - (${#lines[@]} - 1) / 2) * 160")
      draw+="drawtext=fontfile=$JERSEY:textfile=$work/card${n}_$i.txt:fontsize=72:fontcolor=$GOLD:x=(w-tw)/2:y=$y-th/2,"
    done
    ffmpeg -v error -y -f lavfi -i "color=c=$BG:s=1920x1080:r=60:d=$len" -f lavfi -i "anullsrc=r=48000:cl=stereo" -t "$len" \
      -vf "${draw}fade=in:d=0.25,fade=out:st=$(calc "$len - 0.25"):d=0.25,format=yuv420p" \
      -c:v libx264 -crf 16 -preset medium -c:a aac -b:a 192k "$part"
  fi
  parts+=("$part")
done

# End card: the dimmed page background, the logo, and the ask.
n=$((n + 1))
part="$work/$(printf %02d $n).mp4"
printf 'WISHLIST ON STEAM' > "$work/end.txt"
ffmpeg -v error -y -loop 1 -t 4.5 -i docs/store/art/page_background.png -loop 1 -t 4.5 -i docs/store/art/library_logo.png \
  -f lavfi -t 4.5 -i "anullsrc=r=48000:cl=stereo" \
  -filter_complex "[0:v]scale=1920:1080:flags=neighbor,eq=brightness=0.03[bg];[1:v]scale=1440:-1:flags=neighbor[logo];[bg][logo]overlay=(W-w)/2:(H-h)/2-110,drawtext=fontfile=$JERSEY:textfile=$work/end.txt:fontsize=96:fontcolor=$GOLD:x=(w-tw)/2:y=h-250,fps=60,fade=in:d=0.4,format=yuv420p[v]" \
  -map "[v]" -map 2:a -c:v libx264 -crf 16 -preset medium -c:a aac -b:a 192k "$part"
parts+=("$part")

# Join, then lay the music under the sound effects.
for p in "${parts[@]}"; do echo "file '$p'" >> "$work/list.txt"; done
ffmpeg -v error -y -f concat -safe 0 -i "$work/list.txt" -c copy "$work/joined.mp4"
dur=$(ffprobe -v error -show_entries format=duration -of csv=p=0 "$work/joined.mp4")
ffmpeg -v error -y -i "$work/joined.mp4" -stream_loop -1 -i "$work/music.wav" \
  -filter_complex "[1:a]aresample=48000,aformat=channel_layouts=stereo,atrim=0:$dur,volume=0.55,afade=in:d=0.3,afade=out:st=$(calc "$dur - 2.0"):d=2.0[m];[0:a]volume=1.0[s];[s][m]amix=inputs=2:duration=first:normalize=0,alimiter=limit=0.95[a]" \
  -map 0:v -map "[a]" -c:v copy -c:a aac -b:a 192k -movflags +faststart "$out"
echo "$out: $(printf %.1f "$dur") s"
