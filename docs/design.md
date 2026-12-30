# Rouletter: Design (score-run build)

A roulette roguelite. **The wheel is always fair, and the felt is what you build.** Runs are structured like Balatro: hit a score within a limited number of spins, shop between tables, and face boss tables. Felt Wars (the territory war against the dealer) was dropped after its playtest, and its code is kept in `archive/felt_wars/`.

## Story (light noir)
All scenes live in `core/story.gd` with an id and a Journal title; `profile.seen_beats` records what you've seen.
The Gilded Ace casino. **Each run is one marker**: you start it owing Mr. Vance $1,000,000 ($5,000,000 in Act II). Every table is a payment due; clearing it pays that table's share of the marker (weighted by its payment), missing one ends the run, and clearing the last night pays the marker in full. The HUD shows what's left; the title screen shows only lifetime stats and Markers. Story beats unlock as you progress (runs, nights reached, wins). Enforcers are Vance's people. Data lives in `core/story.gd` and the Enforcers in `core/content.gd`.

## Run loop
- **4 Nights × 3 tables:** Floor, then High Roller, then Enforcer. Clearing Night 4 wins the run.
- **Act II, the Floor Above** (opens after your first Act I win): pick ACT II on the wheel screen and the run carries on upstairs for nights 5-8 (Private Room, Velvet Room, Enforcer), against three new Enforcers and finally the Owner, Mr. Vance, at his own table. Act II runs carry a $5M marker.
- **Table:** reach the **Take** target within **6 spins**. Every spin deals you a fresh **hand**: **4 inside chips** (numbers, splits, streets, corners, lines) and **4 outside chips** (columns, dozens, colours, odd/even, high/low). **Wild chips** go anywhere, and fill in when a kind runs out. Unplaced chips are lost when the ball drops.
  - Winning bets score `value × payout`; each lost chip costs 1 Take.
  - Losing bets are gone, and **their value comes off that spin's Take** (floored at 0). A spin scores what it paid minus what it cost, so hedging (red + black, or covering the board) scores nothing.
  - After each spin the UI plays "the count": wins and bonuses pop in turn with rising coin sounds, then multipliers stamp, then losses tick off, and the total slams into the Take meter.
  - **The ball bag** holds six balls, thrown **in bag order** (slot 1 first), one per spin. Drag a ball along the bag in the Cage to set its turn: Kissed for Luck pays most first, Avalanche grows with every ball before it. A short table (Mr. Kline, Fast Tables) never reaches the last slots; extra spins throw plain Ivory. The Juggler hides and reshuffles the order.
  - **Permanent chips** from the shop sit on the felt and score every time they hit.
  - **Bets:** every square and outside box, plus inside bets on the felt's lines: splits (edges), corners (where four squares meet), streets and six-lines (the edge against the dozens strip) and zero splits. Hovering a line highlights the numbers it covers.
  - **The felt clears every spin.** **REBET** (`R`) lays last spin's layout again from the new hand. **Clear** (`C`) takes every bet back, **Undo** (`Z`) takes back the last bet. On touch screens a tap bets and a hold takes the bet back, and line zones are wider. If an Enforcer closes a kind of bet, that kind's chips come as wild.
  - Chips in the rack must be placed before you can spin or leave the Cage.
