## The storefront layer: Steam when the game runs through Steam, nothing otherwise.
## Steam comes from the GodotSteam GDExtension (MIT), which only the Steam builds include
## (see tools/steam/README.md). Without it, or without the Steam client running, every call here
## is a quiet no-op, so the web and GitHub builds play exactly the same.
extends RefCounted

const Feats := preload("res://core/feats.gd")

static var _tried := false
static var _steam: Object = null      ## the Steam singleton, once it has started
static var _dirty := false            ## achievements set since the last storeStats


## Start Steam if it's there. Safe to call more than once.
static func start() -> void:
	if _tried:
		return
	_tried = true
	if OS.has_feature("web") or not Engine.has_singleton("Steam"):
		return
	var s: Object = Engine.get_singleton("Steam")
	var res = _init_steam(s)
	if res is Dictionary and int(res.get("status", 1)) == 0:
		_steam = s
	else:
		print("Steam not started: ", res)


## GodotSteam has changed steamInitEx's arguments between releases: read them and call to fit.
static func _init_steam(s: Object):
	if not s.has_method("steamInitEx"):
		return s.call("steamInit") if s.has_method("steamInit") else null
	var args := []
	for m in s.get_method_list():
		if m.name == "steamInitEx":
			args = m.args
			break
	if not args.is_empty() and str(args[0].name) == "retrieve_stats":
		return s.call("steamInitEx", true, 0, true)   # older: (retrieve_stats, app_id, embed_callbacks)
	return s.call("steamInitEx", 0, true)               # newer: (app_id, embed_callbacks)


static func is_steam() -> bool:
	return _steam != null


## On a Steam Deck (through Steam, or the Deck's own environment flag).
static func on_deck() -> bool:
	if _steam != null and _steam.has_method("isSteamRunningOnSteamDeck"):
		return bool(_steam.call("isSteamRunningOnSteamDeck"))
	return OS.get_environment("SteamDeck") == "1"


## A Feat's Steam achievement name: FEAT_ and its id in capitals (Steamworks API names).
static func achievement_name(feat_id: String) -> String:
	return "FEAT_" + feat_id.to_upper()


## A Feat was earned: unlock its achievement.
static func unlock(feat_id: String) -> void:
	if _steam == null or not Feats.FEATS.has(feat_id):
		return
	_steam.call("setAchievement", achievement_name(feat_id))
	_dirty = true
	flush()


## Every Feat already earned on this profile (from before Steam, or another machine): unlock them.
static func sync(earned: Array) -> void:
	if _steam == null:
		return
	for id in earned:
		if Feats.FEATS.has(id):
			_steam.call("setAchievement", achievement_name(id))
			_dirty = true
	flush()


static func flush() -> void:
	if _steam != null and _dirty:
		_steam.call("storeStats")
		_dirty = false


# --- Leaderboards (Daily and Weekly) --------------------------------------------------------
# One Steam board per Daily (DAILY_D20417) and per Weekly (WEEKLY_W2917). Steam scores are
# 32-bit, so a result is packed as won, nights, then the Take on a log scale (board_score);
# the details carry nights and won again for anyone reading the board outside the game.
# Steam answers through signals, so requests queue and run one at a time.

const BOARD_TOP := 10
static var _boards: Dictionary = {}     ## board name -> Steam handle
static var _ops: Array = []             ## queued requests: {op, name, ...}
static var _busy := false
static var _wired := false
static var _results: Dictionary = {}    ## board name -> {top: [...], rank, total}, once downloaded
static var _rank_cb: Callable


## A Daily's or Weekly's board name, from its id (D20417 / W2917).
static func board_name(shared_id: String) -> String:
	if shared_id == "":
		return ""
	return ("DAILY_" if shared_id.begins_with("D") else "WEEKLY_") + shared_id


## Pack a result into one 32-bit score that sorts like the game's own records: a win beats any
## loss, then more nights, then more Take (log scale, so even a 1e300 Take fits).
static func board_score(nights: int, take: float, won: bool) -> int:
	var lg: float = clampf(log(maxf(1.0, take + 1.0)) / log(10.0), 0.0, 99.99)
	return (1000000000 if won else 0) + clampi(nights, 0, 9) * 100000000 + int(lg * 1000000.0)


## The other way round: {won, nights, take} (the Take back to about 4 significant figures).
static func read_board_score(score: int) -> Dictionary:
	var won := score >= 1000000000
	var rest := score % 1000000000
	return {"won": won, "nights": rest / 100000000, "take": pow(10.0, (rest % 100000000) / 1000000.0) - 1.0}


## Send a finished Daily or Weekly to its board (Steam keeps your best), then fetch the top.
static func submit_score(shared_id: String, nights: int, take: float, won: bool) -> void:
	if _steam == null or shared_id == "":
		return
	var nm := board_name(shared_id)
	_queue({"op": "upload", "name": nm, "score": board_score(nights, take, won), "details": PackedInt32Array([nights, 1 if won else 0])})
	_queue({"op": "top", "name": nm})
	_queue({"op": "me", "name": nm})


