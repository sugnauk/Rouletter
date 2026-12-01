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


## A multiplier slam's size: 8px, then 16, then 24 as the stack grows.
static func slam_size(m: float) -> int:
	return 8 if m < 2.0 else (16 if m < 5.0 else 24)


## Win titles: what the banner calls a spin as its Take climbs, from a lucky tickle to a
## decillion. Each one you reach is kept in the Casebook (TITLES).
##   [id, text, from (Take), colour, size, level (how big the moment plays)]
const TITLES := [
	["haha", "NOT BAD!", 0.0, Color("#f2e8cf"), 16, 0],   # (ids stay as saved: "haha" was its old name)
	["not_bad", "NICE ONE!", 50.0, Color("#7bd389"), 16, 1],
	["on_fire", "ON FIRE!", 125.0, Color("#ff8c42"), 24, 2],
	["jackpot", "JACKPOT!", 500.0, Color("#f2c14e"), 24, 3],
	["big_shot", "BIG SHOT!", 5000.0, Color("#ffd166"), 24, 3],
	["high_roller", "HIGH ROLLER!", 50000.0, Color("#4cc9f0"), 24, 4],
	["monster", "MONSTER!", 1.0e6, Color("#a061e8"), 24, 4],
	["whale", "WHALE!", 1.0e8, Color("#3a86ff"), 32, 5],
	["unreal", "UNREAL!!", 1.0e10, Color("#00f5d4"), 32, 5],
	["obscene", "OBSCENE!!", 1.0e12, Color("#ff006e"), 32, 6],
	["mythic", "MYTHIC!!", 1.0e15, Color("#c77dff"), 32, 6],
	["cosmic", "COSMIC!!!", 1.0e18, Color("#80ffdb"), 40, 7],
	["godlike", "GODLIKE!!!", 1.0e24, Color("#ffffff"), 40, 8],
	["legendary", "LEGENDARY!!!", 1.0e33, Color("#ffd700"), 48, 9],
]


## Which title a spin's Take earns (an index into TITLES).
static func win_tier(take: float) -> int:
	var t := 0
	for i in range(TITLES.size()):
		if take >= TITLES[i][2]:
			t = i
	return t


static func title_id(i: int) -> String:
	return TITLES[clampi(i, 0, TITLES.size() - 1)][0]
