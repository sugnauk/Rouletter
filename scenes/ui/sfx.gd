extends Node
## Autoload "Sfx": named sound cues. A file at res://audio/<cue>.wav or .ogg wins if present;
## otherwise the cue is synthesised in code as a retro chip-tune sound, so the game always has audio.
## play(cue, pitch): pitch lets the scoring count rise note by note.

const RATE := 22050
const VOICES := 4

var _streams: Dictionary = {}
var _pools: Dictionary = {}
var _next: Dictionary = {}
var muted := false
var sfx_volume := 1.0           ## 0..1, from Options
var music_volume := 0.6         ## 0..1, from Options
var music: AudioStreamPlayer
var tension_player: AudioStreamPlayer
var tension := 0.0            ## 0..1 target for the tension layer (set by the table)
var _tension_now := 0.0
var _duck := 1.0               ## the band's level while a big moment holds its breath (0..1)
var _duck_to := 1.0
var _duck_hold := 0.0
var _tracks: Dictionary = {}
var current_track := ""
var _jobs: Array = []          ## music being synthesised a slice at a time: [{name, job, i}]
var layers: Array = []         ## a stemmed tune's drums, bass and lead players (music plays its base)
var build := 3                 ## how many of those layers the band plays (the table sets it; 3 off the table)
var _layer_now := [1.0, 1.0, 1.0]
var _playing := ""             ## the tune the players hold

var material := "wood"          ## what the wheel is made of (main sets it from the wheel finish)
## How the ball sounds on each material: the fret click's pitch, wave and length, its rattle
## (noise) and ring, and the pitch of the drop into a pocket. Wood is the original sound.
const MATERIALS := {
	"wood": {"f": 3100.0, "wave": "square", "len": 0.012, "noise": 0.4, "ring": 0.0, "drop": 2600.0},
	"ebony": {"f": 3700.0, "wave": "square", "len": 0.009, "noise": 0.3, "ring": 0.0, "drop": 3100.0},
	"bone": {"f": 2300.0, "wave": "square", "len": 0.008, "noise": 0.5, "ring": 0.0, "drop": 1900.0},
	"stone": {"f": 2800.0, "wave": "sine", "len": 0.02, "noise": 0.32, "ring": 0.04, "drop": 2300.0},
	"brass": {"f": 4300.0, "wave": "sine", "len": 0.03, "noise": 0.18, "ring": 0.09, "drop": 3500.0},
	"steel": {"f": 5300.0, "wave": "sine", "len": 0.045, "noise": 0.14, "ring": 0.12, "drop": 4400.0},
}

const JOB_BUDGET_MS := 5        ## per frame for music synthesis, so nothing ever hitches

const Music := preload("res://scenes/ui/music.gd")
const SFX_DB := -8.0
const MUSIC_DB := -10.0


func _ready() -> void:
	music = AudioStreamPlayer.new()
	music.volume_db = MUSIC_DB
	add_child(music)
	tension_player = AudioStreamPlayer.new()
	tension_player.volume_db = -80.0
	add_child(tension_player)
	for i in 3:
		var lp := AudioStreamPlayer.new()
		lp.volume_db = MUSIC_DB
		add_child(lp)
		layers.append(lp)


## The band builds with the table: 0 is the chords alone, then drums, bass and the lead come in
## (3, the whole band, everywhere off the table). Each layer fades in or out over a second or so.
func set_build(n: int) -> void:
	build = clampi(n, 0, 3)


## How many layers a table wants: drums from a fifth of the payment, bass from a half, the lead
## from 80%; `cold` (the last spin missed) drops the band back to the chords until the next win.
static func build_for(take: float, target: float, cold: bool) -> int:
	if cold:
		return 0
	var k: float = take / maxf(1.0, target)
	return 3 if k >= 0.8 else (2 if k >= 0.5 else (1 if k >= 0.2 else 0))


