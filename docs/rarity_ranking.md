# Rarity ranking by late-game strength

How this was measured: `tools/sim.gd -- strength all bot=smart` plays play-on runs, saves 14 late-game builds (night 5+), then for every item works out the best gain in expected Take per spin it adds to each build (chips at level 1, upgrades on their best square, House Rules added), as a share of the build's Take, averaged.

Rules applied:
- Within each category: top ~15 percent legendary, next ~35 percent rare, the rest common.
- **Cool items keep their rarity:** Echo, Mirror, Landslide, Jackpot Bell, Fractal, Wildcard Zero, Magnet.
- **Multipliers are never common.**
- **Cash and utility chips keep their rarity:** the measure only sees Take per spin, not cash, extra spins or zero tricks.
- Mirror-image siblings stay together (Low Roller / Penthouse, Red Herring / Black Cat).
- **House Rules are mostly unchanged:** the measure can't see rules that depend on streaks, first/last spins, zeros, extra balls or cash (they read 0). Only Crowd Pleaser, which measured +159, moved up (to legendary).
- Prices: +$1 per rarity step up, -$1 per step down.

Comment on any row you disagree with and I'll move it.

## Chips
| # | Item | Late-game gain | Was | Now | Note |
|---|---|---|---|---|---|
| 1 | block_party | +472.9% | rare | **legendary** |  |
| 2 | crescendo | +185.1% | rare | **legendary** |  |
| 3 | echo | +84.5% | legendary | legendary | cool item, kept |
| 4 | hinge | +62.9% | legendary | legendary |  |
| 5 | kingmaker | +60.1% | legendary | legendary |  |
| 6 | ace | +47.6% | legendary | legendary |  |
| 7 | true_colours | +36.7% | rare | **legendary** |  |
| 8 | conductor | +33.1% | legendary | legendary |  |
| 9 | street_sign | +30.6% | rare | **legendary** |  |
| 10 | corner_post | +28.6% | rare | **legendary** |  |
| 11 | crown | +27.8% | legendary | legendary |  |
| 12 | jackpot_bell | +26.7% | legendary | legendary | cool item, kept |
| 13 | compound | +22.5% | legendary | **rare** |  |
| 14 | ivory_tower | +22.0% | legendary | **rare** |  |
| 15 | spotlight | +21.6% | rare | rare |  |
| 16 | relay | +21.4% | rare | rare |  |
| 17 | fractal | +19.3% | legendary | legendary | cool item, kept |
| 18 | ledger | +18.4% | rare | rare |  |
| 19 | six_shooter | +16.8% | rare | rare |  |
| 20 | tall_stack | +12.2% | rare | rare |  |
| 21 | magnet | +9.7% | common | common | cool item, kept |
| 22 | collector | +9.7% | rare | rare |  |
| 23 | night_owl | +9.7% | rare | rare |  |
| 24 | heart_of_gold | +9.5% | rare | rare |  |
| 25 | low_roller | +9.4% | common | common |  |
| 26 | compounding | +9.2% | rare | rare |  |
| 27 | porch_light | +9.1% | common | **rare** |  |
| 28 | fuse | +9.0% | rare | rare |  |
| 29 | keystone | +9.0% | rare | rare |  |
| 30 | snowball | +8.9% | rare | rare |  |
| 31 | penny | +8.9% | common | common | cash/utility, kept (not measurable) |
| 32 | mirror | +8.8% | rare | rare | cool item, kept |
| 33 | wind_up | +8.8% | rare | rare | cash/utility, kept (not measurable) |
| 34 | clover | +8.7% | common | **rare** |  |
| 35 | seedling | +8.7% | common | **rare** |  |
| 36 | red_herring | +8.7% | common | common |  |
| 37 | wheel_spoke | +8.7% | rare | rare |  |
| 38 | landslide | +8.7% | rare | rare | cool item, kept |
| 39 | jar | +8.6% | rare | **common** |  |
| 40 | tip_jar | +8.6% | common | common | cash/utility, kept (not measurable) |
| 41 | golden_goose | +8.6% | rare | rare | cash/utility, kept (not measurable) |
| 42 | far_side | +8.6% | rare | **common** |  |
| 43 | respin | +8.5% | rare | rare | cash/utility, kept (not measurable) |
| 44 | croupier | +8.5% | common | common |  |
| 45 | dozen_watch | +8.3% | common | common |  |
| 46 | war_chest | +8.3% | rare | rare | cash/utility, kept (not measurable) |
| 47 | piggy_bank | +8.1% | common | common | cash/utility, kept (not measurable) |
| 48 | mint | +8.1% | common | common | cash/utility, kept (not measurable) |
| 49 | pillar | +8.1% | common | common |  |
| 50 | spare_key | +8.0% | common | common | cash/utility, kept (not measurable) |
| 51 | doorbell | +7.9% | common | common |  |
| 52 | last_digit | +7.5% | common | common |  |
| 53 | teen_idol | +7.1% | common | common |  |
| 54 | even_keel | +7.0% | common | common |  |
| 55 | fibonacci | +6.9% | common | common |  |
| 56 | street_light | +6.8% | common | common |  |
| 57 | black_cat | +6.8% | common | common |  |
| 58 | prime_time | +6.8% | common | common |  |
| 59 | odd_fellow | +6.4% | common | common |  |
| 60 | penthouse | +6.2% | common | common |  |
| 61 | square_deal | +5.9% | rare | **common** |  |
| 62 | box_office | +5.2% | common | common |  |
| 63 | perm | +4.3% | common | common |  |
| 64 | even_stevens | +3.9% | common | common |  |
| 65 | amplifier | +3.4% | common | common |  |
| 66 | wildcard_zero | +2.9% | rare | rare | cool item, kept |
| 67 | seventh_heaven | +2.1% | common | common |  |
| 68 | odds_maker | +2.0% | common | common |  |
| 69 | nickel | +2.0% | common | common |  |
| 70 | green_thumb | +1.9% | rare | rare | cash/utility, kept (not measurable) |
| 71 | coin_purse | +1.9% | common | common | cash/utility, kept (not measurable) |
| 72 | hedge | +1.7% | common | common |  |
| 73 | sentinel | +1.5% | rare | rare | cash/utility, kept (not measurable) |
| 74 | streak_rider | +1.5% | common | common |  |
| 75 | bridge | +1.2% | common | common |  |
| 76 | signpost | +1.1% | common | common | cash/utility, kept (not measurable) |