- **Score vs cash:** Take is the score. Cash ($) is separate and buys things at the shop. You earn it on a clear (base + $1 per unused spin + comps of $1 per $5 held, max $5) and from Mint chips.
- **Lose** if the spins run out below the target.
- **The Cage (shop):** a row of **vendor windows**, each selling different things for a different currency. The Cashier is always open; the others rotate.
  - **Cashier** (cash): 3 chips. Reroll, **+1 INSIDE** / **+1 OUTSIDE** (a chip more in every hand: $4, +$2 per earlier buy of that kind, up to 8 of each), move a chip ($2) and sell a chip are cash services too.
  - **Tailor** (cash, always beside the Cashier): 2 felt upgrades. Felt upgrades belong to a square or box, not a chip, so they get their own window.
  - **Pit Boss** (spare Take): 2 House Rules (5 slots, shown as a row of slots in the Cage and at the table). Each costs spare Take (the Take you scored past a payment): 6 + 3 per rule you own, scaled by the night like the Dealer's prices. His **back room** holds his best rule (legendary, else rare), and it costs **one ball from your bag, for good**: every later table throws one fewer, never below 4.
  - **The bag grows with your throws:** when Extra Ball favours or a late night give you more throws than balls, plain ivory balls join the bag, so every throw is a ball you can see, move, replace and enchant.
  - **Loan Shark** (pay later): $5 or $10 now; the next table's payment grows by 15% or 35%.
  - **Fence** (cash, unlocked with Markers): chips at half price, each with a flaw: Cracked (scores half), Hot (confiscated the first time a zero hits) or Sticky (can't be moved or sold).
  - Each visit the Cashier works with **one other vendor** drawn from the unlocked pool; rerolls refresh their stock, not the staff. Vendors live in `VENDORS` in `core/content.gd`.
- **HUD:** shows Take per spin and the **pay-off chance**. The chance is an exact convolution over the remaining spins, assuming you bet the same way each time.

## Wheels = starting gamblers
Payout formula: `numbers / numbers covered − 1`, so every plain bet loses exactly `zeros / pockets`.

| Wheel | Pockets | Edge | Identity | Unlock |
|---|---|---|---|---|
| French | 37 | 2.7% (1.35% even-money) | La Partage built in, starts with a Permanent x2, payments ×0.9 | free |
| European | 37 | 2.7% | Starts with a Magnet | free |
| American | 38 | 5.3% | 00 is a second zero square; +$4 | 3 Markers |
| Mini | 13 (3×4 felt) | 7.7% | Small payouts, frequent hits, payments ×1.05 | 4 Markers |
| Triple Zero | 39 | 7.7% | Starts with a Wildcard Zero; zero chips trigger 3× as often | 6 Markers |
| Sunrise | 37 | 2.7% | Momentum built in, starts with a Kingmaker; payments ×1.15 | 5 Markers |
| Cheater's | 36 | 0% | No zero at all; payments ×1.25 | 8 Markers |

## Content
Every entry has an originality `note` in `core/content.gd`.
- **Chips:** Permanent, Magnet, Compounding, Croupier, Wildcard Zero, Mint, Respin, Bridge (line bets only), Kingmaker, Mirror, Porch Light, Ledger*, Collector*.
- **Rarity:** common / rare / legendary (`RARITY` in `core/content.gd`) sets how often things appear in the Cage (6:3:1) and their token frame (cyan, shimmering gold).
- **Levels:** come from Chip Polish and chips that grow (Snowball, Ledger, Echo and others). Copies of a chip never share a spot: a second copy goes on a square of its own (since 1.0.0-rc3; stacks in older saves keep working). **Sets** (1.0.0-rc4): copies of one chip on separate spots each play +1 level with two copies, +2 with three or more (`FeltState.set_bonus`, `SET_MAX`). The resolver adds the levels at the start of the spin and takes them off at the end; growth caps count from the chip's own level, so a chip in a set grows exactly as far as it would alone. Value scales payouts, Mint cash, Croupier rake, Bridge bonus and Kingmaker (x1.5, +0.5 per level).
- **Felt upgrades:** Gilded, Hot, Neighbour Link, Double Felt, Cornerstone, Pinned Pocket*.
- **House Rules:** La Partage, Red Streak, Rent Control, Thirteen, Split Decision, Lucky Sevens, Satin Gloves, En Prison*, Hot Hand*, Dealer's Signature*, Momentum*.
- **Vendors:** Cashier, Pit Boss, Loan Shark, Fence*.
- **Feature:** Call Bets* (Voisins, Tiers and Orphelins on the felt).
- **Enforcers:**
  - The Accountant: no outside bets.
  - Madame Oro: each zero costs 10% of your Take.
  - Vic "The Rake": your biggest chip is frozen.
  - Big Sal: every 3rd spin is called, so no new bets on it.
  - Act II: The Inspector (no inside bets), Velvet (an inside and an outside chip fewer in every hand), Mr. Kline (4 spins only), and the Owner (zero tax + called spins).

\* Unlocked with Markers at the **Pawn Shop**. You earn 1 Marker per night cleared, plus 3 for a win.

**Resolution order** (shown in the in-game log): base, then felt upgrades, then chip effects, then House Rules / Enforcer. Exception: Magnets slide as the ball drops, before payout.

## Presentation
640×360 base resolution, integer-scaled with nearest filtering and no font anti-aliasing. Everything is drawn procedurally (`scenes/ui/*`): the felt, chip stacks, wheels, the ball's skid and drop, payout floaters, the Take tally, screen shake, and noir portraits. An optional CRT shader toggles with **F2**.
- **Title card** (`scenes/screens/card_screen.gd`): the Gilded Ace's neon sign stutters on, "Mr. Vance presents ROULETTER". Click or any key skips.
- **Loading cards** (`scenes/ui/transition.gd`): `main.go(screen, title, subtitle)` fades to a themed card (night and table, the Enforcer, the Cage) with a rotating tip, swaps the screen, and fades back. Click/Space skips. Smoke runs skip all cards.
- **Fitting phones (web).** The page script in `html/head_include` reports the full screen height to Godot (Safari can report it short) and offers `window.rlView()`: the visible part of the canvas plus the safe areas (status bar, home indicator), as fractions. A Home Screen app (`navigator.standalone` / display-mode standalone) counts the whole canvas as visible. `main._measure_view()` polls it and `_recenter()` centres the play area in the visible, safe part; only Screen fit below 100% pins it to the top. Tapping the version on the home screen shows the raw numbers (`window.rlInfo()`).
- **One loading screen everywhere.** `assets/splash.png` is the ROULETTER loading card on its own: a transparent 640x360 image at one pixel per game unit, baked from the game's own `Transition` card (`bare`) by `godot --path . -- splash profile=user://smoke_profile.json`. Godot's boot screen (every platform) fits it to the window over the room colour (violet, `ROOM_TOP`/`ROOM_LOW`), which is exactly the game's scale, so the game's opening card ("Shuffling the deck...") takes over without moving. The web export restyles Godot's loader through `html/head_include`: the same room gradient, the same image placed by the same rule, plus a gold pixel progress bar and rotating loading lines under the little wheel (Silkscreen font copied next to `index.html` by CI). UI themes (Options > Theme): `scenes/ui/palette.gd` THEMES holds Showtime (default: violet, solid `Chunk` blocks from `chunk_box.gd`, the `swirl.gdshader` light drawn small and stretched by `backdrop.gd` in the room's accent colour), Noir, Green Baize, Velvet, Classic and Ivory; `P.apply_theme` sets the interface colours (PANEL, LINE, CREAM as text, DIM, GOLD, BTN, MONO_*, the room) and the screens bake them in when built, so main rebuilds the scene on a change (`rebuild_ui`). Game-world drawing (felt, wheel, chips, portraits, fx, loading cards) uses the fixed `K_` colours. Fonts: **Silkscreen** (body, 8px, a pixel tighter than stock) and **Jersey 10** (titles, scores and multipliers, 8/16/24px; `fonts/Jersey10Rouletter-Regular.ttf` is re-gridded so a font pixel is a screen pixel at multiples of 8), both SIL Open Font License from google/fonts, with their licences in `fonts/`. Keep font sizes at multiples of 8 so they stay pixel-exact. Audio cues are stubbed in `scenes/ui/sfx.gd`; drop a file at `audio/<cue>.wav` and it plays.