## Fetch a board's top and your rank; `cb` gets the result ({top, rank}) when Steam answers.
static func fetch_board(shared_id: String, cb: Callable = Callable()) -> void:
	_rank_cb = cb
	if _steam == null or shared_id == "":
		return
	if _ops.any(func(o): return o.name == board_name(shared_id) and o.op == "me"):
		return   # already on its way (a score just sent fetches the board after it)
	_queue({"op": "top", "name": board_name(shared_id)})
	_queue({"op": "me", "name": board_name(shared_id)})


## What we know of a board so far ({} off Steam or before Steam answers).
static func board(shared_id: String) -> Dictionary:
	return _results.get(board_name(shared_id), {})


## One line for the end screen: where you stand and who's on top.
static func board_line(shared_id: String) -> String:
	var r: Dictionary = board(shared_id)
	if r.is_empty() or r.get("top", []).is_empty():
		return ""
	var top: Dictionary = r.top[0]
	var who := "%s's board" % ("Today" if shared_id.begins_with("D") else "This week")
	var lead := "top: %s, %d night%s" % [top.name, top.nights, "" if top.nights == 1 else "s"]
	if int(r.get("rank", 0)) > 0:
		return "%s: you're #%d of %d  (%s)" % [who, r.rank, int(r.get("total", 0)), lead]
	return "%s: %s" % [who, lead]


static func _queue(op: Dictionary) -> void:
	_wire()
	_ops.append(op)
	_next()


static func _wire() -> void:
	if _wired or _steam == null:
		return
	_wired = true
	for pair in [["leaderboard_find_result", _on_find], ["leaderboard_score_uploaded", _on_uploaded], ["leaderboard_scores_downloaded", _on_downloaded]]:
		if _steam.has_signal(pair[0]):
			_steam.connect(pair[0], pair[1])


static func _next() -> void:
	if _busy or _ops.is_empty() or _steam == null:
		return
	var op: Dictionary = _ops[0]
	_busy = true
	if not _boards.has(op.name):
		_steam.call("findOrCreateLeaderboard", op.name, 2, 1)   # descending, numeric
		return
	var h = _boards[op.name]
	match op.op:
		"upload":
			_steam.call("uploadLeaderboardScore", op.score, true, op.details, h)
		"top":
			_steam.call("downloadLeaderboardEntries", 1, BOARD_TOP, 0, h)          # global
		"me":
			_steam.call("downloadLeaderboardEntries", 0, 0, 1, h)                 # around you


static func _done() -> void:
	if not _ops.is_empty():
		_ops.pop_front()
	_busy = false
	_next()


static func _on_find(handle = 0, found = 0, _c = null, _d = null) -> void:
	if _ops.is_empty():
		_busy = false
		return
	if int(found) == 0 or int(handle) == 0:   # no board: drop every request for it
		var nm: String = _ops[0].name
		_ops = _ops.filter(func(o): return o.name != nm)
		_busy = false
		_next()
		return
	_boards[_ops[0].name] = handle
	_busy = false
	_next()


static func _on_uploaded(_a = null, _b = null, _c = null, _d = null) -> void:
	_done()


static func _on_downloaded(_msg = null, _handle = null, entries = null, _d = null) -> void:
	if _ops.is_empty():
		_busy = false
		return
	var op: Dictionary = _ops[0]
	var r: Dictionary = _results.get(op.name, {"top": [], "rank": 0, "total": 0})
	var list: Array = entries if entries is Array else []
	if op.op == "top":
		r.top = []
		for e in list:
			var sc := read_board_score(int(e.get("score", 0)))
			sc.name = str(_steam.call("getFriendPersonaName", e.get("steam_id", 0))) if _steam.has_method("getFriendPersonaName") else "?"
			sc.rank = int(e.get("global_rank", 0))
			r.top.append(sc)
	elif not list.is_empty():
		r.rank = int(list[0].get("global_rank", 0))
	if _steam.has_method("getLeaderboardEntryCount") and _boards.has(op.name):
		r.total = int(_steam.call("getLeaderboardEntryCount", _boards[op.name]))
	_results[op.name] = r
	if op.op == "me" and _rank_cb.is_valid():
		_rank_cb.call(r)
	_done()


# --- Rich Presence ----------------------------------------------------------------------------
# What friends see next to your name. Steam shows "steam_display" through the localisation
# tokens in tools/steam/rich_presence.vdf (#Status: "%status%").

static var _presence := ""


## The status line for where you are: in a run, "Night 3 - European - needs 1.20K Take", or a menu.
static func presence_text(screen: String, run = null) -> String:
	if run == null or not screen in ["table", "shop"]:
		return "In the lobby"
	if screen == "shop":
		return "Night %d - shopping in the Cage" % (run.night + 1)
	var owed := ""
	if not run.table.is_empty():
		owed = " - needs %s Take" % preload("res://core/num.gd").short(float(run.table.get("target", 0)))
	return "Night %d - %s%s" % [run.night + 1, run.felt.board.def.name, owed]


static func set_presence(text: String) -> void:
	if _steam == null or text == _presence:
		return
	_presence = text
	_steam.call("setRichPresence", "status", text)
	_steam.call("setRichPresence", "steam_display", "#Status")

