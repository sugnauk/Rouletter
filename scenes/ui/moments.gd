extends RefCounted
## How a decisive throw is staged, and how big a multiplier slam is drawn. Pure rules, no nodes,
## so tests can check them; table_screen.gd plays the moments and table_count.gd the slams.

## The staged moments a decisive throw (one that would pay the table off) can play.
const MOMENTS := ["lean", "spotlight", "cutin", "freeze", "wobble"]
## How the ball settles on a decisive throw or a near miss (wheel_view.gd spin_to's `finish`).
const FINISHES := ["teeter", "rattle", "overshoot"]


## An Enforcer's table is always the red spotlight; otherwise any moment but the last one.
static func pick(boss: bool, last: String) -> String:
	if boss:
		return "spotlight_red"
	var pool: Array = MOMENTS.filter(func(m): return m != last)
	return pool[randi() % pool.size()]


## How a spin is staged as the wheel slows, by what it's worth against the table's target:
## a spin that alone covers the whole target gets a full moment (heartbeat and all); one worth
## half of it gets the slow motion only; anything less plays straight, even if it clears the table.
const SLOW_AT := 0.5
const MOMENT_AT := 1.0


static func staging(ratio: float) -> String:
	if ratio >= MOMENT_AT:
		return "moment"
	if ratio >= SLOW_AT:
		return "slow"
	return ""


## The spin's title, climbing with what it's worth against the table's target: each step is a
## louder call than the last. [from ratio, title, size, colour, hold, shake, coins, sound]
const TITLES := [
	[0.08, "NOT BAD", 8, Color("#f4ead5"), 0.7, 0.0, 0, ""],
	[0.15, "NICE", 8, Color("#7ee081"), 0.8, 0.0, 0, ""],
	[0.25, "GREAT!", 16, Color("#7ee081"), 0.9, 2.0, 0, "win"],
	[0.4, "BIG WIN!", 16, Color("#f2c14e"), 1.1, 4.0, 0, "big_win"],
	[0.6, "HUGE WIN!", 16, Color("#f2c14e"), 1.2, 4.5, 20, "big_win"],
	[0.8, "MASSIVE!", 24, Color("#ffb347"), 1.3, 5.0, 35, "big_win"],
	[1.0, "JACKPOT!", 24, Color("#f2c14e"), 1.6, 6.0, 60, "jackpot"],
	[2.0, "MONSTER SPIN!!", 24, Color("#d9a6ff"), 1.8, 7.0, 90, "jackpot"],
	[5.0, "LEGENDARY!!!", 24, Color("#fff3b0"), 2.2, 8.0, 140, "jackpot"],
]


## The title step for a spin worth `ratio` of the target, or {} below the first.
static func spin_title(ratio: float) -> Dictionary:
	var out := {}
	for i in range(TITLES.size()):
		var t: Array = TITLES[i]
		if ratio >= t[0]:
			out = {"tier": i, "text": t[1], "size": t[2], "color": t[3], "hold": t[4], "shake": t[5], "coins": t[6], "sound": t[7]}
	return out


## A multiplier slam's size: 8px, then 16, then 24 as the stack grows.
static func slam_size(m: float) -> int:
	return 8 if m < 2.0 else (16 if m < 5.0 else 24)
