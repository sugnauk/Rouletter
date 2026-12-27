extends RefCounted
## Procedural lounge music, synthesised once into looping AudioStreamWAVs (no audio files):
##   "title"    - the band warming up: slow, sparse, a vibe over soft chords (title and menus)
##   "lounge"   - a swung ii-V-I-vi in C: walking bass, soft comped chords, brushes, a vibe melody,
##                with a second chorus and a bridge (A A' B A, about 80 seconds)
##   "act2"     - upstairs (nights 5+): the band in A minor, slower, a muted trumpet on the tune
##   "enforcer" - the same band, darker: minor key, faster, a pedal bass and a stalking riff
##   "victory"  - bright major key, brisk, with a rising horn line
## Each has a "<track>_tension" layer (heartbeat and clock) of the same length.
## A file at res://audio/music_<track>.ogg (or .wav) replaces the synthesised version.
##
## Table tunes (STEMMED) also come apart as stems, "<track>@base" (the chords), "@drums", "@bass"
## and "@lead": the table plays all four in time and brings the band in layer by layer as the
## Take nears the payment (Sfx.set_build). Each stem is the same length as the whole tune.

const RATE := 11025          ## music is mellow; half rate keeps synthesis quick, even on the web

## [root midi, chord intervals] per bar.
const LOUNGE_BARS := [[50, [0, 3, 7, 10]], [55, [0, 4, 7, 10]], [48, [0, 4, 7, 11]], [57, [0, 3, 7, 10]],
	[50, [0, 3, 7, 10]], [55, [0, 4, 7, 10]], [52, [0, 3, 7, 10]], [57, [0, 4, 7, 10]]]
## The bridge: IV-iii-vi-II7, then ii-V-I and a turnaround back to the top.
const LOUNGE_B_BARS := [[53, [0, 4, 7, 11]], [52, [0, 3, 7, 10]], [57, [0, 3, 7, 10]], [50, [0, 4, 7, 10]],
	[50, [0, 3, 7, 10]], [55, [0, 4, 7, 10]], [48, [0, 4, 7, 11]], [57, [0, 4, 7, 10]]]
const ENFORCER_BARS := [[45, [0, 3, 7, 10]], [45, [0, 3, 7, 10]], [41, [0, 4, 7, 11]], [40, [0, 4, 7, 10]],
	[45, [0, 3, 7, 10]], [43, [0, 4, 7, 10]], [41, [0, 4, 7, 11]], [40, [0, 4, 7, 10]]]
## Vibraphone melody, one note per beat (midi, 0 = rest), 8 bars x 4 beats.
const LOUNGE_MELODY := [77, 0, 74, 72, 74, 0, 71, 0, 72, 76, 79, 0, 76, 0, 72, 0,
	77, 0, 74, 72, 71, 74, 77, 0, 76, 0, 74, 72, 73, 0, 0, 0]
## The second time round: the same shape, answered higher.
const LOUNGE_MELODY_2 := [77, 0, 81, 79, 77, 0, 74, 0, 76, 79, 84, 0, 81, 0, 79, 0,
	77, 81, 79, 77, 74, 77, 79, 0, 76, 0, 0, 72, 73, 76, 0, 0]
const LOUNGE_B_MELODY := [81, 0, 79, 76, 79, 0, 74, 0, 76, 0, 72, 74, 78, 0, 0, 0,
	77, 0, 74, 72, 71, 0, 74, 77, 76, 0, 79, 0, 73, 0, 76, 0]
## Upstairs: A minor, i-iv-V7-i, VI-ii-V7-V7, then a bridge that climbs.
const ACT2_BARS := [[57, [0, 3, 7, 10]], [50, [0, 3, 7, 10]], [52, [0, 4, 7, 10]], [57, [0, 3, 7, 10]],
	[53, [0, 4, 7, 11]], [47, [0, 3, 6, 10]], [52, [0, 4, 7, 10]], [52, [0, 4, 7, 10]]]
