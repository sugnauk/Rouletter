extends Control
## The highlight reel: Uncle Wei shows off five late-game builds (core/showcase.gd), one after
## another. Each felt comes up, the ball drops on its pocket and the spin's real score races up
## through the callouts into the millions, so a new player gets a taste of where runs go. Auntie
## Mei names each build and why it works. The guided run ends on picking a build to aim for.
## play(guided, done(aim)): aim is a core/builds.gd id, or "" for none.

const P := preload("res://scenes/ui/palette.gd")
const Art := preload("res://scenes/ui/art.gd")
const FeltView := preload("res://scenes/ui/felt_view.gd")
const Showcase := preload("res://core/showcase.gd")
const Builds := preload("res://core/builds.gd")
const Board := preload("res://core/board.gd")
const Moments := preload("res://scenes/ui/moments.gd")
const Guides := preload("res://scenes/ui/guides.gd")


## Just enough of a run for a FeltView to draw a demo felt.
class DemoRun:
	var felt
	var fresh := {}
	func has_feature(_f: String) -> bool:
		return false
	func can_bet_on(_k: String) -> bool:
		return true


var main
var guided := false
var on_done: Callable
var idx := -1
var felt_view
var demo := DemoRun.new()
var t := 0.0
var line_t := 0.0
var phase := "reel"           ## reel | pick
var score := 0.0              ## the running Take shown big
## The reel's titles measure against a late table's payment (about night 9), as if each of these
## felts were facing one: the builds land between OBSCENE and LEGENDARY.
const REEL_PAYMENT := 400000.0
var final_take := 0.0
var _token := 0               ## bumps on every reel change, so a skipped count stops
var who := Guides.WEI
var line := ""
var next_btn: Button
var skip_btn: Button
var pick_box: Control
var counted := false          ## this build's score has finished counting (taps may move on)
var shown_t := 0.0            ## seconds since this build came up


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	felt_view = FeltView.new()
	felt_view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(felt_view)
	next_btn = P.button(self, "NEXT  >", func():
		if _may_move():
			_next(), Vector2(64, 16), P.FONT_SMALL)
	skip_btn = P.button(self, "SKIP REEL", func():
		if _may_leave():
			_finish(""), Vector2(64, 16), P.FONT_SMALL)
	# On a phone held upright the guide's bubble takes the bottom: the buttons go up top.
	var by: float = 40.0 if P.portrait else P.H - 24.0
	P.place(next_btn, Vector2(P.W - 72, by))
	P.place(skip_btn, Vector2(P.W - 142, by))


func play(is_guided: bool, done: Callable) -> void:
	guided = is_guided
	on_done = done
	Sfx.play("sting")
	_next()


## Taps and NEXT move on only once this build's score has counted up (and not in its first
## moments), so the habit of tapping through dialogue can't blow through the reel unseen.
func _may_move() -> bool:
	return counted and shown_t >= 0.6


## SKIP REEL: the guided run's first build always plays out (everyone sees one score climb).
func _may_leave() -> bool:
	return not guided or idx > 0 or counted


func _next() -> void:
	counted = false
	shown_t = 0.0
	idx += 1
	_token += 1
	main.fx.clear_callouts()
	main.fx.away = false   # (the reel may play over the title)
	if idx >= Showcase.REELS.size():
		_show_pick()
		return
	var r: Dictionary = Showcase.REELS[idx]
	demo.felt = Showcase.build(r)
	felt_view.run = demo
	felt_view.layout()
	var fs: Vector2 = felt_view.size if felt_view.size != Vector2.ZERO else Vector2(420, 170)
	var k: float = minf((P.W - 40.0) / fs.x, (P.H - 140.0) / fs.y)
	felt_view.scale = Vector2(k, k)
	felt_view.position = Vector2((P.W - fs.x * k) / 2.0, 72.0).round()
	felt_view.queue_redraw()
	# His builds, her builds, and the ones she explains.
	who = Guides.WEI if r.id in ["all_black", "straights", "columns"] else Guides.MEI
	line = str(r.line)
	line_t = 0.0
	score = 0.0
	final_take = 0.0
	_count(r, _token)


