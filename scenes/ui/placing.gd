extends RefCounted
## Shared by the table and the Cage while you're placing a chip from the rack: mark every spot
## it may go (never its twin's square: copies go on separate spots), and draw it as a ghost.

const P := preload("res://scenes/ui/palette.gd")
const Preview := preload("res://core/preview.gd")
const Resolver := preload("res://core/resolver.gd")
const BEST_MIN := 0.05   ## a spot must add at least this much Take a spin to be called the best

static var _best_cache: Dictionary = {}   ## "kind|flaw|felt sig|layout" -> best key ("" for none)


static func mark(felt_view, run, selected_item: int) -> void:
	if selected_item >= 0 and selected_item < run.inventory.size():
		var item: Dictionary = run.inventory[selected_item]
		mark_kind(felt_view, run, item.kind, item.get("flaw", ""))
	else:
		clear(felt_view)


## Light every spot a chip of `kind` may go, dim the rest (see felt_view). A twin's square isn't lit:
## copies of a chip go on separate spots.
static func mark_kind(felt_view, run, kind: String, flaw: String = "") -> void:
	clear(felt_view)
	for k in run.felt.board.all_bet_keys():
		if not run.can_place_chip(kind, k):
			continue
		felt_view.legal[k] = true
	felt_view.ghost = kind
	felt_view.ghost_col = P.chip_color(kind)
	felt_view.best_job = best_job(run, kind, flaw, felt_view.legal.keys())
	felt_view.best_key = str(felt_view.best_job.get("done", ""))
	felt_view.queue_redraw()


## The "best spot" for a chip: of the spots it may go, the one that adds the most Take a spin
## to your felt with your last layout re-laid (Preview.with_layout). Worked out a slice at a
## time (step_best), and remembered per felt, layout and chip.
static func best_job(run, kind: String, flaw: String, keys: Array) -> Dictionary:
	if keys.is_empty() or not preload("res://core/content.gd").CHIPS.has(kind):
		return {}
	var f = Preview.with_layout(run.felt, run.last_bets)
	var ck := "%s|%s|%s|%s" % [kind, flaw, Preview.sig(f), str(run.last_bets)]
	if _best_cache.has(ck):
		return {"done": _best_cache[ck]}
	return {"kind": kind, "flaw": flaw, "keys": keys, "i": 0, "f": f, "base": -1.0, "best": "", "g": BEST_MIN, "ck": ck}


## Work on a best-spot job for up to `budget_usec`. True once it's done (its answer in "done").
static func step_best(job: Dictionary, budget_usec: int) -> bool:
	if job.is_empty() or job.has("done"):
		return true
	var t0 := Time.get_ticks_usec()
	if job.base < 0.0:
		job.base = Resolver.expected_value(job.f).take
	var arrive: int = preload("res://core/content.gd").arrival_level(job.kind)
	while job.i < job.keys.size():
		var k: String = job.keys[job.i]
		job.i += 1
		var with = job.f.copy()
		with.add_chip(job.kind, k, arrive, job.flaw)
		var g: float = Resolver.expected_value(with).take - job.base
		if g > job.g:
			job.g = g
			job.best = k
		if Time.get_ticks_usec() - t0 > budget_usec:
			return false
	job["done"] = job.best
	if _best_cache.size() > 64:
		_best_cache.clear()
	_best_cache[job.ck] = job.best
	return true


## Light a fixed set of spots (a felt upgrade's targets).
static func mark_keys(felt_view, keys: Array) -> void:
	clear(felt_view)
	for k in keys:
		felt_view.legal[k] = true
	felt_view.queue_redraw()


static func clear(felt_view) -> void:
	felt_view.best_job = {}
	felt_view.best_key = ""
	felt_view.legal = {}
	felt_view.twins = {}
	felt_view.ghost = ""
	felt_view.queue_redraw()


## The permanent chips on a felt spot (for the info card), biggest first.
static func perms_on(run, key: String) -> Array:
	var out: Array = run.felt.chips_on(key).filter(func(c): return not c.is_bet())
	out.sort_custom(func(a, b): return a.value > b.value)
	return out