## Felt upgrades
| # | Item | Late-game gain | Was | Now | Note |
|---|---|---|---|---|---|
| 1 | double_felt | +25.0% | rare | **legendary** |  |
| 2 | sweet_spot | +12.7% | rare | **legendary** |  |
| 3 | diamond | +12.7% | rare | rare |  |
| 4 | magnetized | +9.5% | rare | rare |  |
| 5 | twin_square | +5.0% | rare | rare |  |
| 6 | spoke | +4.8% | rare | rare |  |
| 7 | gilded | +3.6% | common | **rare** |  |
| 8 | link | +1.5% | rare | rare |  |
| 9 | cornerstone | +0.3% | rare | rare |  |
| 10 | fat_box | +0.3% | common | common |  |
| 11 | hot | +0.1% | rare | rare |  |
| 12 | gold_trim | +0.1% | rare | rare |  |
| 13 | lucky_colour | +0.0% | rare | rare |  |
| 14 | pinned | +0.0% | rare | rare |  |
| 15 | repeat_box | +0.0% | rare | rare |  |
| 16 | lamp | +0.0% | common | common |  |
| 17 | silk | +0.0% | rare | rare |  |

## House Rules (measured, mostly unchanged)
| # | Item | Late-game gain | Was | Now | Note |
|---|---|---|---|---|---|
| 1 | crowd_pleaser | +159.0% | rare | **legendary** |  |
| 2 | high_rise | +15.4% | rare | rare |  |
| 3 | veterans | +12.6% | legendary | legendary |  |
| 4 | black_tie | +11.3% | rare | rare |  |
| 5 | purist | +7.5% | rare | rare |  |
| 6 | inside_track | +6.4% | common | common |  |
| 7 | outside_connection | +0.8% | common | common |  |
| 8 | sevens | +0.5% | rare | rare |  |
| 9 | split_decision | +0.3% | common | common |  |
| 10 | high_society | +0.2% | rare | rare |  |
| 11 | corner_office | +0.1% | common | common |  |
| 12 | house_odds | +0.0% | legendary | legendary |  |
| 13 | satin_gloves | +0.0% | rare | rare |  |
| 14 | colour_coded | +0.0% | common | common |  |
| 15 | sals_whistle | +0.0% | legendary | legendary |  |
| 16 | oros_coin | +0.0% | legendary | legendary |  |
| 17 | accountants_book | +0.0% | legendary | legendary |  |
| 18 | velvet_rope | +0.0% | legendary | legendary |  |
| 19 | klines_watch | +0.0% | legendary | legendary |  |
| 20 | encore | +0.0% | rare | rare |  |
| 21 | second_wind | +0.0% | rare | rare |  |
| 22 | standing_ovation | +0.0% | legendary | legendary |  |
| 23 | high_stakes | +0.0% | rare | rare |  |
| 24 | rainy_day | +0.0% | common | common |  |
| 25 | la_partage | +0.0% | common | common |  |
| 26 | red_streak | +0.0% | rare | rare |  |
| 27 | rent_control | +0.0% | rare | rare |  |
| 28 | en_prison | +0.0% | common | common |  |
| 29 | hot_hand | +0.0% | legendary | legendary |  |
| 30 | dealer_signature | +0.0% | rare | rare |  |
| 31 | last_call | +0.0% | rare | rare |  |
| 32 | comped | +0.0% | common | common |  |
| 33 | insurance | +0.0% | rare | rare |  |
| 34 | zero_tolerance | +0.0% | rare | rare |  |
| 35 | bankroll | +0.0% | common | common |  |
| 36 | compound_interest | +0.0% | common | common |  |
| 37 | double_down | +0.0% | rare | rare |  |
| 38 | big_spender | +0.0% | common | common |  |
| 39 | patron | +0.0% | rare | rare |  |
| 40 | late_bloomer | +0.0% | rare | rare |  |
| 41 | momentum | +0.0% | legendary | legendary |  |
| 42 | thirteen | -2.4% | rare | rare |  |