## The spin, played out: the ball drops, every win and bonus bursts on the felt and adds up, every
## multiplier slams in, and the titles climb with the score.
func _count(r: Dictionary, tok: int) -> void:
	await get_tree().create_timer(0.7).timeout
	if tok != _token:
		return
	var res: Dictionary = Showcase.score(r)
	final_take = res.take
	var fx = main.fx
	var pkey := Board.straight_key(int(r.pocket))
	felt_view.flash(pkey, 1.2)
	felt_view.glow_win(pkey, 30.0)
	fx.burst(fx.local(felt_view.key_global(pkey)), 30, [P.K_GOLD, P.K_CREAM, P.RED], 150.0)
	fx.callout("%s %s" % [demo.felt.board.label(int(r.pocket)), demo.felt.board.colour_name(int(r.pocket)).to_upper()], P.K_CREAM, 16)
	Sfx.play("win")
	var shown_tier := 0
	var running := 0.0
	var mult_total := 1.0
	var n := 0
	for e in res.events:
		await get_tree().create_timer(maxf(0.07, 0.2 - n * 0.012)).timeout
		if tok != _token:
			return
		n += 1
		var at: Vector2 = fx.local(felt_view.key_global(e.key)) if e.key != "" else Vector2(P.W / 2.0, 120)
		match e.kind:
			"win", "bonus":
				running += e.amount
				if e.key != "":
					felt_view.pop(e.key)
				fx.burst(at, 8 + mini(16, n * 2), [P.K_GOLD, P.K_CREAM], 110.0)
				fx.coin_spill(at, clampf(log(1.0 + e.amount) / log(10.0), 0.0, 8.0))
				Sfx.play("win", 1.0 + 0.06 * mini(n, 12))
			"mult":
				running *= e.amount
				mult_total *= e.amount
				fx.callout("x%s  %s" % [P.num(mult_total), str(e.label).to_upper()], P.K_VIOLET.lerp(P.K_GOLD, clampf((mult_total - 1.0) / 9.0, 0.0, 1.0)),
					Moments.slam_size(mult_total), "", {"replace": "mult"})
				main.shake(2.0 + minf(5.0, mult_total * 0.3), 0.15)
				Sfx.play("mult", 1.0 + 0.1 * mini(n, 8))
			_:
				continue
		score = maxf(score, running)
		var tier: int = Moments.win_tier(score, REEL_PAYMENT)
		if tier > shown_tier and tier >= 1:
			shown_tier = tier
			var T: Array = Moments.TITLES[tier]
			fx.callout(T[1], T[3], T[4], "legendary" if T[0] == "legendary" else ("wave" if T[5] >= 4 else ""))
			Sfx.play("sting", 1.0 + 0.05 * tier)
	await get_tree().create_timer(0.25).timeout
	if tok != _token:
		return
	score = final_take
	var top: int = Moments.win_tier(final_take, REEL_PAYMENT)
	if top > shown_tier:
		var T2: Array = Moments.TITLES[top]
		fx.callout(T2[1], T2[3], T2[4], "legendary" if T2[0] == "legendary" else "wave")
	fx.coin_rain(60)
	fx.flash(0.4)
	main.shake(6.0, 0.5)
	Sfx.play("jackpot")
	fx.callouts_done(1.2)
	counted = true
	await get_tree().create_timer(2.4).timeout
	if tok == _token and phase == "reel":
		_next()


## The last card: pick a build to aim for. Mei's way (red), Wei's way (black), or your own.
func _show_pick() -> void:
	phase = "pick"
	felt_view.visible = false
	next_btn.visible = false
	skip_btn.text = "NONE" if guided else "CLOSE"
	who = Guides.MEI
	line = "That's where good runs end up. Pick a style to aim for and we'll point out its pieces as you go."
	line_t = 0.0
	if not guided and (main.run == null):
		_finish("")
		return
	pick_box = VBoxContainer.new()
	pick_box.add_theme_constant_override("separation", 4)
	P.place(pick_box, Vector2(P.W / 2.0 - 110, 70), Vector2(220, 150))
	add_child(pick_box)
	for id in Builds.AIMS:
		var tag: String = {"all_red": "  (Mei's way)", "all_black": "  (Wei's way)"}.get(id, "  (your own way)")
		var b: Button = P.button(pick_box, Builds.name_of(id).to_upper() + tag, func(): _finish(id), Vector2(220, 18), P.FONT_SMALL)
		b.tooltip_text = Builds.BUILDS[id].pitch