## How tight the table is (0 calm .. 1 last ball / payment within reach). Fades smoothly.
func set_tension(level: float) -> void:
	tension = clampf(level, 0.0, 1.0)


## Hold the band down to `level` for `secs` (the tension layer's heartbeat carries on), then
## bring it back. A big moment's held breath.
func duck(level: float, secs: float) -> void:
	_duck_to = clampf(level, 0.0, 1.0)
	_duck_hold = secs


func _process(delta: float) -> void:
	_run_jobs()
	_duck_hold = maxf(0.0, _duck_hold - delta)
	var want: float = _duck_to if _duck_hold > 0.0 else 1.0
	var moved := false
	if not is_equal_approx(_duck, want):
		_duck = move_toward(_duck, want, delta * (6.0 if want < _duck else 1.5))
		moved = true
	for i in 3:
		var lw: float = 1.0 if i < build else 0.0
		if not is_equal_approx(_layer_now[i], lw):
			_layer_now[i] = move_toward(_layer_now[i], lw, delta * (0.5 if lw > _layer_now[i] else 0.9))
			moved = true
	if moved:
		_apply_music_volume()
	if tension_player == null or tension_player.stream == null:
		return
	_tension_now = move_toward(_tension_now, tension, delta * 0.8)
	var lin := _tension_now * music_volume
	tension_player.volume_db = MUSIC_DB + linear_to_db(maxf(0.0001, lin)) if lin > 0.001 else -80.0


## Switch the background loop (see Music.TRACKS). A tune that isn't ready yet is synthesised
## first (a slice a frame, this one ahead of the rest); the band comes in once it is.
func play_music(track: String) -> void:
	if track == current_track or music == null:
		return
	current_track = track
	if not is_ready(track):
		preload_track(track, true)
		return   # _run_jobs starts it when it's ready
	_start(track)


## The streams a tune needs: its stems (or the whole tune) and its tension layer.
static func parts_of(track: String) -> Array:
	var out := []
	if Music.stemmed(track):
		for st in Music.STEM_ORDER:
			out.append(track + "@" + st)
	else:
		out.append(track)
	out.append(track + "_tension")
	return out


func is_ready(track: String) -> bool:
	return parts_of(track).all(func(n): return _tracks.has(n))


func _start(track: String) -> void:
	var names := parts_of(track)
	_playing = track
	music.stream = _tracks[names[0]]
	for i in 3:
		layers[i].stop()
		layers[i].stream = _tracks[names[i + 1]] if names.size() == 5 else null
	tension_player.stream = _tracks[track + "_tension"]
	music.stop()
	tension_player.stop()
	_apply_music_volume()
	if music_volume > 0.0:
		_play_all()


## Start every player together so the layers stay in time.
func _play_all() -> void:
	music.play()
	for lp in layers:
		if lp.stream != null:
			lp.play()
	tension_player.play()


## Get a tune ready ahead of time so switching to it later is instant. A file in res://audio
## loads at once; a synthesised tune joins the queue (`urgent`: at the front, base first).
func preload_track(track: String, urgent: bool = false) -> void:
	var names := parts_of(track)
	if urgent:
		names.reverse()   # each goes to the front, so the last pushed (the base) runs first
	for name in names:
		if _tracks.has(name):
			continue
		var queued := -1
		for i in range(_jobs.size()):
			if _jobs[i].name == name:
				queued = i
		if queued >= 0:
			if urgent:
				_jobs.push_front(_jobs.pop_at(queued))
			continue
		if name == track:
			var st: AudioStream = Music.load_file(name)
			if st != null:
				_tracks[name] = st
				continue
		var entry := {"name": name, "job": Music.job(name), "i": 0}
		if urgent:
			_jobs.push_front(entry)
		else:
			_jobs.append(entry)


