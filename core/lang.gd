extends RefCounted
## Languages. The English text in the code is the key; core/lang_data.gd holds each string's
## translations, which Godot applies to every Label and Button whose text matches exactly
## (Controls translate themselves), and Art.text / tr_text for text drawn by hand.
##
## Status: the menus, buttons and screen titles are translated (DRAFT: machine-quality, waiting
## for a native speaker's check). Chip, rule and story text is still English only, so the
## Language row in Options stays hidden until that's done (`lang=fr` on the command line, or
## SHOW_ROW, turns it on for testing). See docs/localisation.md.

const Data := preload("res://core/lang_data.gd")

const CODES := ["en", "fr", "de", "es", "it"]
const NAMES := ["ENGLISH", "FRANÇAIS", "DEUTSCH", "ESPAÑOL", "ITALIANO"]
const SHOW_ROW := false   ## flip once every player-facing string is translated

static var _loaded := false


## Register the translations (once) and switch to `code` ("en" switches back to the keys).
static func apply(code: String) -> void:
	if not _loaded:
		_loaded = true
		for li in range(1, CODES.size()):
			var t := Translation.new()
			t.locale = CODES[li]
			for en in Data.STRINGS:
				var row: Array = Data.STRINGS[en]
				if li - 1 < row.size() and str(row[li - 1]) != "":
					t.add_message(en, row[li - 1])
			TranslationServer.add_translation(t)
	TranslationServer.set_locale(code if code in CODES else "en")


static func current() -> String:
	return TranslationServer.get_locale().substr(0, 2)


## Translate one string by hand (for text drawn without a Label).
static func tr_text(s: String) -> String:
	return TranslationServer.translate(s) if current() != "en" else s


## The Options row shows when every string is done, or for testing.
static func row_visible() -> bool:
	if SHOW_ROW:
		return true
	for a in OS.get_cmdline_user_args():
		if str(a).begins_with("lang="):
			return true
	return false


## A `lang=xx` command-line override (testing), else the saved setting.
static func wanted(saved: String) -> String:
	for a in OS.get_cmdline_user_args():
		if str(a).begins_with("lang="):
			return str(a).substr(5)
	return saved