---

# Round 2 (v0.1.23): after the balance pass

Measured after v0.1.21's changes (Block Party and Crescendo toned down, the weakest chips buffed). House Rules are now **played through a real table of spins** (same seed, with and without the rule), so streaks, first/last spins, zeros, extra balls and cash count.

**Caveat on House Rules:** the bot bets only single numbers, spreads its stack evenly over the spins, and the saved builds are all at a night's first (Floor) table. Rules about outside bets (High Society, Satin Gloves, La Partage, En Prison, Corner Office, Split Decision, House Odds, Colour Coded), extra spins or betting chips (Kline's Watch, Encore, Standing Ovation, Bankroll, Velvet Rope, High Stakes) and Enforcer tables (Patron) read about 0 here because of that, not necessarily because they're weak. They were left alone.

What changed from this round:
- Block Party +473 -> +33, Crescendo +185 -> +64: now in line with the other legendaries.
- Ivory Tower (+48, 3rd) up to **legendary**; True Colours (+8) down to **rare**; Sweet Spot (+7.6) down to **rare**.
- Big Spender (+15 and +$11 a table) up to **rare**.
- Hot Hand x3 -> **x4** (a legendary that measured under +1).
- High Rise now from **level 4** (was 5): with linear levels few chips reached 5.
- The Zero Wheel's payments are 15 lower: its zero-chip kit measured among the weakest, and the bots paid it off only 7 a time in 100.