## Code map
- **`core/`**, scene-independent:
  - `wheels.gd` and `board.gd`: per-wheel geometry
  - `felt_state.gd` and `resolver.gd`: pure spin resolution and EV
  - `odds.gd`: pay-off chance
  - `run_table.gd`: the run's state, saves (versioned, with `migrate()`), tables and spins
  - `run_state.gd`: extends it with the Cage (vendors, stock, prices, services, stash, choices); callers use `RunState` as one object
  - `preview.gd`: cached "what if" previews for the felt and the Cage
  - `profile.gd`, `story.gd` and `content.gd`
  - `game.gd`: the autoload
  - `safe_file.gd`: crash-safe saves (write `.tmp`, keep the last good file as `.bak`, rename into place; loads fall back to `.bak`). The profile and run saves go through it, and `main.gd` saves on window close, focus loss and Quit.
  - `platform.gd`: the storefront layer. Without the `Steam` singleton (web, GitHub builds, tests) every call is a no-op; in the Steam build (GodotSteam) Feats unlock achievements named `FEAT_<ID>`. Steam setup lives in `tools/steam/` and `.github/workflows/steam.yml`.
- **`scenes/main.gd`:** the screen router.
- **`scenes/screens/*`:** title, select, table, shop, end and pawn screens. The table screen's helpers:
  - `table_count.gd`: the three-beat count;
  - `table_overlays.gd`: the free-chip panel, the touch bet menu, quick edits and first-time tips.
