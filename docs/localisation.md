# Localisation

Status (1.0.0-rc4): **groundwork done, game not yet translatable end to end.** Don't list any
language but English on the store yet.

## How it works

- English text in the code is the key. `core/lang_data.gd` maps each key to French, German,
  Spanish and Italian; edit `tools/lang_table.py` and run `python3 tools/lang_table.py` to
  rewrite it.
- `core/lang.gd` registers the translations with Godot's `TranslationServer` at start-up and on
  a change in Options. Every Label and Button whose text matches a key translates itself; text
  drawn by hand goes through `Art.text` (which translates) or `Lang.tr_text`.
- The fonts (Silkscreen, Jersey 10) cover every accented letter these four languages use;
  `test_languages` checks every translation's glyphs, its `%` placeholders, and that it is at
  most 1.6x the English length (the UI is 640x360 pixels).
- Options > Display > Language exists but is hidden (`Lang.SHOW_ROW`). `lang=fr` on the command
  line turns it on for testing, e.g. `godot --path . -- lang=fr`.

## What's translated

The menus, buttons, screen titles and Options (131 strings, DRAFT: written without a native
speaker).

## What isn't (the bulk)

About 2,900 sentences, around 18,000 English words: chip, House Rule, upgrade, perk and ball
descriptions (`core/content.gd`), the story and guides (`core/story.gd`, `core/lessons.gd`,
`core/tutorial.gd`, `core/coach.gd`), Enforcers, Feats, and every sentence the screens build from
numbers ("Night %d", prices, hints). Those need:

1. The formatted strings changed to translate their pattern first: `tr("Night %d") % n`.
2. Content looked up through one function (e.g. `Content.text(id, "desc")`) that translates.
3. A professional translation (about 18k words per language), then a native speaker playing
   through each language for overflow in the 8 px UI, German especially.

Then flip `Lang.SHOW_ROW` and add the languages to the Steam store page.
