extends RefCounted
## Persistent meta-progression between runs: Markers, unlocks, story beats, stats, options.
## (Each run's Take goal belongs to the run: see RunState.goal_total.)
## Plain data + JSON so tests can round-trip it to any path.

const Content := preload("res://core/content.gd")
const Wheels := preload("res://core/wheels.gd")
const SafeFile := preload("res://core/safe_file.gd")

const DEFAULT_PATH := "user://profile.json"

var markers: int = 0
var unlocked: Array = []
var seen_beats: Array = []
var runs: int = 0
var wins: int = 0
var best_night: int = 0
var total_paid: int = 0      ## lifetime dollars paid on markers (a stat)
var best_take: float = 0.0       ## best single-run Take (a stat)
var best_spin: float = 0.0       ## best single spin ever (personal-best celebrations)
var feats: Array = []        ## Feats earned (core/feats.gd)
var puzzles_solved: Array = []   ## puzzle nights solved (core/puzzles.gd ids)
var wheel_grades: Dictionary = {}   ## wheel id -> the highest marker grade won on it (mastery stars)
var met: Dictionary = {}            ## who -> times met (core/lore.gd: lore unlocks at 1, 5, 15, 30)
var layouts: Dictionary = {}        ## wheel id -> [LAYOUT_SLOTS saved bet layouts: {key: chips}] (the table's L1-L3)
const LAYOUT_SLOTS := 3
var builds_found: Dictionary = {}   ## Casebook BUILDS (core/builds.gd): id -> {take, date, wheel}
var titles: Dictionary = {}  ## win titles reached (scenes/ui/moments.gd TITLES): id -> {take, date}
var seen_items: Array = []   ## Almanac: content ids that have appeared in the Cage
var used_items: Array = []   ## Almanac: content ids you have bought
var challenge_level: Dictionary = {}   ## challenge id -> levels beaten (0-3); level N+1 opens after N
var weekly_runs: Array = []      ## this week's weekly-challenge results: {id, nights, take, won, code}
var wheels_won: Array = []        ## wheels you've won a run on (the Grand Tour Feat)
var weekly_best: Dictionary = {}   ## this week's best weekly challenge run: {id, nights, won, take}
var daily_runs: Array = []       ## today's Daily results (kept apart from the Weekly's): {id, nights, take, won, code}
var daily_best: Dictionary = {}  ## today's best Daily run
var best_grade: int = -1     ## highest marker grade won (-1: none yet)
var history: Array = []      ## the last runs, newest first: {wheel, acts, nights, take, best_spin, won}
var hall: Array = []   ## the hall of fame: the HALL_MAX best runs by Take (history entries), best first
const HISTORY_MAX := 30
const HALL_MAX := 5   ## the hall of fame: your best runs by Take, kept for good (history only keeps the last 30)
var act2_runs: int = 0
var act2_wins: int = 0
## Player options (Options screen). Missing keys fall back to these defaults.
const DEFAULT_SETTINGS := {"lang": "en", "instant_count": false, "cash_warn": true, "seasonal": true, "voice": true, "crt": true, "cb_marks": false, "cards": true, "shake": true, "music": 0.6, "sfx": 1.0, "zoom_felt": false, "auto_rebet": true,
	"fit": 1.0, "speed": 0, "vibrate": true, "motion": 0, "big_fx": true, "spin_stage": true, "text_size": 1, "cloth": "", "finish": "", "chip_skin": "", "ball_skin": "", "trail": "", "lamp": "", "decor": [], "lounge": [], "tutorial": true, "particles": -1, "orientation": 0,
	"theme": "showtime", "look": 0, "theme_note": false, "fullscreen": true, "hot_cold": true, "odds_view": false, "comics": true, "music_builds": true, "crowd": true,
	"controls": {}, "readable_font": false}
## Game speed (the >> button): Normal takes its time, Fast is brisk, Fastest also cuts the spin and
## the count short. time: Engine.time_scale; short: use the shortened wheel spin and count.
const SPEEDS := [
	{"name": "Normal", "label": ">", "time": 0.67, "short": false},
	{"name": "Fast", "label": ">>", "time": 1.0, "short": false},
	{"name": "Fastest", "label": ">>>", "time": 1.0, "short": true},
]
## Screen fit: shrink the play area (and pin it to the top) when a phone browser hides part of it.
const FIT_MIN := 0.7
const FIT_STEP := 0.05
var settings: Dictionary = DEFAULT_SETTINGS.duplicate(true)
var save_path: String = DEFAULT_PATH