func _finish(aim: String) -> void:
	_token += 1
	main.fx.clear_callouts()
	Sfx.play("click")
	var cb := on_done
	on_done = Callable()
	if cb.is_valid():
		cb.call(aim)


func _gui_input(event: InputEvent) -> void:
	if phase == "reel" and event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		if _may_move():
			_next()   # tap: on to the next build, once this one's score has counted
		accept_event()


func _process(delta: float) -> void:
	t += delta
	shown_t += delta
	line_t += delta
	queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(-4000, -4000, 8640, 8360), Color(0.02, 0.01, 0.03, 0.88))
	var font := P.title_font()
	var head: String = "UNCLE WEI'S HIGHLIGHT REEL" if phase == "reel" else "PICK YOUR STYLE"
	Art.neon(self, Vector2(P.W / 2.0, 12), head, 8, P.K_GOLD, 1.0, 1.0)
	if phase == "reel" and idx >= 0 and idx < Showcase.REELS.size():
		var r: Dictionary = Showcase.REELS[idx]
		var nm: String = "%s   %d/%d" % [Builds.name_of(r.id).to_upper(), idx + 1, Showcase.REELS.size()]
		Art.text(self, P.font(), Vector2(P.W / 2.0, 28), nm, 8, P.K_CREAM, true)
		var s: String = "+" + P.num(score) if score > 0.0 else ""
		if s != "":
			var w: float = font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, 24).x
			draw_string(font, Vector2(P.W / 2.0 - w / 2.0 + 2, 64), s, HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Color(0, 0, 0, 0.8))
			draw_string(font, Vector2(P.W / 2.0 - w / 2.0, 62), s, HORIZONTAL_ALIGNMENT_LEFT, -1, 24, P.K_GOLD.lerp(P.K_CREAM, 0.5 + 0.5 * sin(t * 8.0)))
	# The guide talking, bottom left, with a speech bubble.
	var u: float = 1.2
	var foot := Vector2(36, P.H + 4)
	var shown: int = int(line_t * 50.0)
	Guides.draw(self, who, foot, u, "talk" if shown < line.length() else ("point" if phase == "pick" else "smile"), t, shown < line.length(), false)
	var bw: float = minf(330.0, P.W - (84.0 if P.portrait else 150.0))
	var rf := P.read_font()
	var fs := P.read_size()
	var lines: Array = _wrap(line.substr(0, shown), rf, fs, bw - 20)
	var full_n: int = mini(4, _wrap(line, rf, fs, bw - 20).size())   # the bubble fits the whole line from the start
	var bh: float = 18.0 + full_n * (rf.get_height(fs) + 2.0)
	var b := Rect2(70, P.H - 12 - bh, bw, bh)
	var ink := Color("#1a1410")
	Art.rbox(self, b, Color("#f8f0de"), ink, 6, 2)
	draw_colored_polygon(PackedVector2Array([b.position + Vector2(0, 14), b.position + Vector2(-10, 22), b.position + Vector2(0, 24)]), Color("#f8f0de"))
	var ls: int = P.label_size()
	var tag := Rect2(b.position + Vector2(10, 1.0 - ls), Vector2(P.font().get_string_size(who.to_upper(), HORIZONTAL_ALIGNMENT_LEFT, -1, ls).x + 12, ls + 4.0))
	Art.rbox(self, tag, Guides.tag_col(who), ink, 3, 1)
	draw_string(P.font(), tag.position + Vector2(6, ls + 1), who.to_upper(), HORIZONTAL_ALIGNMENT_LEFT, -1, ls, ink)
	for i in range(mini(4, lines.size())):
		draw_string(rf, b.position + Vector2(10, 12 + rf.get_ascent(fs) + i * (rf.get_height(fs) + 2)), lines[i], HORIZONTAL_ALIGNMENT_LEFT, -1, fs, ink)


## Word-wrap `text` to lines no wider than `w`.
static func _wrap(text: String, font: Font, fs: int, w: float) -> Array:
	var out: Array = []
	var cur := ""
	for wd in text.split(" "):
		var trial: String = wd if cur == "" else cur + " " + wd
		if cur != "" and font.get_string_size(trial, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > w:
			out.append(cur)
			cur = wd
		else:
			cur = trial
	out.append(cur)
	return out