## Run queued synthesis steps until this frame's budget is spent.
func _run_jobs() -> void:
	var t0 := Time.get_ticks_msec()
	while not _jobs.is_empty() and Time.get_ticks_msec() - t0 < JOB_BUDGET_MS:
		var e: Dictionary = _jobs[0]
		var steps: Array = e.job.steps
		steps[e.i].call()
		e.i += 1
		if e.i >= steps.size():
			_tracks[e.name] = e.job.out[0]
			_jobs.pop_front()
			if _playing != current_track and current_track != "" and is_ready(current_track):
				_start(current_track)


## Every synthesised tune ready (tests and tools): run the queue to the end.
func finish_jobs() -> void:
	while not _jobs.is_empty():
		var e: Dictionary = _jobs.pop_front()
		for st in e.job.steps:
			st.call()
		_tracks[e.name] = e.job.out[0]
	if current_track != "" and _playing != current_track and is_ready(current_track):
		_start(current_track)


func set_volumes(music_v: float, sfx_v: float) -> void:
	music_volume = clampf(music_v, 0.0, 1.0)
	sfx_volume = clampf(sfx_v, 0.0, 1.0)
	_apply_music_volume()
	for pool in _pools.values():
		for p in pool:
			p.volume_db = SFX_DB + linear_to_db(maxf(0.0001, sfx_volume))


func _apply_music_volume() -> void:
	if music == null:
		return
	music.volume_db = MUSIC_DB + linear_to_db(maxf(0.0001, music_volume * _duck))
	for i in layers.size():
		var lin: float = music_volume * _duck * _layer_now[i]
		layers[i].volume_db = MUSIC_DB + linear_to_db(maxf(0.0001, lin)) if lin > 0.001 else -80.0
	if music_volume <= 0.0:
		music.stop()
		for lp in layers:
			lp.stop()
		tension_player.stop()
	elif not music.playing and music.stream != null:
		_play_all()


## A wheel sound (the ball on a fret, dropping into a pocket) in the wheel's material.
func wheel(cue: String, pitch: float = 1.0) -> void:
	play(cue if material == "wood" or not MATERIALS.has(material) else "%s@%s" % [cue, material], pitch)


func play(cue: String, pitch: float = 1.0) -> void:
	if muted or sfx_volume <= 0.0:
		return
	if not _pools.has(cue):
		var stream := _load_or_synth(cue)
		var pool := []
		if stream != null:
			for i in range(VOICES):
				var p := AudioStreamPlayer.new()
				p.stream = stream
				p.volume_db = SFX_DB + linear_to_db(maxf(0.0001, sfx_volume))
				add_child(p)
				pool.append(p)
		_pools[cue] = pool
		_next[cue] = 0
	var pool: Array = _pools[cue]
	if pool.is_empty():
		return
	var p: AudioStreamPlayer = pool[_next[cue]]
	_next[cue] = (_next[cue] + 1) % pool.size()
	p.pitch_scale = clampf(pitch, 0.25, 4.0)
	p.play()


## The dealer's voice: recorded lines only, from res://audio/voice/<line>.ogg (or .wav). There is
## no synthesised stand-in, so a missing line is simply silent (docs/voice_lines.md lists them).
## Options > Dealer voice turns them off.
var voice_on := true
var _voice_player: AudioStreamPlayer
var _voice_cache := {}


static func voice_path(line: String) -> String:
	for ext in ["ogg", "wav"]:
		var path := "res://audio/voice/%s.%s" % [line, ext]
		if ResourceLoader.exists(path):
			return path
	return ""


## Say one of the dealer's lines (one at a time: a new line cuts the last off). True if it played.
func voice(line: String) -> bool:
	if muted or sfx_volume <= 0.0 or not voice_on:
		return false
	if not _voice_cache.has(line):
		var path := voice_path(line)
		_voice_cache[line] = load(path) if path != "" else null
	var stream = _voice_cache[line]
	if stream == null:
		return false
	if _voice_player == null:
		_voice_player = AudioStreamPlayer.new()
		add_child(_voice_player)
	_voice_player.stream = stream
	_voice_player.volume_db = SFX_DB + linear_to_db(maxf(0.0001, sfx_volume))
	_voice_player.play()
	return true