func _init() -> void:
	unlocked = default_unlocks()


## What a fresh profile owns: the free wheels and extras, and every chip, upgrade, rule and ball
## (those are never locked; the Pawn Shop sells wheels, extras and table styles).
static func default_unlocks() -> Array:
	var out := []
	for table in [Wheels.WHEELS, Content.FEATURES, Content.VENDORS]:
		for id in table:
			if table[id].get("unlock", 0) == 0 and table[id].get("unlock_runs", 0) == 0:
				out.append(id)
	return out + content_ids()


## Wheels that unlock by playing (a number of finished games) rather than with Markers: the
## European waits for a beginner's second game. Returns the ones newly unlocked.
func unlock_by_runs() -> Array:
	var got := []
	for id in Wheels.WHEELS:
		var need: int = Wheels.WHEELS[id].get("unlock_runs", 0)
		if need > 0 and runs >= need and id not in unlocked:
			unlocked.append(id)
			got.append(id)
	return got


## Every chip, felt upgrade, House Rule and ball.
static func content_ids() -> Array:
	var out := []
	for table in [Content.CHIPS, Content.UPGRADES, Content.HOUSE_RULES, Content.BALLS]:
		for k in table:
			if not table[k].has("reward"):   # rewards (Grand Collection) are earned, not free
				out.append(k)
	return out


## Every unlockable entry with its cost and category, cheapest first.
static func catalogue() -> Array:
	var out := []
	var cats := {"wheel": Wheels.WHEELS, "feature": Content.FEATURES, "vendor": Content.VENDORS, "starter": Content.STARTERS,
		"cloth": Content.CLOTHS, "finish": Content.FINISHES, "chip_skin": Content.CHIP_SKINS, "trail": Content.TRAILS, "lamp": Content.LAMPS, "decor": Content.DECOR, "lounge": Content.LOUNGE, "ball_skin": Content.BALL_SKINS}
	for cat in cats:
		var table: Dictionary = cats[cat]
		for id in table:
			var cost: int = table[id].get("unlock", 0)
			if cost > 0:
				out.append({"id": id, "category": cat, "cost": cost, "name": table[id].name, "desc": table[id].desc})
	out.sort_custom(func(a, b): return a.cost < b.cost)
	return out


## The Pawn Shop as a tree: lanes of unlocks, cheapest at the top. Each item needs the one
## above it in its lane. [{title, ids}], built from catalogue() (big categories split in two).
static func tree() -> Array:
	var by := {}
	for e in catalogue():
		if e.category in ["cloth", "finish", "chip_skin", "trail", "lamp", "decor", "lounge", "ball_skin"]:
			continue   # styles aren't a chain: any can be bought (STYLES tab)
		var cat: String = e.category if e.category in ["wheel", "starter"] else "extra"
		by[cat] = by.get(cat, []) + [e.id]
	var lanes := []
	for cat in ["wheel", "starter", "extra"]:
		var ids: Array = by.get(cat, [])
		if not ids.is_empty():
			lanes.append({"title": {"wheel": "WHEELS", "starter": "RUN MODES", "extra": "EXTRAS"}[cat], "ids": ids})
	return lanes


## The unlock that has to be owned before `id` (the one above it in its lane), or "".
static func requires(id: String) -> String:
	for lane in tree():
		var i: int = lane.ids.find(id)
		if i > 0:
			return lane.ids[i - 1]
	return ""


func can_unlock(id: String) -> bool:
	var req := requires(id)
	return not is_unlocked(id) and (req == "" or is_unlocked(req))


func is_unlocked(id: String) -> bool:
	return id in unlocked or (Content.CHIPS.has(id) and not Content.CHIPS[id].has("reward")) or Content.UPGRADES.has(id) or Content.HOUSE_RULES.has(id) or Content.BALLS.has(id)


func buy_unlock(id: String) -> bool:
	if is_unlocked(id):
		return false
	if not can_unlock(id):
		return false
	for e in catalogue():
		if e.id == id and markers >= e.cost:
			markers -= e.cost
			unlocked.append(id)
			return true
	return false