- **`scenes/ui/*`:** felt, wheel, dialogue, palette and sfx.

```
godot --headless --path . --script res://tests/run_tests.gd
godot --headless --path . --script res://tools/sim.gd -- runs=300 [all]
godot --path . --windowed -- smoke=<dir> profile=user://smoke_profile.json   # screenshots of every screen
```

## Balance snapshot (sim bot, 400 runs per wheel, starting pool, v0.0.6)
Full-run win rate: French 14%, European 18%, American 7%, Mini 17%, Triple Zero 4%, Sunrise 4%, Cheater's ~0%. Per-table clear rates are mostly 75-95%. The bot spreads chips over fresh numbers, buys cash items, Dealer perks and (when its stack can afford it) Pit Boss rules, and never borrows; a human should do noticeably better. Night bases are 9 / 32 / 105 / 240 (Act II 330 / 450 / 600 / 780) since v0.0.26's free chip at every table. Tune the constants at the top of `core/content.gd`, plus `target` in `core/wheels.gd`.

## Roadmap ("The Floor Above")
1. Done: vendor Cage (Cashier, Pit Boss), title card and loading cards, Undo and touch controls, branch CI.
2. Done: story cast (Rosa, Lucky Lou, Abe, Big Sal, the vendors), milestone beats (first Enforcer, third run, first win, six runs without a win), interludes before nights 2-4, vendor introductions, a Journal screen that replays every scene, and the Act I epilogue when the marker is paid.
3. Done: Loan Shark, Fence and flaws; inside-bet content (Bridge chip, Cornerstone upgrade, Split Decision rule); multipliers (Kingmaker chip x1.5, Momentum rule +25% per scoring spin in a row).
4. Done: Act II (nights 5-8 upstairs, the Owner), three new Enforcers, Sunrise and Cheater's wheels, Act II story beats and interludes, `tools/sim.gd -- act=2`.
5. Vouchers, Dealer favours, run saves, endless mode, onboarding and accessibility.

Lag check: `godot --headless --path . -- smoke=<dir> lag chips=40 profile=user://lag.json` fills the felt and prints frame times (`LAG` lines) for idling, hovering, betting, holding a chip and the count; run it windowed for draw calls too. Rules that keep a crowded felt smooth: background sums draw on one slice per frame (`Preview.frame_left()` / `spend()`); lay several bets with `_put_bet` and emit `changed` once; draw alike things together (`Art.disc`, `Art.outline`, `felt_view._paint_chips`).