## Chips
| # | Item | Rarity (measured as) | Gain |
|---|---|---|---|
| 1 | conductor | legendary | +94.9% |
| 2 | crescendo | legendary | +64.4% |
| 3 | ivory_tower | rare | +47.7% |
| 4 | block_party | legendary | +33.3% |
| 5 | relay | rare | +27.0% |
| 6 | hinge | legendary | +26.6% |
| 7 | ace | legendary | +22.4% |
| 8 | kingmaker | legendary | +20.9% |
| 9 | street_sign | legendary | +19.8% |
| 10 | tall_stack | rare | +16.9% |
| 11 | crown | legendary | +15.6% |
| 12 | compound | rare | +15.3% |
| 13 | corner_post | legendary | +14.6% |
| 14 | fractal | legendary | +14.4% |
| 15 | spotlight | rare | +13.2% |
| 16 | jackpot_bell | legendary | +13.1% |
| 17 | box_office | common | +10.8% |
| 18 | echo | legendary | +10.1% |
| 19 | even_stevens | common | +9.5% |
| 20 | amplifier | common | +9.2% |
| 21 | magnet | common | +9.0% |
| 22 | even_keel | common | +8.6% |
| 23 | true_colours | legendary | +8.3% |
| 24 | six_shooter | rare | +8.0% |
| 25 | low_roller | common | +7.8% |
| 26 | pillar | common | +7.5% |
| 27 | odd_fellow | common | +7.5% |
| 28 | black_cat | common | +7.3% |
| 29 | penthouse | common | +7.3% |
| 30 | dozen_watch | common | +7.1% |
| 31 | night_owl | rare | +6.9% |
| 32 | fuse | rare | +6.6% |
| 33 | red_herring | common | +6.2% |
| 34 | teen_idol | common | +6.2% |
| 35 | porch_light | rare | +5.9% |
| 36 | collector | rare | +5.8% |
| 37 | compounding | rare | +5.8% |
| 38 | jar | common | +5.8% |
| 39 | seedling | rare | +5.7% |
| 40 | ledger | rare | +5.7% |
| 41 | mirror | rare | +5.7% |
| 42 | far_side | common | +5.6% |
| 43 | fibonacci | common | +5.6% |
| 44 | prime_time | common | +5.6% |
| 45 | wheel_spoke | rare | +5.5% |
| 46 | last_digit | common | +5.5% |
| 47 | clover | rare | +5.4% |
| 48 | heart_of_gold | rare | +5.3% |
| 49 | nickel | common | +5.1% |
| 50 | doorbell | common | +4.8% |
| 51 | street_light | common | +4.8% |
| 52 | snowball | rare | +4.7% |
| 53 | keystone | rare | +4.6% |
| 54 | piggy_bank | common | +4.6% |
| 55 | wind_up | rare | +4.6% |
| 56 | respin | rare | +4.6% |
| 57 | golden_goose | rare | +4.6% |
| 58 | mint | common | +4.6% |
| 59 | penny | common | +4.6% |
| 60 | tip_jar | common | +4.6% |
| 61 | croupier | common | +4.6% |
| 62 | spare_key | common | +4.6% |
| 63 | landslide | rare | +4.5% |
| 64 | streak_rider | common | +4.5% |
| 65 | perm | common | +4.5% |
| 66 | bridge | common | +4.4% |
| 67 | war_chest | rare | +4.3% |
| 68 | odds_maker | common | +4.2% |
| 69 | coin_purse | common | +4.0% |
| 70 | square_deal | common | +3.9% |
| 71 | seventh_heaven | common | +3.7% |
| 72 | hedge | common | +3.5% |
| 73 | sentinel | rare | +2.8% |
| 74 | wildcard_zero | rare | +2.7% |
| 75 | green_thumb | rare | +1.8% |
| 76 | signpost | common | +1.7% |