## The cheapest thing still locked in the Pawn Shop (a goal to aim for), or {} if none.
func next_unlock() -> Dictionary:
	for e in catalogue():
		if can_unlock(e.id):
			return e
	return {}


## Wear a table style you own ("" puts the house look back). kind: "cloth" or "finish".
func equip_style(kind: String, id: String) -> bool:
	if id != "" and (not is_unlocked(id) or not Content.style_table(kind).has(id)):
		return false
	if Content.MULTI_STYLES.has(kind):   # decor and the lounge toggle; several can be out at once ("" clears them all)
		var on: Array = worn(kind)
		if id == "":
			on = []
		elif id in on:
			on.erase(id)
		else:
			on.append(id)
			while on.size() > int(Content.MULTI_STYLES[kind]):
				on.pop_front()   # the oldest goes back in the box
		settings[kind] = on
		return true
	settings[kind] = id
	return true


## The decorations out on the home table, oldest first.
func decor() -> Array:
	return worn("decor")


## The lounge pieces out in the home room.
func lounge() -> Array:
	return worn("lounge")


## What's out of a style you can have several of (decor, lounge), oldest first.
func worn(kind: String) -> Array:
	var d = settings.get(kind, [])
	if not (d is Array):
		return []
	var table: Dictionary = Content.style_table(kind)
	return d.filter(func(x): return table.has(str(x)))


## Daily results ("D..." ids) and Weekly results ("W...") each keep their own list and best.
static func is_daily(id: String) -> bool:
	return id.begins_with("D")


func shared_runs(id: String) -> Array:
	return daily_runs if is_daily(id) else weekly_runs


func shared_best(id: String) -> Dictionary:
	return daily_best if is_daily(id) else weekly_best


## Record a Daily or Weekly result: the five best for that day or week, and the best of all.
func record_shared(id: String, nights: int, take: int, won: bool, code: String, marks: Array = []) -> void:
	var list: Array = shared_runs(id).filter(func(r): return r.id == id)   # an older day or week drops off
	list.append({"id": id, "nights": nights, "take": take, "won": won, "code": code})
	list.sort_custom(func(a, b): return [a.won, a.nights, a.take] > [b.won, b.nights, b.take])
	list = list.slice(0, 5)
	var best: Dictionary = shared_best(id)
	if best.get("id", "") != id or nights > int(best.get("nights", -1)) or (won and not best.get("won", false)):
		best = {"id": id, "nights": nights, "won": won, "take": take, "marks": marks.slice(0, 64)}
	if is_daily(id):
		daily_runs = list
		daily_best = best
	else:
		weekly_runs = list
		weekly_best = best


## The highest marker grade you may pick: one above your best win.
func max_grade() -> int:
	return mini(best_grade + 1, Content.GRADES.size() - 1)


func add_history(entry: Dictionary) -> int:
	history.push_front(entry)
	var rank := note_hall(entry)
	while history.size() > HISTORY_MAX:
		history.pop_back()
	return rank


## Put a run in the hall of fame if its Take is one of the best HALL_MAX: its place (0 = best), or -1.
## Practice, puzzles and runs that scored nothing stay out.
func note_hall(entry: Dictionary) -> int:
	if float(entry.get("take", 0.0)) <= 0.0 or entry.get("practice", false) or str(entry.get("puzzle", "")) != "":
		return -1
	var at := hall.size()
	for i in hall.size():
		if float(entry.take) > float(hall[i].get("take", 0.0)):
			at = i
			break
	if at >= HALL_MAX:
		return -1
	hall.insert(at, entry.duplicate(true))
	while hall.size() > HALL_MAX:
		hall.pop_back()
	return at


## Start over: everything except the options goes back to a fresh profile.
func reset() -> void:
	var keep: Dictionary = settings.duplicate()
	from_dict({})
	settings = keep


func note_seen(id: String) -> void:
	if id not in seen_items:
		seen_items.append(id)
		rewards_pending.append_array(check_collection())


# --- Collection rewards ----------------------------------------------------------------------------
## Seeing every item in a Casebook family earns its chip skin (Content.COLLECTION_SKINS); every family
## complete earns the Grand Collection chip, which then joins the Cage's pool.