const ACT2_B_BARS := [[50, [0, 3, 7, 10]], [55, [0, 4, 7, 10]], [48, [0, 4, 7, 11]], [53, [0, 4, 7, 11]],
	[47, [0, 3, 6, 10]], [52, [0, 4, 7, 10]], [57, [0, 3, 7, 10]], [52, [0, 4, 7, 10]]]
const ACT2_MELODY := [76, 0, 72, 69, 72, 0, 74, 0, 71, 0, 68, 71, 69, 0, 0, 0,
	72, 0, 76, 0, 74, 0, 71, 69, 68, 71, 74, 0, 71, 0, 0, 0]
const ACT2_B_MELODY := [77, 0, 74, 0, 79, 0, 77, 74, 76, 0, 72, 0, 81, 0, 79, 76,
	74, 0, 71, 0, 68, 0, 71, 74, 72, 0, 69, 0, 68, 0, 0, 0]
## Title: Cmaj7-Am7-Dm7-G7, twice, slow, the vibe picking out a few notes.
const TITLE_BARS := [[48, [0, 4, 7, 11]], [57, [0, 3, 7, 10]], [50, [0, 3, 7, 10]], [55, [0, 4, 7, 10]],
	[48, [0, 4, 7, 11]], [57, [0, 3, 7, 10]], [53, [0, 4, 7, 11]], [55, [0, 4, 7, 10]]]
const TITLE_MELODY := [76, 0, 0, 79, 0, 0, 76, 0, 72, 0, 0, 0, 0, 0, 74, 77,
	76, 0, 0, 79, 84, 0, 0, 81, 81, 0, 0, 0, 79, 0, 74, 0]
## The victory theme: the lounge band in a bright major key, brisk, with a rising horn line.
const VICTORY_BARS := [[48, [0, 4, 7, 11]], [53, [0, 4, 7, 11]], [50, [0, 3, 7, 10]], [55, [0, 4, 7, 10]],
	[48, [0, 4, 7, 11]], [57, [0, 3, 7, 10]], [53, [0, 4, 7, 11]], [55, [0, 4, 7, 10]]]
const VICTORY_MELODY := [72, 76, 79, 0, 84, 0, 79, 76, 77, 81, 84, 0, 83, 0, 79, 0,
	76, 79, 84, 0, 88, 0, 84, 81, 81, 84, 89, 0, 86, 0, 0, 0]
const ENFORCER_MELODY := [69, 0, 72, 0, 76, 75, 0, 0, 69, 0, 72, 0, 71, 0, 68, 0,
	69, 0, 72, 0, 76, 79, 0, 77, 76, 0, 72, 0, 68, 0, 0, 0]

## The table's tunes, which play as stems, and the band's parts in each stem.
const STEMMED := ["lounge", "act2", "enforcer"]
const STEMS := {"base": ["comp"], "drums": ["drums"], "bass": ["bass"], "lead": ["lead"]}
const STEM_ORDER := ["base", "drums", "bass", "lead"]


## Does this tune play as stems? (Not when a recorded file replaces it.)
static func stemmed(track: String) -> bool:
	return track in STEMMED and load_file(track) == null


## Each track: tempo, how the band plays ("walk", "pedal", "sparse") and its sections in order,
## each [bars, melody]. A section that repeats is synthesised once.
const TRACKS := {
	"title": {"bpm": 76.0, "style": "sparse", "lead": "vibe", "sections": [[TITLE_BARS, TITLE_MELODY]]},
	"lounge": {"bpm": 92.0, "style": "walk", "lead": "vibe", "sections": [[LOUNGE_BARS, LOUNGE_MELODY],
		[LOUNGE_BARS, LOUNGE_MELODY_2], [LOUNGE_B_BARS, LOUNGE_B_MELODY], [LOUNGE_BARS, LOUNGE_MELODY]]},
	"act2": {"bpm": 84.0, "style": "walk", "lead": "trumpet", "sections": [[ACT2_BARS, ACT2_MELODY],
		[ACT2_BARS, ACT2_MELODY], [ACT2_B_BARS, ACT2_B_MELODY], [ACT2_BARS, ACT2_MELODY]]},
	"enforcer": {"bpm": 112.0, "style": "pedal", "lead": "vibe", "sections": [[ENFORCER_BARS, ENFORCER_MELODY]]},
	"victory": {"bpm": 124.0, "style": "walk", "lead": "horn", "sections": [[VICTORY_BARS, VICTORY_MELODY]]},
}


