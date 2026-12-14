# Store assets

Everything here is generated from the game, so it stays in step with the art. Regenerate after
visual changes, look at every image, then upload in Steamworks (Store Page Admin → Graphical Assets).

| Folder / file | What | How to regenerate |
|---|---|---|
| `art/header_capsule.png` | 920×430 header capsule | `xvfb-run -a godot --path . -- capsules` |
| `art/small_capsule.png` | 462×174 small capsule (logo fills it) | ″ |
| `art/main_capsule.png` | 1232×706 main capsule | ″ |
| `art/vertical_capsule.png` | 748×896 vertical capsule | ″ |
| `art/library_capsule.png` | 600×900 library capsule | ″ |
| `art/library_hero.png` | 3840×1240 library hero (no text, by Steam's rule) | ″ |
| `art/library_logo.png` | 1280×720 transparent logo for the library hero | ″ |
| `art/page_background.png` | 1438×810 page background (dimmed) | ″ |
| `screenshots/*.png` | 1920×1080 screenshots | `GODOT=godot tools/store_shots.sh` |
| `description.md` | short/long description, features, tags, requirements | by hand |
| `content_survey.md` | Steam content survey answers | by hand |
| `../privacy.md` | privacy policy (served on GitHub Pages) | by hand |
| `trailer/` | raw trailer clips | `tools/trailer.sh` (see below) |

The capsules come from `tools/make_capsules.gd`: the home screen's 3D table at the moment the
ball has landed, with the home-screen neon logo. They are a solid placeholder. If you can afford
it, commission a capsule artist before launch, because the capsule drives clicks more than
anything else on the page.

The screenshots come from the scripted smoke tours. They are real game screens, but staged. Swap
in shots from your own best runs as you play (F12 is not bound; use Steam's F12 screenshot once on
Steam, or your OS's capture). Steam needs at least 5; show the felt, the count, the Cage and a boss.

## Trailer

`tools/trailer.sh` records the scripted tours with Godot's movie writer (`--write-movie`) at
1920×1080, 60 fps, as `.avi` clips in `docs/store/trailer/` (git-ignored: they're large). Cut a
30 to 60 second trailer from them in any editor: open on a big count, show building the felt, a
boss, the Cage, end on the logo (`art/library_logo.png`) and "Wishlist now". Add music from the
game's own soundtrack.