var rewards_pending: Array = []   ## rewards earned since main last announced them (ids), not saved


## The items a family needs seen (rewards themselves don't count).
static func family_ids(group: Array) -> Array:
	return group[2].filter(func(i): return not Content.CHIPS.get(i, {}).has("reward"))


func family_done(group: Array) -> bool:
	return family_ids(group).all(func(i): return i in seen_items)


## The skin a family earns.
static func family_skin(family: String) -> String:
	for id in Content.COLLECTION_SKINS:
		if Content.COLLECTION_SKINS[id].family == family:
			return id
	return ""


## Hand out any collection rewards now earned; the new ones' ids.
func check_collection() -> Array:
	var got := []
	var all := true
	for group in Content.ALMANAC:
		if family_done(group):
			var sk := family_skin(group[0])
			if sk != "" and sk not in unlocked:
				unlocked.append(sk)
				got.append(sk)
		else:
			all = false
	if all and "grand_collection" not in unlocked:
		unlocked.append("grand_collection")
		got.append("grand_collection")
	return got


func note_used(id: String) -> void:
	note_seen(id)
	if id not in used_items:
		used_items.append(id)


## Act II opens once you have won an Act I run (reached its Take goal).
func act2_unlocked() -> bool:
	return wins > 0 or "free" in seen_beats


## A run ended holding these builds: keep each one's best Take. Returns the ones found for the first time.
func note_builds(ids: Array, take: float, wheel: String) -> Array:
	var fresh := []
	for id in ids:
		if not builds_found.has(id):
			fresh.append(id)
		if not builds_found.has(id) or take > float(builds_found[id].get("take", 0.0)):
			builds_found[id] = {"take": take, "date": Time.get_date_string_from_system(), "wheel": wheel}
	return fresh


## Called once when a run ends. `paid` is how much of that run's goal was reached (a stat).
## A spin reached title `id` with this Take: keep the best. True the first time it's reached.
func note_title(id: String, take: float, date: String = "") -> bool:
	var fresh: bool = not titles.has(id)
	if fresh or take > float(titles[id].get("take", 0.0)):
		titles[id] = {"take": take, "date": date if date != "" else Time.get_date_string_from_system()}
	return fresh


## A win on `wheel` at `grade`: the wheel's mastery is the best grade won on it.
## One more meeting with `who`; returns the lore piece it unlocks (1-4), or 0 for none.
func note_meeting(who: String) -> int:
	var before: int = int(met.get(who, 0))
	met[who] = before + 1
	var Lore := preload("res://core/lore.gd")
	var a: int = Lore.unlocked(before)
	var b: int = Lore.unlocked(before + 1)
	return b if b > a and Lore.PEOPLE.has(who) else 0


func meetings(who: String) -> int:
	return int(met.get(who, 0))


func note_wheel_win(wheel: String, grade: int) -> void:
	wheel_grades[wheel] = maxi(int(wheel_grades.get(wheel, -1)), grade)


## Mastery on a wheel: the highest grade won (-1: never won).
func wheel_mastery(wheel: String) -> int:
	return int(wheel_grades.get(wheel, -1))


static func wheels_won_in(d: Dictionary) -> Array:
	return d.get("wheels_won", [])


## A saved bet layout for `wheel` in `slot` ({} if empty).
func layout(wheel: String, slot: int) -> Dictionary:
	var l: Array = layouts.get(wheel, [])
	return l[slot] if slot >= 0 and slot < l.size() and l[slot] is Dictionary else {}


func save_layout(wheel: String, slot: int, bets: Dictionary) -> void:
	var l: Array = layouts.get(wheel, [])
	while l.size() < LAYOUT_SLOTS:
		l.append({})
	l[clampi(slot, 0, LAYOUT_SLOTS - 1)] = bets.duplicate()
	layouts[wheel] = l


func record_run(nights_cleared: int, total_take: float, won: bool, acts: int = 1, paid: int = 0, grade: int = 0) -> Dictionary:
	runs += 1
	if won:
		best_grade = maxi(best_grade, grade)
	if acts >= 2:
		act2_runs += 1
		if won:
			act2_wins += 1
	total_paid += paid
	best_take = maxf(best_take, total_take)
	var earned := nights_cleared * Content.MARKERS_PER_NIGHT + (Content.MARKERS_VICTORY if won else 0)
	markers += earned
	if won:
		wins += 1
	best_night = maxi(best_night, nights_cleared)
	return {"paid": paid, "markers": earned, "wheels": unlock_by_runs()}