static func load_track(track: String) -> AudioStream:
	var st := load_file(track)
	return st if st != null else synth(track)


## A recorded tune in res://audio, if there is one (null otherwise).
static func load_file(track: String) -> AudioStream:
	for ext in ["ogg", "wav"]:
		var path := "res://audio/music_%s.%s" % [track, ext]
		if ResourceLoader.exists(path):
			var st = load(path)
			if st is AudioStreamOggVorbis:
				st.loop = true
			return st
	return null


static func _hz(midi: float) -> float:
	return 440.0 * pow(2.0, (midi - 69.0) / 12.0)


static func _spec(track: String) -> Dictionary:
	return TRACKS.get(track, TRACKS.lounge)


## Every bar of a track in play order.
static func all_bars(track: String) -> Array:
	var out := []
	for sec in _spec(track).sections:
		out.append_array(sec[0])
	return out


## The loop's length in seconds: bars x 4 beats.
static func length_of(track: String) -> float:
	return all_bars(track).size() * 4 * 60.0 / float(_spec(track).bpm)


## Synthesis comes as a job: a list of small steps (a bar of one voice, a slice of the mix), so
## Sfx can spread a long tune over many frames without a hitch; synth() just runs them all.
## A job is {"steps": [Callable...], "out": [stream]}: out[0] is set by the last step.
static func synth(track: String) -> AudioStreamWAV:
	var j := job(track)
	for st in j.steps:
		st.call()
	return j.out[0]


static func job(track: String) -> Dictionary:
	if track.ends_with("_tension"):
		return _tension_job(track.trim_suffix("_tension"))
	var parts: Array = ["bass", "comp", "drums", "lead"]
	if "@" in track:   # one stem: only its parts
		parts = STEMS.get(track.get_slice("@", 1), parts)
		track = track.get_slice("@", 0)
	var spec := _spec(track)
	var beat := 60.0 / float(spec.bpm)
	var secs: Array = spec.sections
	var total := 0
	for sec in secs:
		total += sec[0].size()
	var n := int(total * 4 * beat * RATE)
	var s := PackedFloat32Array()
	s.resize(n)
	var steps: Array = []
	# Each distinct section is played once into its own buffer (with a tail for notes that ring
	# on), then laid down wherever it falls; the last tail wraps to the top so the loop is seamless.
	var cache := {}
	var bar_at := 0
	for i in range(secs.size()):
		var bars: Array = secs[i][0]
		var melody: Array = secs[i][1]
		var nxt: int = secs[(i + 1) % secs.size()][0][0][0]
		var key := "%d:%d:%d" % [bars.hash(), melody.hash(), nxt]
		if not cache.has(key):
			var buf := PackedFloat32Array()
			buf.resize(int((bars.size() * 4 + 3) * beat * RATE))
			cache[key] = buf
			for bi in range(bars.size()):
				for part in parts:
					steps.append(_bar.bind(spec, beat, bars, melody, nxt, buf, bi, part))
		steps.append_array(_lay_steps(s, cache[key], int(bar_at * 4 * beat * RATE)))
		bar_at += bars.size()
	var out := [null]
	steps.append_array(_finish_steps(s, out))
	return {"steps": steps, "out": out}


## Add `buf` into `s` from `off` (wrapping round the end), a slice per step.
static func _lay_steps(s: PackedFloat32Array, buf: PackedFloat32Array, off: int) -> Array:
	var out := []
	for j0 in range(0, buf.size(), CHUNK):
		out.append(func():
			var n := s.size()
			for j in range(j0, mini(j0 + CHUNK, buf.size())):
				s[(off + j) % n] += buf[j])
	return out


## The tension layer: a heartbeat kick and a ticking clock, in time with `base` and the same
## length, so it can be faded in on top while the table gets tight.
static func synth_tension(base: String) -> AudioStreamWAV:
	return synth(base + "_tension")