CI: `.github/workflows/test-branch.yml` runs the tests and the smoke screenshots on every non-main push and PR (screenshots are the run's artifact); `deploy-web.yml` publishes `main` to Pages.

## Marker grades (difficulty)
`Content.GRADES` (9 grades). Winning at grade N opens N+1 (`profile.best_grade`); grades are cumulative: 2 Short Stack (-1 outside chip a spin), 3 Tight Cage (+$1 cash prices), 4 Heavy Payments (+10%), 5 No Tips (no cash for spare spins), 6 Fast Tables (-1 spin at High Roller/Enforcer), 7 Mean Enforcers (+10% at boss tables), 8 Pricey Rerolls (start at $4), 9 Vance's Own (+10% more). The marker's face value grows 25% per grade. Sim (European, bot): ~18% / 11% (G3) / 6% (G4) / ~0% from G5; humans should go much further. `tools/sim.gd -- grade=N`.

## Polish pass (after the roadmap)
- **Per-run marker** (see Story): HUD marker bar, loading cards, end-screen "paid / left".
- **Juice:** chips fly from winning squares into the Take meter, a combo counter, NICE / BIG WIN / JACKPOT tiers (flash, slow-mo, coin rain, fanfare), PAID glow on the meter, near-miss shudder with "SO CLOSE", a table-clear reward tally, SOLD! pops, cash that counts up with coin ticks, a breathing SPIN button.
- **Progression:** 20 Feats paying Markers (`core/feats.gd`, toasts, Feats screen), the Almanac (everything seen or bought), run summary (best spin, Enforcers beaten, Feats), the next Pawn Shop unlock shown on the title and end screens.
- **Content:** rarity tiers and weighted stock, chip levelling, Mirror / Porch Light chips, Lucky Sevens / Satin Gloves rules.
- **Art:** pixel portraits for every character (`scenes/ui/portraits.gd`) in dialogue, Enforcer cards and the boss panel; chip shine and legendary halos; rarity frames.

## Feel and replay (v0.0.15-0.0.23)
- **Spin feel:** a three-beat count (`scenes/screens/table_count.gd`): reveal, then the build lights up, then the Take counts in. Win tiers with their own timing and stings, a spin receipt, distinct sounds for each felt action, a tension music layer, Fast spins, and story-shaped Feats.
- **Readable builds** (`core/preview.gd`, Resolver dry-runs):
  - Hover a square for what scores if it hits, and the pockets a chip pays on.
  - Gold rings mark bets that would clear the table.
  - Quick edits: Shift (-1 size), Ctrl (clear an area), Alt (pin).
  - Loadout-aware Cage hints ("With your last layout: +1.4 Take a spin").
- **Run identity:**
  - Each wheel has a named starter plan (`style`/`kit`/`house` in `core/wheels.gd`).
  - A free pick-1-of-3 from different build directions after the first table.
  - Clearing with 3+ balls left offers a bonus pick (the balls-left cash, a favour, or a reroll).
  - Press your luck: a table paid with balls left stays open. Cash out, or press: the nth press must score n x 25% of the payment (`Content.PRESS_STEP`). A miss gives back everything over the payment and the balls, never the payment. Rules in `core/run_table.gd` (`is_paid`, `press_need`, `cash_out`); the UI turns it on with `press_offers`.
  - Hold one item through a reroll.
  - Cashier services: Trade ($3, a related chip) and Refine ($6: Focused or Steady, `Chip.mod`).
  - Four bridge House Rules.
- **Table variety:**
  - Act I has 8 Enforcers, 4 per run (adds Duchess, Miss Tempo, Timekeeper, Countess Ilsa).
  - Table conditions (`CONDITIONS`), side jobs (`OBJECTIVES`), a route pick before the High Roller (`ROUTES`), and between-table events (`EVENTS`).
  - The next table is rolled when the Cage opens, so the Cage can preview it.
- **Long-term:**
  - Seeds (`run_seed`; `RunState.parse_seed`).
  - A weekly challenge derived from the date (`RunState.weekly_preset`).
  - Named challenges (`CHALLENGES`, with Feats).
  - Starter kits sold at the Pawn Shop (`STARTERS`).
  - Continue-run details on the title screen, and per-wheel Feats including the Grand Tour.
- **Art:** item pictures are drawn as shapes in `tools/item_pictures.py` and baked at every size the game shows them (`assets/items`).
- **Balance (bot, 300 runs, full pool, v0.0.21):** French 35%, European 35%, American 21%, Mini 45% (payments raised to x1.2 in v0.0.24, from 62%), Triple Zero 21%, Sunrise 13%, Cheater's 4%.

- **Free chips (v0.0.26):** every table opens with a free pick of one special chip from three (`RunState.table_offer`). The Cashier stocks 3 chips, and Permanents show up in about 15% of shop slots (`PERM_CHANCE`). Bot wins: French 35%, European 28%, American 23%, Mini 40%, Triple Zero 21%, Sunrise 29%, Cheater's 4%.

## Depth pass (v0.0.27-0.0.32)
- **Onboarding:** new players get one system per night (`RunState.ONBOARD_NIGHT`), each explained once by Rosa (`Story.TIPS`).
- **Rooms:** each `Content.NIGHT_ROOMS` entry has a painting (`assets/rooms`, made by `python3 tools/paint_rooms.py [room]`) and its moving parts (`scenes/ui/room_art.gd`). The middle third must carry the room: an upright phone crops to it. The full-screen spin is `scenes/ui/spin_stage.gd`; the table screen lifts the real wheel over it, so every wheel moment works there unchanged. Check them with the UI smoke's `rooms` mode (`part=0,3` or `part=cage` for a slice).
- **Motion:** people are drawn in two pieces, head and body (`Guides.draw`), so every figure in the game breathes, nods and reacts; `Guides.react(canvas, who, act)` plays a reaction and a change of mood plays its own (`MOOD_ACT`). Tables end in `scenes/ui/finale.gd`, worked out from the time alone. Screens change through `scenes/ui/wheel_wipe.gdshader`. New movement must have a still version (Options > Room motion OFF). Check it as strips of frames with the UI smoke's `motion` mode (`part=paid`, `bust`, `boss`, `rig`, `chips`, `wipe`, `spin` or `cage`). The Cage's own show (shutters, goods pushed out, reroll cards, purchases in flight) is `scenes/ui/cage_play.gd`: it moves pictures only, never the buttons, and keeps its own clock because the counter is rebuilt on every refresh.
- **Touch:** a long press opens the bet menu. Previews are cached by felt signature.
- **Builds:**
  - Scaling rules (Crowd Pleaser, Purist, High Stakes).
  - Chain chips (Conductor, Relay, Fuse).
  - An end-screen build summary (`contrib`, `best_spin_info`) with Save image.
- **Bosses:**
  - Act II has 6 Enforcers, 3 per run.
  - Beating one opens their stash: a trophy rule (`ENFORCERS[*].trophy`) or a rare chip.
  - Grades 5 and 8 are now rule twists (Cracked Luck, One Window).
- **Meta:**
  - The money log (`cash_log`).
  - The Pawn Shop tree (`Profile.tree()` / `requires()`).
  - Challenge levels (`profile.challenge_level`).
  - Weekly share codes (`RunState.share_code`). An online leaderboard needs a server.
- **Presentation:** Enforcer stings (`Sfx` cue `enforcer:<name>`), animated Enforcer cards, the victory theme, and felt/rail colours per wheel (`felt` / `rail` in `wheels.gd`).

## Launch-candidate extras (1.0.0-rc5 to rc9)
- **Puzzle nights** (`core/puzzles.gd`): one table, a fixed rack, no hand chips, known pockets. `RunState.start_puzzle()`; spins take their pockets from `puzzle_pockets`; clearing the table wins. Payments come from `tools/make_puzzles.gd` (hill-climbing over layouts with the real resolver); each puzzle stores a solution the tests replay, and the tests check a lazy layout falls short.
- **Builds found** (`Builds.found_in`, `profile.builds_found`): a build is found when a run ends holding its signature chips (wanted chips shared by fewer than three builds). Shown under TITLES in the Casebook.
- **Daily/Weekly ghost**: `run.take_marks` (total Take after each cleared table) is kept on the day's best result; the night card shows the gap.
- **Save slots**: `Game.slot` (1-3) picks `profile.json` / `profile_N.json`; each slot has its own run save.
- **Per-wheel goal**: `"goal"` in `wheels.gd` scales the run's Take goal for wheels whose Take runs thin.
- **Dealer voice**: recorded lines only (`audio/voice/`, `docs/voice_lines.md`).
- **Seasons**: `Ambience.season_for(date)` dresses the room (December, Halloween week, Valentine's week).

## Nudges (1.0.0-rc24)
- The run's answer to Balatro's discards. `Content.NUDGES` (3) a table; one moves the landed ball a pocket along the wheel.
- A throw is `draw_ball()` (stored in `table.drawn`; The Tell and puzzle nights are honoured here), then `nudge(d)` as often as wanted, then `spin()`. `nudge_options()` scores every pocket in reach with the real spin (`_resolve_throw`), so what's shown is what's paid.
- The screen asks (`scenes/ui/nudge_bar.gd`) only when a pocket in reach scores more (`nudge_worth`). Auto-spin and the sim bot use `best_nudge`.
- None at puzzle nights and demo felts, or on the guided night before it teaches them (its second spin). PAY-OFF CHANCE is `Odds.Nudged`: exact, with every nudge used as well as it can be (Twin Ball leaves nudges out).
- "Near" chips (`Content.NEAR` and the `near` / `by_zero` triggers) act with the ball on their number or one touching it.

## Known gaps and next steps
- Late-game scaling is mostly additive. It needs more multiplicative synergies (Balatro-style) so builds can explode.
- Run saves (resuming mid-run), an endless mode, more Enforcers and a Floor 2 / Owner arc.