func _load_or_synth(cue: String) -> AudioStream:
	for ext in ["wav", "ogg"]:
		var path := "res://audio/%s.%s" % [cue, ext]
		if ResourceLoader.exists(path):
			return load(path)
	return synth(cue)


## --- Synthesis ------------------------------------------------------------------------

static func synth(cue: String) -> AudioStreamWAV:
	var s := []
	if cue.begins_with("enforcer:"):
		_enforcer_sting(s, cue.substr(9))
		return _to_wav(s)
	if "@" in cue:   # a wheel sound in a material: "tick@steel", "ball_drop@bone"
		var m: Dictionary = MATERIALS.get(cue.get_slice("@", 1), {})
		if m.is_empty():
			return null
		match cue.get_slice("@", 0):
			"tick":
				_noise(s, 0.0, 0.006, m.noise)
				_tone(s, 0.0, m.len, m.f, 0.18, m.wave)
				if m.ring > 0.0:   # metal and stone ring on after the click
					_tone(s, 0.0, 0.09, m.f * 1.5, m.ring, "sine")
			"ball_drop":
				for i in range(3):
					_noise(s, i * 0.07, 0.02, (0.45 - i * 0.1) * m.noise / 0.4)
					_tone(s, i * 0.07, 0.03 + m.ring * 0.6, m.drop - i * 300.0, 0.2, "sine")
			_:
				return null
		return _to_wav(s)
	match cue:
		"click":
			_tone(s, 0.0, 0.03, 1400.0, 0.25, "square")
		"chip_place":
			_noise(s, 0.0, 0.02, 0.5)
			_tone(s, 0.0, 0.05, 2400.0, 0.3, "sine")
			_tone(s, 0.02, 0.05, 1800.0, 0.2, "sine")
		"chip_remove":
			_noise(s, 0.0, 0.02, 0.35)
			_tone(s, 0.0, 0.05, 1300.0, 0.25, "sine")
		"spin":
			# The ball ticking over the frets, slowing down.
			var tt := 0.0
			var gap := 0.03
			while tt < 1.8:
				_noise(s, tt, 0.008, 0.35)
				_tone(s, tt, 0.012, 3200.0, 0.15, "square")
				tt += gap
				gap *= 1.045
		"ball_drop":
			for i in range(3):
				_noise(s, i * 0.07, 0.02, 0.45 - i * 0.1)
				_tone(s, i * 0.07, 0.03, 2600.0 - i * 300.0, 0.2, "sine")
		"win":
			_tone(s, 0.0, 0.25, 1318.5, 0.35, "sine")
			_tone(s, 0.03, 0.3, 1975.5, 0.25, "sine")
		"big_win":
			var notes := [523.3, 659.3, 784.0, 1046.5, 1318.5]
			for i in range(notes.size()):
				_tone(s, i * 0.07, 0.3, notes[i], 0.28, "square")
		"mult":
			_tone(s, 0.0, 0.12, 440.0, 0.3, "square")
			_tone(s, 0.0, 0.12, 880.0, 0.2, "square")
			_noise(s, 0.0, 0.05, 0.3)
		"lose":
			_tone(s, 0.0, 0.14, 180.0, 0.35, "square", 120.0)
		"cash":
			_tone(s, 0.0, 0.1, 2093.0, 0.3, "sine")
			_tone(s, 0.06, 0.18, 2637.0, 0.3, "sine")
		"buy":
			_noise(s, 0.0, 0.05, 0.4)
			_tone(s, 0.04, 0.12, 1568.0, 0.3, "square")
			_tone(s, 0.1, 0.25, 2093.0, 0.3, "sine")
		"clear":
			var fan := [523.3, 659.3, 784.0, 659.3, 784.0, 1046.5]
			for i in range(fan.size()):
				_tone(s, i * 0.09, 0.22 if i < fan.size() - 1 else 0.6, fan[i], 0.3, "square")
		"jackpot":
			# A rising run, a held chord and a shower of high sparkles.
			var run := [523.3, 659.3, 784.0, 1046.5, 1318.5, 1568.0, 2093.0]
			for i in range(run.size()):
				_tone(s, i * 0.05, 0.25, run[i], 0.24, "square")
			for f in [1046.5, 1318.5, 1568.0]:
				_tone(s, 0.4, 0.9, f, 0.18, "square")
			for i in range(10):
				_tone(s, 0.45 + i * 0.07, 0.08, 2600.0 + (i % 3) * 400.0, 0.12, "sine")
		"stack":
			# Two chips clacking together, then a rising chirp: a level-up.
			_noise(s, 0.0, 0.02, 0.5)
			_tone(s, 0.0, 0.05, 2400.0, 0.3, "sine")
			_noise(s, 0.06, 0.02, 0.45)
			_tone(s, 0.06, 0.05, 2600.0, 0.3, "sine")
			_tone(s, 0.12, 0.18, 1046.5, 0.25, "square", 1568.0)
		"refund":
			# Chips sliding back to the stack.
			_noise(s, 0.0, 0.08, 0.25)
			_tone(s, 0.0, 0.12, 1600.0, 0.2, "sine", 1000.0)
		"clear_all":
			# A sweep of chips off the felt.
			for i in range(5):
				_noise(s, i * 0.025, 0.03, 0.35 - i * 0.05)
			_tone(s, 0.0, 0.25, 1800.0, 0.18, "sine", 700.0)
		"roll_hold":
			# The band holds its breath as the ball slows: a soft open chord that swells in.
			for f in [146.8, 220.0, 293.7, 440.0]:
				_swell(s, 0.0, 1.6, f, 0.07)
		"land_hit":
			# The ball drops into a winner: the band hits a bright chord, a cymbal behind it.
			for f in [293.7, 370.0, 440.0, 587.3]:
				_tone(s, 0.0, 0.55, f, 0.12, "sine")
			_tone(s, 0.0, 0.3, 73.4, 0.3, "sine", 70.0)
			_noise(s, 0.0, 0.35, 0.12)
		"land_miss":
			# A miss: the held chord falls away to a low, muted note.
			_tone(s, 0.0, 0.4, 110.0, 0.18, "sine", 98.0)
			_tone(s, 0.0, 0.3, 164.8, 0.08, "sine", 155.6)
		"undo":
			_tone(s, 0.0, 0.06, 1200.0, 0.22, "square")
			_tone(s, 0.05, 0.08, 900.0, 0.18, "square")
		"sting":
			# A brassy two-chord stab for exceptional moments.
			for f in [523.3, 659.3, 784.0]:
				_tone(s, 0.0, 0.18, f, 0.2, "square")
			for f in [698.5, 880.0, 1046.5, 1396.9]:
				_tone(s, 0.16, 0.7, f, 0.18, "square")
			_noise(s, 0.16, 0.12, 0.25)
		"thunk":
			# A soft body-blow, felt more than heard (phones that can't vibrate).
			_tone(s, 0.0, 0.09, 70.0, 0.55, "sine", 45.0)
			_noise(s, 0.0, 0.015, 0.15)
		"drumroll":
			# A snare roll that swells, for the wobbling wheel.
			for i in range(26):
				_noise(s, i * 0.035, 0.03, 0.12 + 0.3 * i / 26.0)
			_tone(s, 0.9, 0.25, 98.0, 0.3, "sine")
		"rare":
			# A glint: two quick high bells.
			_tone(s, 0.0, 0.25, 1760.0, 0.18, "sine")
			_tone(s, 0.07, 0.35, 2637.0, 0.14, "sine")
		"legendary":
			# A shimmering rising arpeggio over a low swell.
			_tone(s, 0.0, 0.9, 261.6, 0.12, "sine")
			var arp := [1046.5, 1318.5, 1568.0, 2093.0, 2637.0, 3136.0]
			for i in range(arp.size()):
				_tone(s, i * 0.05, 0.5, arp[i], 0.14, "sine")
			_noise(s, 0.25, 0.4, 0.06)
		"mythic":
			# Deeper than legendary: a low chord swelling under a glittering run up and back down.
			_tone(s, 0.0, 1.3, 130.8, 0.14, "sine")
			_tone(s, 0.0, 1.3, 196.0, 0.1, "sine")
			var run := [1046.5, 1318.5, 1568.0, 2093.0, 2637.0, 3136.0, 4186.0, 3136.0, 2637.0]
			for i in range(run.size()):
				_tone(s, 0.08 + i * 0.06, 0.55, run[i], 0.12, "sine")
			_noise(s, 0.4, 0.6, 0.07)
		"feat":
			# A bright two-bell chime.
			_tone(s, 0.0, 0.5, 1568.0, 0.3, "sine")
			_tone(s, 0.0, 0.5, 3136.0, 0.1, "sine")
			_tone(s, 0.12, 0.7, 2093.0, 0.3, "sine")
			_tone(s, 0.12, 0.7, 4186.0, 0.08, "sine")
		"near":
			# So close: a falling slide.
			_tone(s, 0.0, 0.35, 660.0, 0.28, "square", 330.0)
		"unlock":
			var up := [392.0, 523.3, 659.3, 784.0, 1046.5]
			for i in range(up.size()):
				_tone(s, i * 0.06, 0.2 if i < up.size() - 1 else 0.7, up[i], 0.28, "square")
			_noise(s, 0.3, 0.2, 0.2)
		"tick":
			# The ball clicking over one fret.
			_noise(s, 0.0, 0.006, 0.4)
			_tone(s, 0.0, 0.012, 3100.0, 0.18, "square")
		"heartbeat":
			_tone(s, 0.0, 0.14, 62.0, 0.7, "sine", 42.0)
			_tone(s, 0.17, 0.12, 56.0, 0.5, "sine", 40.0)
		"bell":
			# The cage bell: the payment is in.
			_tone(s, 0.0, 1.1, 1760.0, 0.28, "sine")
			_tone(s, 0.0, 0.8, 3520.0, 0.08, "sine")
			_tone(s, 0.0, 1.3, 880.0, 0.14, "sine")
			_tone(s, 0.0, 0.6, 2637.0, 0.06, "sine")
		"ooh":
			# The table leans in: a crowd's rising "ooh" that falls away.
			for i in range(7):
				var f0: float = 230.0 + i * 41.0
				_tone(s, i * 0.012, 0.75, f0, 0.07, "sine", f0 * 1.18)
				_tone(s, 0.35 + i * 0.012, 0.5, f0 * 1.18, 0.05, "sine", f0 * 0.9)
			_noise(s, 0.0, 0.6, 0.04)
		"cheer":
			# The rail goes up: voices rising over a wash of applause.
			for i in range(9):
				var f1: float = 260.0 + i * 57.0
				_tone(s, i * 0.02, 0.9, f1, 0.05, "sine", f1 * 1.35)
			for i in range(18):
				_noise(s, 0.05 + i * 0.055 + (i % 3) * 0.012, 0.03, 0.22)
			_noise(s, 0.0, 1.2, 0.08)
		"groan":
			for i in range(6):
				var f2: float = 250.0 + i * 33.0
				_tone(s, i * 0.015, 0.9, f2, 0.07, "sine", f2 * 0.68)
			_noise(s, 0.0, 0.7, 0.04)
		"drawer":
			# The till drawer sliding out, then its bell.
			_noise(s, 0.0, 0.16, 0.18)
			_tone(s, 0.0, 0.16, 300.0, 0.1, "square", 180.0)
			_noise(s, 0.16, 0.02, 0.5)
		"whoosh":
			_noise(s, 0.0, 0.25, 0.22)
			_tone(s, 0.0, 0.25, 500.0, 0.05, "sine", 1400.0)
		"bust":
			var down := [392.0, 349.2, 311.1, 233.1]
			for i in range(down.size()):
				_tone(s, i * 0.16, 0.3 if i < 3 else 0.7, down[i], 0.3, "square")
		_:
			return null
	return _to_wav(s)