static func _tension_job(base: String) -> Dictionary:
	var beat := 60.0 / float(_spec(base).bpm)
	var bars := all_bars(base)
	var n := int(bars.size() * 4 * beat * RATE)
	var s := PackedFloat32Array()
	s.resize(n)
	var steps: Array = []
	for q0 in range(0, bars.size() * 4, 4):
		steps.append(func():
			for q in range(q0, q0 + 4):
				var t0 := q * beat
				# Heartbeat: a low double thump on every beat.
				_pluck(s, t0, 0.18, 55.0, 0.5, 14.0)
				_pluck(s, t0 + 0.16, 0.14, 52.0, 0.32, 16.0)
				# Clock: a dry tick on every eighth.
				for k in range(2):
					_vibe(s, t0 + k * beat / 2.0, 0.04, 2600.0 if k == 0 else 2100.0, 0.05)
				# A rising pedal note across each bar, for unease.
				if q % 4 == 0:
					var root: int = bars[(q / 4) % bars.size()][0]
					_pad(s, t0, beat * 4.0, _hz(root + 13), 0.035))
	var out := [null]
	steps.append_array(_finish_steps(s, out))
	return {"steps": steps, "out": out}


const CHUNK := 16384   ## samples per mixing step


## One bar of one voice of a section: `bars` of the band with `melody` on top; `next_root` is
## the first root after the section (the walking bass leads into it).
static func _bar(spec: Dictionary, beat: float, bars: Array, melody: Array, next_root: int, s: PackedFloat32Array, b: int, part: String) -> void:
	var style: String = spec.style
	var swing := beat * (2.0 / 3.0)   # the "and" of a swung beat
	var root: int = bars[b][0]
	var iv: Array = bars[b][1]
	var t0 := b * 4 * beat
	match part:
		"bass":   # walking quarter notes, a pulsing pedal (enforcer) or roots on 1 and 3 (title)
			var nxt: int = (bars[b + 1][0] if b + 1 < bars.size() else next_root) - 12
			for q in range(4):
				var note: int = root - 12
				if style == "sparse":
					if q % 2 == 0:
						_pluck(s, t0 + q * beat, beat * 1.8, _hz(note + (0 if q == 0 else iv[2])), 0.26, 1.5)
					continue
				if style == "walk":
					note = root - 12 + [0, iv[1], iv[2], iv[2] + 2 if q == 3 else iv[1]][q]
					if q == 3:
						note = nxt + (1 if nxt < root - 12 else -1)  # chromatic approach to the next root
				_pluck(s, t0 + q * beat, beat * 0.9, _hz(note), 0.32, 2.0)
				if style == "pedal":
					_pluck(s, t0 + q * beat + swing, beat * 0.3, _hz(note), 0.2, 4.0)
		"comp":   # soft stabs on 2 and the "and" of 3 (walk), long pads (pedal, sparse)
			var hits := [[beat, beat * 0.45], [2 * beat + swing, beat * 0.5]] if style == "walk" else [[0.0, beat * 3.8]]
			for h in hits:
				for k in iv:
					_pad(s, t0 + h[0], h[1], _hz(root + 12 + k), 0.05 if style == "walk" else 0.04)
		"drums":   # brushes on 2 and 4, a ride on every swung "and"; the title only taps the ride
			for q in range(4):
				if style == "sparse":
					if q % 2 == 1:
						_hiss(s, t0 + q * beat + swing, 0.04, 0.025, b * 4 + q + 99)
					continue
				if q % 2 == 1:
					_hiss(s, t0 + q * beat, 0.12, 0.10, b * 4 + q)
				_hiss(s, t0 + q * beat + swing, 0.05, 0.04, b * 4 + q + 99)
		"lead":   # a soft vibraphone, a muted trumpet, or vibe and horn
			for q in range(4):
				var m: int = melody[(b * 4 + q) % melody.size()]
				if m <= 0:
					continue
				match str(spec.lead):
					"trumpet":
						_pad(s, t0 + q * beat, beat * 1.1, _hz(m), 0.075)
						_vibe(s, t0 + q * beat, beat * 0.6, _hz(m + 12), 0.025)
					"horn":
						_vibe(s, t0 + q * beat, beat * 1.4, _hz(m), 0.10)
						_pad(s, t0 + q * beat, beat * 0.9, _hz(m - 12), 0.06)
					_:
						_vibe(s, t0 + q * beat, beat * (2.2 if style == "sparse" else 1.4), _hz(m), 0.10)