const PROFILE_VERSION := 4   ## profile save format (see migrate())
## Profiles saved before this format start over (0.3.15): everyone replays the guided first night.
## Only the Options are kept. `was_reset` tells the game to drop the old run save too.
const RESET_BEFORE := 4
var was_reset := false


## Older profiles load with defaults for anything missing; this records which format a file
## was written in so later changes can convert it.
static func migrate(d_in: Dictionary) -> Dictionary:
	var d := d_in.duplicate(true)
	var v := int(d.get("version", 1))
	if v < 2:
		# 1 -> 2: Pawn Shop lanes. Nothing to convert: unlocks bought out of order stay owned.
		v = 2
	if v < 3:
		# 2 -> 3 (0.0.44): Triple Zero merged into the Zero Wheel, Sunrise became the Carousel.
		for field in ["unlocked", "wheels_won"]:
			var out := []
			for id in d.get(field, []):
				var nid: String = Wheels.RETIRED.get(id, id)
				if nid not in out:
					out.append(nid)
			if d.has(field):
				d[field] = out
		var fs: Array = d.get("feats", [])
		if "sunrise_win" in fs:
			fs.erase("sunrise_win")
			if "carousel_win" not in fs:
				fs.append("carousel_win")
		v = 3
	if v < 4:
		# 3 -> 4 (0.3.15): nothing to convert. from_dict starts a pre-4 profile over (keeping only
		# its Options) before migrating, so everyone replays the guided first night.
		v = 4
	d["version"] = v
	return d


func to_dict() -> Dictionary:
	return {"version": PROFILE_VERSION, "markers": markers, "unlocked": unlocked, "seen_beats": seen_beats,
		"runs": runs, "wins": wins, "best_night": best_night,
		"total_paid": total_paid, "best_take": best_take, "best_spin": best_spin, "feats": feats, "titles": titles, "builds_found": builds_found, "puzzles_solved": puzzles_solved, "wheel_grades": wheel_grades, "met": met, "layouts": layouts, "seen_items": seen_items, "used_items": used_items, "history": history, "hall": hall, "best_grade": best_grade, "act2_runs": act2_runs, "act2_wins": act2_wins, "weekly_best": weekly_best, "wheels_won": wheels_won, "challenge_level": challenge_level, "weekly_runs": weekly_runs, "daily_runs": daily_runs, "daily_best": daily_best, "settings": settings}