## Every Enforcer gets their own short motif, worked out from their name: a low stab, then
## four notes from a dark scale (minor, phrygian or diminished, also picked by the name).
static func _enforcer_sting(s: Array, who: String) -> void:
	var h: int = absi(who.hash())
	var scales := [[0, 2, 3, 5, 7, 8, 10], [0, 1, 3, 5, 7, 8, 10], [0, 2, 3, 5, 6, 8, 9, 11]]
	var sc: Array = scales[h % scales.size()]
	var root: float = 110.0 * pow(2.0, float((h / 7) % 5) / 12.0)
	var wave := "square"
	# The stab: root + fifth + minor third, low, with a hit of noise.
	for iv in [0, 3, 7]:
		_tone(s, 0.0, 0.32, root * pow(2.0, iv / 12.0), 0.16, wave)
	_noise(s, 0.0, 0.1, 0.35)
	var t := 0.34
	for i in range(4):
		var step: int = sc[(h / int(pow(3, i + 1))) % sc.size()]
		var f: float = root * 2.0 * pow(2.0, step / 12.0)
		var dur: float = [0.12, 0.18, 0.12, 0.45][i]
		_tone(s, t, dur, f, 0.22, "square")
		_tone(s, t, dur, f * 0.5, 0.08, "sine")
		t += dur + 0.02
	_tone(s, t - 0.47, 0.6, root, 0.12, "sine", root * 0.94)