## Soft-clip, fade the loop seam and pack into a looping 16-bit WAV, a slice per step.
static func _finish_steps(s: PackedFloat32Array, out: Array) -> Array:
	var steps := []
	var data := PackedByteArray()
	steps.append(func(): data.resize(s.size() * 2))
	for i0 in range(0, s.size(), CHUNK):
		steps.append(func():
			for i in range(i0, mini(i0 + CHUNK, s.size())):
				data.encode_s16(i * 2, int(clampf(tanh(s[i] * 1.2) * 0.8 * _seam(i, s.size()), -1.0, 1.0) * 30000.0)))
	steps.append(func():
		var w := AudioStreamWAV.new()
		w.format = AudioStreamWAV.FORMAT_16_BITS
		w.mix_rate = RATE
		w.stereo = false
		w.data = data
		w.loop_mode = AudioStreamWAV.LOOP_FORWARD
		w.loop_begin = 0
		w.loop_end = s.size()
		out[0] = w)
	return steps


## A 20 ms fade in and out at the loop seam.
static func _seam(i: int, n: int) -> float:
	var fade := int(0.02 * RATE)
	return minf(1.0, minf(float(i) / fade, float(n - 1 - i) / fade))


## A plucked upright-bass-ish tone: sine with a little second harmonic and a fast decay.
static func _pluck(s: PackedFloat32Array, start: float, dur: float, f: float, amp: float, decay: float) -> void:
	var i0 := int(start * RATE)
	var m := mini(int(dur * RATE), s.size() - i0)
	var ph := 0.0
	for i in range(m):
		ph += f / RATE
		var env := exp(-decay * float(i) / RATE) * minf(1.0, i / 30.0)
		s[i0 + i] += (sin(ph * TAU) + 0.3 * sin(ph * TAU * 2.0)) * amp * env


## A soft electric-piano chord voice.
static func _pad(s: PackedFloat32Array, start: float, dur: float, f: float, amp: float) -> void:
	var i0 := int(start * RATE)
	var m := mini(int(dur * RATE), s.size() - i0)
	var ph := 0.0
	for i in range(m):
		ph += f / RATE
		var k := float(i) / m
		var env := minf(1.0, i / 120.0) * (1.0 - k) * (1.0 - k * 0.5)
		s[i0 + i] += (sin(ph * TAU) + 0.25 * sin(ph * TAU * 3.0)) * amp * env


## Vibraphone: a pure tone with a shimmering octave and tremolo.
static func _vibe(s: PackedFloat32Array, start: float, dur: float, f: float, amp: float) -> void:
	var i0 := int(start * RATE)
	var m := mini(int(dur * RATE), s.size() - i0)
	var ph := 0.0
	for i in range(m):
		ph += f / RATE
		var t := float(i) / RATE
		var env := exp(-2.2 * t) * minf(1.0, i / 20.0) * (0.85 + 0.15 * sin(t * TAU * 5.5))
		s[i0 + i] += (sin(ph * TAU) + 0.2 * sin(ph * TAU * 4.0)) * amp * env


## Brushed snare / ride: filtered noise bursts.
static func _hiss(s: PackedFloat32Array, start: float, dur: float, amp: float, seed_in: int) -> void:
	var i0 := int(start * RATE)
	var m := mini(int(dur * RATE), s.size() - i0)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_in * 7919 + 13
	var prev := 0.0
	for i in range(m):
		var v := rng.randf_range(-1.0, 1.0)
		var hp := v - prev  # crude high-pass so it sounds like brushes, not rumble
		prev = v
		s[i0 + i] += hp * amp * pow(1.0 - float(i) / m, 2.0)
