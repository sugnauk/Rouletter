extends Node
## Autoload "Game": the session's profile (meta) and current run.
## RunState and Profile are plain RefCounted so headless tests drive them without a scene tree.

const RunState := preload("res://core/run_state.gd")
const Profile := preload("res://core/profile.gd")
const SafeFile := preload("res://core/safe_file.gd")

var run = RunState.new()
var profile = Profile.new()
var fast_ui := false   ## smoke runs: skip the title card and loading cards
var reopen := ""       ## the UI was just rebuilt for a new theme: open this screen again (main)


func _ready() -> void:
	# `-- profile=user://other.json` keeps test or tool runs away from the real save.
	var tools_here := ResourceLoader.exists("res://tools/ui_smoke.gd")   # (release builds leave tools/ out)
	for a in OS.get_cmdline_user_args():
		if a.begins_with("profile="):
			profile.save_path = a.substr(8)
		elif not tools_here:
			continue
		elif a == "splash":
			fast_ui = true
			add_child(load("res://tools/make_splash.gd").new())
		elif a == "capsules":   # Steam store art (tools/make_capsules.gd)
			fast_ui = true
			add_child(load("res://tools/make_capsules.gd").new())
		elif a.begins_with("smoke="):
			fast_ui = true
			var driver: Node = load("res://tools/ui_smoke.gd").new()
			driver.set("out_dir", a.substr(6))
			driver.set("portrait", "portrait" in OS.get_cmdline_user_args())
			driver.set("gallery", "gallery" in OS.get_cmdline_user_args())
			driver.set("bigtext", "bigtext" in OS.get_cmdline_user_args())
			driver.set("styles", "styles" in OS.get_cmdline_user_args())
			driver.set("moments", "moments" in OS.get_cmdline_user_args())
			driver.set("phoneux", "phoneux" in OS.get_cmdline_user_args())
			driver.set("features", "features" in OS.get_cmdline_user_args())
			driver.set("perf", "perf" in OS.get_cmdline_user_args())
			driver.set("coach", "coach" in OS.get_cmdline_user_args())
			driver.set("turn", "turn" in OS.get_cmdline_user_args())
			driver.set("items", "items" in OS.get_cmdline_user_args())
			driver.set("menus", "menus" in OS.get_cmdline_user_args())
			driver.set("dragfx", "dragfx" in OS.get_cmdline_user_args())
			driver.set("wheelfx", "wheelfx" in OS.get_cmdline_user_args())
			add_child(driver)
	profile.load_from()
	for a in OS.get_cmdline_user_args():   # `-- theme=ivory`: screenshot runs in a given UI theme
		if a.begins_with("theme="):
			profile.settings.theme = a.substr(6)
	if profile.was_reset:   # a profile from before 0.3.15 started over: its run goes too, once
		var run_path: String = profile.save_path.get_basename() + "_run.save"
		SafeFile.remove(run_path)
		profile.save()


func save_profile() -> void:
	profile.save()