func from_dict(d_in: Dictionary) -> void:
	if not d_in.is_empty() and int(d_in.get("version", 1)) < RESET_BEFORE:
		d_in = {"version": PROFILE_VERSION, "settings": d_in.get("settings", {})}
		was_reset = true
	var d := migrate(d_in)
	markers = int(d.get("markers", 0))
	unlocked = d.get("unlocked", default_unlocks())
	for id in default_unlocks():  # new free content added since the save
		if id not in unlocked:
			unlocked.append(id)
	seen_beats = d.get("seen_beats", [])
	weekly_best = d.get("weekly_best", {})
	wheels_won = d.get("wheels_won", [])
	challenge_level = d.get("challenge_level", {})
	weekly_runs = d.get("weekly_runs", [])
	daily_runs = d.get("daily_runs", [])
	daily_best = d.get("daily_best", {})
	# 0.0.92-0.0.96 kept Daily results in the Weekly's list: move them across.
	for r in weekly_runs.filter(func(x): return str(x.get("id", "")).begins_with("D")):
		daily_runs.append(r)
	weekly_runs = weekly_runs.filter(func(x): return not str(x.get("id", "")).begins_with("D"))
	if str(weekly_best.get("id", "")).begins_with("D"):
		if daily_best.is_empty():
			daily_best = weekly_best
		weekly_best = {}
	runs = int(d.get("runs", 0))
	wins = int(d.get("wins", 0))
	best_night = int(d.get("best_night", 0))
	total_paid = int(d.get("total_paid", 0))
	best_take = float(d.get("best_take", 0))
	best_spin = float(d.get("best_spin", 0))
	feats = d.get("feats", [])
	titles = d.get("titles", {})
	builds_found = d.get("builds_found", {})
	puzzles_solved = d.get("puzzles_solved", [])
	wheel_grades = d.get("wheel_grades", {})
	layouts = d.get("layouts", {})
	met = d.get("met", {})
	for b in seen_beats:   # saves from before lore: everyone you'd met counts as met once
		if str(b).begins_with("met_") and int(met.get(str(b).substr(4), 0)) < 1:
			met[str(b).substr(4)] = 1
	if runs > 0:
		for g in ["wei", "mei"]:
			met[g] = maxi(int(met.get(g, 0)), mini(runs, 4))   # the guides: one less than the 5th meeting at most
	for w in wheels_won_in(d):   # wins from before mastery was kept count as House Stakes
		if not wheel_grades.has(w):
			wheel_grades[w] = 0
	seen_items = d.get("seen_items", [])
	used_items = d.get("used_items", [])
	history = d.get("history", [])
	hall = d.get("hall", [])
	if hall.is_empty() and not history.is_empty():   # saves from before the hall: seed it from the runs still listed
		for e in history:
			note_hall(e)
	rewards_pending = check_collection()   # families finished before collection rewards existed
	best_grade = int(d.get("best_grade", -1))
	act2_runs = int(d.get("act2_runs", 0))
	act2_wins = int(d.get("act2_wins", 0))
	settings = DEFAULT_SETTINGS.duplicate(true)
	var saved: Dictionary = d.get("settings", {}).duplicate()
	if not saved.has("look") and str(saved.get("theme", "")) == "noir":   # saves from when NOIR was the default get the new one
		saved.erase("theme")
	for k in saved:
		if settings.has(k):
			if DEFAULT_SETTINGS[k] is bool:
				settings[k] = bool(saved[k])
			elif DEFAULT_SETTINGS[k] is String:
				settings[k] = str(saved[k])
				if k == "theme" and not settings[k] in ["showtime", "noir", "baize", "velvet", "mahogany", "ivory"]:
					settings[k] = "showtime"
			elif k == "text_size" or k == "orientation":
				settings[k] = clampi(int(saved[k]), 0, 2)
			elif k == "particles":   # -1 AUTO, 0 LOW .. 2 HIGH
				settings[k] = clampi(int(saved[k]), -1, 2)
			elif k == "controls":   # remapped keys and buttons (core/controls.gd checks each one)
				settings[k] = (saved[k] as Dictionary).duplicate(true) if saved[k] is Dictionary else {}
			elif k == "decor" or k == "lounge":   # several out at once (an older string is dropped)
				settings[k] = (saved[k] as Array).map(func(x): return str(x)) if saved[k] is Array else []
			elif DEFAULT_SETTINGS[k] is int:
				settings[k] = clampi(int(saved[k]), 0, SPEEDS.size() - 1)
			else:
				settings[k] = clampf(float(saved[k]), 0.0, 1.0)
	# The old Large-text toggle (0.0.83-0.0.94): on stays Large; off becomes the new Medium default.
	if not saved.has("text_size") and bool(saved.get("big_text", false)):
		settings.text_size = 2
	# Older profiles had a Fast spins toggle; it became the fastest speed.
	if not saved.has("speed") and bool(saved.get("fast_spins", false)):
		settings.speed = 2
	unlock_by_runs()   # a profile with two games played owns the European wheel
	if "call_bets" in unlocked:   # the call bets were removed (0.3.26): their 2 Markers come back
		unlocked.erase("call_bets")
		markers += 2
	for old in Content.RETIRED_STARTERS:   # the starter kits became run modes (0.3.36)
		if old in unlocked:
			unlocked.erase(old)
			var to = Content.RETIRED_STARTERS[old]
			if to is String:
				if to not in unlocked:
					unlocked.append(to)
			else:
				markers += int(to)


func save(path: String = "") -> bool:
	if path == "":
		path = save_path
	return SafeFile.write(path, JSON.stringify(to_dict(), "  "))


func load_from(path: String = "") -> bool:
	if path == "":
		path = save_path
	var parsed = SafeFile.read_json(path)   # the save, or its backup if the save is damaged
	if parsed == null:
		return false
	from_dict(parsed)
	return true
