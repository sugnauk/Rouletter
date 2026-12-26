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

A draft trailer is cut automatically (about 38 s, 1920×1080, 60 fps):

```bash
GODOT=godot tools/trailer.sh
GODOT=godot tools/cut_trailer.sh
```

`tools/trailer.sh` films the scripted tours with Godot's movie writer (`--write-movie`), drawing only
the seconds the trailer uses, into `.avi` clips in `docs/store/trailer/` (sound effects, no music).
`tools/cut_trailer.sh` then cuts `docs/store/trailer/rouletter_trailer.mp4`:

1. a near miss nudged home, counted to LEGENDARY!!!! and PAID;
2. "The wheel is always fair.";
3. the Cage opening, a buy and a reroll;
4. "The felt is what you build.";
5. TAKE × MULT counting up;
6. an Enforcer walking in, then a packed night-14 felt;
7. "Pay off a $1,000,000 marker.";
8. the logo and "Wishlist on Steam".

The game's victory theme plays under the whole trailer. Everything in that folder is git-ignored
(the clips are large).

It's a draft: the clips are staged by the smoke tours, and the shot list in `cut_trailer.sh`
is timed to them. For launch, re-cut it in an editor with footage from your own best runs and
keep it under a minute.
