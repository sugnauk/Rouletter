# Rarity ranking by late-game strength (v0.1.19)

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
