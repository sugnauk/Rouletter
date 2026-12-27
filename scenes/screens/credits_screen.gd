extends Control
## Credits / about.

const P := preload("res://scenes/ui/palette.gd")
const Version := preload("res://core/version.gd")

const LINES := [
	["ROULETTER", "A roulette roguelite. The wheel is always fair; the felt is what you build."],
	["BUILT WITH", "Godot Engine (godotengine.org), MIT licence"],
	["FONTS", "Silkscreen by Jason Kottke  -  Jersey 10 by the Soft Type Project  -  Atkinson Hyperlegible by the Braille Institute  -  SIL Open Font License"],
	["MUSIC & SOUND", "Synthesised in code at runtime: the lounge band, its Enforcer cousin, every chip and coin"],
	["ART", "Every sprite, portrait and wheel is drawn procedurally in pixels"],
	["THANKS", "To everyone who has ever been almost even with the house"],
]

## Your name for the credits (left blank until you fill it in).
const CREATOR := "sugnauk"
## The studio or seller name shown on Steam (left blank until you fill it in).
const STUDIO := ""    # TODO(launch): studio / seller name
const YEAR := "2026"
const OFL := ["res://fonts/Silkscreen-OFL.txt", "res://fonts/Jersey10-OFL.txt", "res://fonts/AtkinsonHyperlegible-OFL.txt"]

var main
var rows := []     ## [heading label, body label]
var ver_lbl: Label
var back_btn
var lic_btn
var lic_box: RichTextLabel


func setup() -> void:
	theme = P.mono_theme()
	draw.connect(func(): P.mono_bg(self))
	P.place(P.label(self, "CREDITS", P.FONT_BIG, P.GOLD), Vector2(16, 8))
	var y := 50
	var lines: Array = LINES.duplicate()
	if CREATOR != "":
		lines.insert(1, ["DESIGN & DIRECTION", CREATOR])
	if STUDIO != "":
		lines.insert(1, ["PUBLISHED BY", STUDIO])
	for l in lines:
		var head := P.label(self, l[0], P.FONT, P.GOLD)
		P.place(head, Vector2(32, y))
		var b := P.label(self, l[1], P.FONT_SMALL, P.MONO_TEXT)
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		P.place(b, Vector2(32, y + 13), Vector2(576, 20))
		rows.append([head, b])
		y += 36
	ver_lbl = P.label(self, "%s   Version %s  (%s)" % [copyright(), Version.label(), Version.BUILD], P.FONT_SMALL, P.MONO_DIM)
	P.place(ver_lbl, Vector2(32, y + 4))
	back_btn = P.button(self, "Back", _back, Vector2(80, 22))
	P.place(back_btn, Vector2(16, 326))
	lic_btn = P.button(self, "Third-party licences", _toggle_licences, Vector2(176, 22))
	P.place(lic_btn, Vector2(104, 326))
	lic_box = RichTextLabel.new()   # every licence the shipped game must carry, in a font with full coverage
	lic_box.visible = false
	lic_box.scroll_active = true
	lic_box.selection_enabled = true
	lic_box.focus_mode = Control.FOCUS_ALL
	lic_box.add_theme_font_override("normal_font", ThemeDB.fallback_font)
	lic_box.add_theme_font_size_override("normal_font_size", 10)
	lic_box.add_theme_color_override("default_color", P.MONO_TEXT)
	add_child(lic_box)
	P.place(lic_box, Vector2(16, 40), Vector2(608, 280))
	relayout(P.portrait)


func _back() -> void:
	if lic_box.visible:
		_toggle_licences()
	else:
		main.show_screen("options")


func _toggle_licences() -> void:
	lic_box.visible = not lic_box.visible
	for r in rows:
		r[0].visible = not lic_box.visible
		r[1].visible = not lic_box.visible
	ver_lbl.visible = not lic_box.visible
	if lic_box.visible and lic_box.get_parsed_text() == "":
		lic_box.add_text(licence_text())
		lic_box.scroll_to_line(0)
	if lic_box.visible:
		lic_box.grab_focus()


## The notices a release build has to ship: Godot's MIT licence and every third-party component
## inside the engine (from the engine itself, so they match the exact build), the fonts' SIL Open
## Font Licence, and GodotSteam's MIT licence when the Steam build carries it.
static func copyright() -> String:
	var owner: String = STUDIO if STUDIO != "" else (CREATOR if CREATOR != "" else "the developer")
	return "Rouletter (c) %s %s. All rights reserved." % [YEAR, owner]


static func licence_text() -> String:
	var t := copyright() + "\n\n"
	t += "THIRD-PARTY LICENCES\n"
	t += "Rouletter is built with the open-source software and fonts below. Their licences apply only to "
	t += "those components, which their authors let any game include. They do not cover Rouletter itself "
	t += "and give no permission to copy or redistribute the game.\n\n"
	t += "== Godot Engine ==\n" + Engine.get_license_text() + "\n\n"
	for path in OFL:
		if FileAccess.file_exists(path):
			t += "== %s ==\n%s\n\n" % [path.get_file().get_basename().replace("-OFL", " font"), FileAccess.get_file_as_string(path)]
	if Engine.has_singleton("Steam") or ClassDB.class_exists("Steam"):
		t += "== GodotSteam ==\nCopyright (c) 2015-Current | GP Garcia, CoaguCo Industries, Chris Ridenour, and Contributors\n"
		t += "MIT licence: same terms as the Godot Engine licence above.\n"
		t += "Steamworks API (c) Valve Corporation, used under the Steamworks SDK Access Agreement.\n\n"
	t += "== Components of the Godot Engine ==\n"
	for c in Engine.get_copyright_info():
		t += "\n" + str(c.name) + "\n"
		for part in c.parts:
			for f in part.get("copyright", []):
				t += "  (c) " + str(f) + "\n"
			t += "  Licence: " + str(part.get("license", "")) + "\n"
	t += "\n== Licence texts ==\n"
	var info: Dictionary = Engine.get_license_info()
	for k in info:
		t += "\n-- " + str(k) + " --\n" + str(info[k]) + "\n"
	return t


## Portrait: the same lines, narrower and taller.
func relayout(tall: bool) -> void:
	var y := 40.0
	for r in rows:
		P.place(r[0], Vector2(16 if tall else 32, y))
		P.place(r[1], Vector2(16 if tall else 32, y + 13), Vector2(328 if tall else 576, 40 if tall else 20))
		y += 60.0 if tall else 36.0
		if tall and P.font().get_string_size(r[1].text, HORIZONTAL_ALIGNMENT_LEFT, -1, P.label_size()).x > 600.0:
			y += 14.0   # a third line
		if not tall and P.font().get_string_size(r[1].text, HORIZONTAL_ALIGNMENT_LEFT, -1, P.label_size()).x > 560.0:
			y += P.label_size() + 2.0   # a line that wraps pushes the next heading down
	ver_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	P.place(ver_lbl, Vector2(16 if tall else 32, y + 4), Vector2(328 if tall else 576, 28 if tall else 12))
	P.place(back_btn, Vector2(16, 606 if tall else 326))
	P.place(lic_btn, Vector2(104, 606 if tall else 326))
	P.place(lic_box, Vector2(16, 40), Vector2(328 if tall else 608, 556 if tall else 280))


func refresh() -> void:
	pass
