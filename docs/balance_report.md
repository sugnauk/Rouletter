# Balance report (1.0.0-rc10)

The smart (synergy) bot, 60 runs per wheel, full unlock pool, Act I, base marker:

    godot --headless --path . --script res://tools/sim.gd -- runs=60 all bot=smart wheel=<id>

A win means the run reached its Take goal. The bot plays a decent build but no better, so people should do somewhat better.

| Wheel | Win | Payment target |
|---|---|---|
| No Zero | 33% | |
| Twin Ball | 32% | |
| Mini | 23% | |
| European | 22% | |
| American (Zero Wheel) | 22% | 0.40 (was 0.65: 7%) |
| French | 20% | |
| Crooked | 20% | |
| Carousel | 20% | |

## The American retune
The Zero Wheel (0, 00 and 000) won 7% of bot runs at payment target 0.65 and 7% at 0.55. Its runs were losing a table or two across nights 1 to 3, not falling short of the run goal. Lowering the run goal to 0.6x or 0.75x changed nothing; the per-wheel `goal` factor in `core/wheels.gd` stays available but no wheel uses it. Payment targets went 0.45 → 15%, 0.40 → 22%, 0.35 → 22%. It now ships at 0.40.

## Nightly check
`.github/workflows/balance-nightly.yml` runs 40 smart-bot runs on every wheel each night and fails if a wheel leaves the band in `tools/balance_band.txt` (12-45%). No Zero and Twin Ball sit at the top: no house edge, and two balls a spin. Watch them in playtests rather than tune them down now.

## Press your luck (1.0.0-rc19)
60 smart-bot runs on the European wheel per row, the same seeds in each (5000-5059, in batches with `seed0=`). `press=X`: the bot presses while its chance of making the press is at least X.

| Bot | Win | Presses | Missed |
|---|---|---|---|
| Always cashes out | 27% (16) | | |
| `press=0.7` | 25% (15) | 595 | 11% |
| `press=0.5` | 20% (12) | 745 | 24% |

All inside the 12-45% band, and the differences are within the noise at 60 runs. Pressing doesn't make runs easier to win, so payments and the goal stay as they were. The first version counted any score as a win: only 25 of 409 presses missed (6%), so each press now asks a quarter of the payment more than the last. Other wheels haven't been measured with pressing.

## Watch in playtests
- **Pressing:** is it tempting? The bot gains nothing from it. If players always cash out, lower `PRESS_STEP` in `core/content.gd`.
- **First tables:** most lost runs still end on nights 1 to 3. If players lose there more than the bot does, lower night 1's payment (`NIGHT_BASE` in `core/content.gd`).
- **Sets:** do players buy copies for the set bonus (rc4), or ignore them?
- **Puzzle nights:** each target was set by a hill-climb over layouts (`tools/make_puzzles.gd`). Are they hard enough?

---

# Death risk and pacing study (v0.2.7)

3,528 bot runs: the smart (synergy) bot on all eight wheels (40 runs each, 48 on the European wheel), plus the greedy bot and nine single-theme build bots (columns, dozens, all red, all black, even money, straights, areas, zero, wheel slice) on every wheel, 40 runs each. Reproduce with:

    godot --headless --path . -s tools/sim.gd -- study runs=40 bots=smart wheels=european seed0=10000 dump=out.json
    python3 tools/study_report.py report.md out.json [more dumps...]

**Smart bot, European wheel: death % per table (runs that reached it in brackets), and runs still alive after each night**

| Night | Floor | High Roller | Enforcer | Alive after |
|---|---|---|---|---|
| 1 | 2% (48) | 2% (47) | 7% (46) | 90% |
| 2 | 7% (43) | 8% (40) | 3% (37) | 75% |
| 3 | 6% (36) | 12% (34) | 13% (30) | 54% |
| 4 | 23% (26) | 10% (20) | 19% (16) | 31% |
| 5 | 8% (13) | 36% (11) | 29% (7) | 13% |

Findings:
- No single cliff: risk climbs from about 5% a table (nights 1–2) to 10–25% (nights 3–4) to 30–50% (night 5+). The earlier "night 4 High Roller 44%" was small-sample noise.
- Smart-bot win rate by wheel: Mini 12%, European, Twin, Carousel and No Zero 10%, French 5%, American and Crooked 0%. American loses 40% of runs on night 1; Crooked collapses on nights 3–4.
- Pacing: nights 1–2 are cleared in 1–3 of 6 balls at 1.6–2x the payment (little tension); from night 3 tables run to 4–5 balls and half of deaths reach 65%+ of the payment.
- Single-theme builds never won (0 of 3,200 runs): the box themes (red, columns, black) clear about 1.3 nights; number themes (straights, areas, zero) die on night 1–2 even when they play safe early.

## Nudges (1.0.0-rc24, rc25)
With three nudges a table and payments raised to match, smart-bot runs won: American 33%, European 32%, Carousel 30-50% (14 runs, so a rough figure), Twin Ball 25%, French 22%, No Zero 14%, Crooked 13%. The Mini Wheel won 60% at its old payment target of 1.40 and 16% at 2.40; it ships at 2.00 (23% over 31 runs). Spins that score nothing fell from 22% to 6% on the European wheel, and a placed chip now fires on 44% of spins (was 26%).