## House Rules (played)
| # | Item | Rarity (measured as) | Gain | Cash a table |
|---|---|---|---|---|
| 1 | purist | rare | +27.8% | -0.1 |
| 2 | momentum | legendary | +22.6% | +1.6 |
| 3 | double_down | rare | +20.7% | -0.4 |
| 4 | crowd_pleaser | legendary | +15.5% | -1.9 |
| 5 | big_spender | common | +15.4% | +10.9 |
| 6 | late_bloomer | rare | +13.7% | -0.1 |
| 7 | dealer_signature | rare | +11.6% | +0.1 |
| 8 | second_wind | rare | +10.7% | +0.7 |
| 9 | sals_whistle | legendary | +10.2% | +0.0 |
| 10 | veterans | legendary | +5.2% | +0.0 |
| 11 | black_tie | rare | +3.3% | +0.0 |
| 12 | last_call | rare | +2.8% | +0.0 |
| 13 | accountants_book | legendary | +2.7% | +3.1 |
| 14 | sevens | rare | +2.6% | +0.0 |
| 15 | thirteen | rare | +2.5% | +0.0 |
| 16 | oros_coin | legendary | +2.0% | -0.7 |
| 17 | inside_track | common | +1.1% | +0.0 |
| 18 | insurance | rare | +1.1% | +0.0 |
| 19 | hot_hand | legendary | +0.8% | +0.0 |
| 20 | red_streak | rare | +0.8% | +0.1 |
| 21 | outside_connection | common | +0.7% | +0.0 |
| 22 | high_rise | rare | +0.6% | +0.0 |
| 23 | satin_gloves | rare | +0.5% | +0.0 |
| 24 | split_decision | common | +0.4% | +0.0 |
| 25 | high_society | rare | +0.1% | +0.0 |
| 26 | zero_tolerance | rare | +0.1% | +0.0 |
| 27 | klines_watch | legendary | +0.0% | +0.0 |
| 28 | encore | rare | +0.0% | +0.0 |
| 29 | standing_ovation | legendary | +0.0% | +0.0 |
| 30 | house_odds | legendary | +0.0% | +0.0 |
| 31 | high_stakes | rare | +0.0% | +0.0 |
| 32 | rainy_day | common | +0.0% | +0.1 |
| 33 | patron | rare | +0.0% | +0.0 |
| 34 | corner_office | common | +0.0% | +0.0 |
| 35 | compound_interest | common | +0.0% | +0.7 |
| 36 | comped | common | +0.0% | +2.5 |
| 37 | en_prison | common | +0.0% | +0.0 |
| 38 | rent_control | rare | +0.0% | +0.0 |
| 39 | la_partage | common | +0.0% | +0.0 |
| 40 | colour_coded | common | -0.4% | -0.1 |
| 41 | velvet_rope | legendary | -0.5% | -0.2 |
| 42 | bankroll | common | -0.6% | +0.0 |

## Felt upgrades
| # | Item | Rarity (measured as) | Gain |
|---|---|---|---|
| 1 | double_felt | legendary | +15.0% |
| 2 | magnetized | rare | +12.4% |
| 3 | twin_square | rare | +7.8% |
| 4 | sweet_spot | legendary | +7.6% |
| 5 | spoke | rare | +2.6% |
| 6 | link | rare | +2.5% |
| 7 | gilded | rare | +2.1% |
| 8 | lucky_colour | rare | +0.9% |
| 9 | diamond | rare | +0.9% |
| 10 | fat_box | common | +0.3% |
| 11 | cornerstone | rare | +0.2% |
| 12 | hot | rare | +0.1% |
| 13 | gold_trim | rare | +0.1% |
| 14 | pinned | rare | +0.0% |
| 15 | repeat_box | rare | +0.0% |
| 16 | lamp | common | +0.0% |
| 17 | silk | rare | +0.0% |

---

# Round 3 (v0.2.7): one ladder and one price scale

Every item type now uses the same ranks: **common, rare, legendary**, plus **mythic** for six new chips. Balls lost their "uncommon" tier.

Prices sit on **one scale across every kind of item**, by rank, and within a rank by strength (multipliers and whole-spin effects at the top of their band):

| Rank | Chips / felt upgrades | House Rules | Balls | Enchantments (added to the ball) |
|---|---|---|---|---|
| Common | $3–5 | $5–6 | $3–5 (Ivory free) | +$3–4 |
| Rare | $6–9 | $7–9 | $6–9 | +$5–7 |
| Legendary | $10–13 | $10–13 | $11–13 | +$8–11 |
| Mythic | $16–20 | – | – | – |

- The plain **Number Chip** is the cheapest chip ($3); any enchanted ball costs more than any common chip.
- The hidden rarity surcharge is gone: the price on the card is the price (plus the usual nightly mark-up).
- Enforcer trophies show a $12 value (for selling) but are never sold in the Cage.

Rank moves this round (from round 2's measurements and the standing rules: multipliers never common, cash/utility items stay put):
- Up: Relay and Tall Stack (chips) to legendary; Box Office to rare; Diamond Square and Sweet Spot (felt) to legendary; Rent Control (rule) to legendary; Glass Ball, Relay Ball and Fever (enchant) to legendary.
- Down: Sentinel and Green Thumb (zero-only chips) to common; Neighbour Link, Silk Box, Pinned Pocket (felt) to common; Lucky Sevens, Patron, Second Wind (rules) to common.
- Balls: Cue, Mirror and Piggy became common; Twin Balls and Triplets rare.

The full list with every rank and price is in `docs/items.md`.
