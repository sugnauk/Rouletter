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
