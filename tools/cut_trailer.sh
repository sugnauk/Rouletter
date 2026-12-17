#!/usr/bin/env bash
# Cuts a draft Steam trailer (1920x1080, 60 fps, H.264 + AAC) from the raw clips that
# tools/trailer.sh records, with text cards, an end card and the game's own music underneath.
#   TRAILER_ARGS=nomusic GODOT=/path/to/godot tools/trailer.sh 1920x1080 features moments late
#   GODOT=/path/to/godot tools/cut_trailer.sh
# Output: docs/store/trailer/rouletter_trailer.mp4 (git-ignored, like the clips).
# Record the clips with `nomusic` so the music doesn't jump at every cut; this script lays one
# continuous track (the victory theme, synthesised by scenes/ui/music.gd) under the whole thing.
# The shot list below is timed to the scripted tours in tools/ui_smoke.gd: if a tour's timings
# change, re-check the in/out points (a contact sheet helps:
#   ffmpeg -i clip.avi -vf "fps=1,scale=320:-1,tile=6x8" -frames:v 1 sheet.png).
set -euo pipefail
cd "$(dirname "$0")/.."
GODOT=${GODOT:-godot}
dir=docs/store/trailer
out=$dir/rouletter_trailer.mp4
work=$(mktemp -d)
trap 'rm -rf "${work:?}"' EXIT
JERSEY=fonts/Jersey10Rouletter-Regular.ttf
GOLD=0xf2c14e
BG=0x0b0a0f
FADE=0.15

# Shot list: clip  in-point  length (seconds), or card TEXT length (_ is a space, | a new line).
SHOTS=(
  "clip features 19.2 6.4"                       # the count climbs: GREAT! .. OBSCENE!!! .. LEGENDARY!!!!
  "card THE_WHEEL|IS_ALWAYS_FAIR. 1.7"
  "clip moments 2.2 5.0"                         # a slow-mo landing on a straight-up bet
  "card THE_FELT|IS_WHAT_YOU_BUILD. 1.7"
  "clip features 4.3 9.6"                        # TAKE x MULT: chips fire, the multiplier climbs
  "clip late 1.8 4.0"                            # a night-14 felt, packed with chips
  "card PAY_OFF_A|\$1,000,000_MARKER. 1.9"
  "clip late 32.8 3.6"                           # the Cage, over that felt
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
  n=$((n + 1))
  part="$work/$(printf %02d $n).mp4"
  if [ "$kind" = clip ]; then
    src=$dir/$a.avi; start=$b; len=$c
    ffmpeg -v error -y -ss "$start" -t "$len" -i "$src" \
      -vf "scale=1920:1080:flags=neighbor,fps=60,fade=in:d=$FADE,fade=out:st=$(echo "$len - $FADE" | bc):d=$FADE,format=yuv420p" \
      -af "aresample=48000,aformat=channel_layouts=stereo,afade=in:d=$FADE,afade=out:st=$(echo "$len - $FADE" | bc):d=$FADE" \
      -c:v libx264 -crf 16 -preset medium -c:a aac -b:a 192k "$part"
  else
    text=${a//_/ }; len=$b
    IFS='|' read -r -a lines <<< "$text"
    draw=""
    for i in "${!lines[@]}"; do   # one centred drawtext per line, 160 px apart
      printf '%s' "${lines[$i]}" > "$work/card${n}_$i.txt"
      y=$(echo "540 + ($i - (${#lines[@]} - 1) / 2) * 160" | bc -l)
      draw+="drawtext=fontfile=$JERSEY:textfile=$work/card${n}_$i.txt:fontsize=72:fontcolor=$GOLD:x=(w-tw)/2:y=$y-th/2,"
    done
    ffmpeg -v error -y -f lavfi -i "color=c=$BG:s=1920x1080:r=60:d=$len" -f lavfi -i "anullsrc=r=48000:cl=stereo" -t "$len" \
      -vf "${draw}fade=in:d=0.25,fade=out:st=$(echo "$len - 0.25" | bc):d=0.25,format=yuv420p" \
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
  -filter_complex "[0:v]scale=1920:1080:flags=neighbor,eq=brightness=-0.12[bg];[1:v]scale=1440:-1:flags=neighbor[logo];[bg][logo]overlay=(W-w)/2:(H-h)/2-110,drawtext=fontfile=$JERSEY:textfile=$work/end.txt:fontsize=96:fontcolor=$GOLD:x=(w-tw)/2:y=h-250,fps=60,fade=in:d=0.4,format=yuv420p[v]" \
  -map "[v]" -map 2:a -c:v libx264 -crf 16 -preset medium -c:a aac -b:a 192k "$part"
parts+=("$part")

# Join, then lay the music under the sound effects.
for p in "${parts[@]}"; do echo "file '$p'" >> "$work/list.txt"; done
ffmpeg -v error -y -f concat -safe 0 -i "$work/list.txt" -c copy "$work/joined.mp4"
dur=$(ffprobe -v error -show_entries format=duration -of csv=p=0 "$work/joined.mp4")
ffmpeg -v error -y -i "$work/joined.mp4" -stream_loop -1 -i "$work/music.wav" \
  -filter_complex "[1:a]aresample=48000,aformat=channel_layouts=stereo,atrim=0:$dur,volume=0.55,afade=in:d=0.3,afade=out:st=$(echo "$dur - 2.0" | bc):d=2.0[m];[0:a]volume=1.0[s];[s][m]amix=inputs=2:duration=first:normalize=0,alimiter=limit=0.95[a]" \
  -map 0:v -map "[a]" -c:v copy -c:a aac -b:a 192k -movflags +faststart "$out"
echo "$out: $(printf %.1f "$dur") s"