static func _ensure(s: Array, n: int) -> void:
	while s.size() < n:
		s.append(0.0)


static func _tone(s: Array, start: float, dur: float, freq: float, amp: float, wave: String, end_freq: float = -1.0) -> void:
	var i0 := int(start * RATE)
	var n := int(dur * RATE)
	_ensure(s, i0 + n)
	var phase := 0.0
	for i in range(n):
		var k := float(i) / n
		var f := freq if end_freq < 0.0 else lerpf(freq, end_freq, k)
		phase += f / RATE
		var v := sin(phase * TAU) if wave == "sine" else (1.0 if fmod(phase, 1.0) < 0.5 else -1.0) * 0.6
		var env := minf(1.0, i / 60.0) * pow(1.0 - k, 2.0)
		s[i0 + i] += v * amp * env


## A sine that swells in over most of its length and lets go at the end (a held pad chord).
static func _swell(s: Array, start: float, dur: float, freq: float, amp: float) -> void:
	var i0 := int(start * RATE)
	var n := int(dur * RATE)
	_ensure(s, i0 + n)
	for i in range(n):
		var k := float(i) / n
		var env := smoothstep(0.0, 0.75, k) * (1.0 - smoothstep(0.85, 1.0, k))
		var v := sin(TAU * freq * i / RATE) + 0.25 * sin(TAU * freq * 2.0 * i / RATE)
		s[i0 + i] += v * amp * env


static func _noise(s: Array, start: float, dur: float, amp: float) -> void:
	var i0 := int(start * RATE)
	var n := int(dur * RATE)
	_ensure(s, i0 + n)
	var rng := RandomNumberGenerator.new()
	rng.seed = int(start * 1000) + 17
	for i in range(n):
		s[i0 + i] += rng.randf_range(-1.0, 1.0) * amp * pow(1.0 - float(i) / n, 3.0)


static func _to_wav(s: Array) -> AudioStreamWAV:
	var data := PackedByteArray()
	data.resize(s.size() * 2)
	for i in range(s.size()):
		data.encode_s16(i * 2, int(clampf(s[i], -1.0, 1.0) * 32000.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = RATE
	w.stereo = false
	w.data = data
	return w

