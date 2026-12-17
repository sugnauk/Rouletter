extends RefCounted
## How a decisive throw is staged, and how big a multiplier slam is drawn. Pure rules, no nodes,
## so tests can check them; table_screen.gd plays the moments and table_count.gd the slams.

## The staged moments a decisive throw (one that would pay the table off) can play.
const MOMENTS := ["lean", "spotlight", "cutin", "freeze", "wobble", "closeup"]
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


## Win titles: what the banner calls a spin as its total climbs, measured against the table's
## payment (the Take it asks for), so every night's tables climb the same ladder. JACKPOT!! is one
## spin that pays the whole table; LEGENDARY!!!! is five times it. One ladder that only ever grows:
## the words build, the colours run hot (gold, flame, red, magenta, violet, blue, ice, white-hot,
## then gold), and the size, the !-marks and the fanfare never drop a step. The ones you reach are
## kept in the Casebook (with your best spin's Take).
##   [id, text, from (share of the payment), colour, size, level (how big the moment plays)]
const TITLES := [
	["haha", "NICE!", 0.0, Color("#f2e8cf"), 16, 0],          # (any win)
	["not_bad", "GOOD!", 0.05, Color("#f7e07a"), 16, 1],
	["great", "GREAT!", 0.10, Color("#f2c14e"), 16, 1],
	["hot", "HOT!", 0.20, Color("#ff9f43"), 24, 2],
	["on_fire", "ON FIRE!", 0.35, Color("#ff6b35"), 24, 2],
	["huge", "HUGE!", 0.50, Color("#ff3b3b"), 24, 3],
	["massive", "MASSIVE!", 0.75, Color("#ff2e7e"), 24, 3],
	["jackpot", "JACKPOT!!", 1.0, Color("#e040fb"), 32, 5],    # the whole table in one spin
	["monster", "MONSTER!!", 1.5, Color("#a061e8"), 32, 5],
	["insane", "INSANE!!", 2.0, Color("#5b7cff"), 32, 6],
	["obscene", "OBSCENE!!!", 3.0, Color("#36d6ff"), 40, 7],
	["godlike", "GODLIKE!!!", 4.0, Color("#ffffff"), 40, 8],
	["legendary", "LEGENDARY!!!!", 5.0, Color("#ffd700"), 48, 9],   # five tables' worth
]


## Which title a spin earns (an index into TITLES): its total against the table's payment.
static func win_tier(take: float, payment: float) -> int:
	if take <= 0.0:
		return 0
	var share: float = take / maxf(1.0, payment)
	var t := 0
	for i in range(TITLES.size()):
		if share >= TITLES[i][2] - 1e-9:
			t = i
	return t


static func title_id(i: int) -> String:
	return TITLES[clampi(i, 0, TITLES.size() - 1)][0]


## The count's climb (table_screen.gd): `p` (0..1) of the way through, the number on show.
## Each rung of the ladder gets its own stretch of the climb, counted in log space between its
## threshold and the next, so 50 -> 500 -> 1e12 all tick past at an even beat however big the
## numbers. Stretches shrink up the ladder (the climb quickens), and the last one, from the top
## rung to the total, is a short held breath before the slam.
const CLIMB_QUICKEN := 0.12   ## rung k's stretch is 1 / (1 + this x k) of the first's
const CLIMB_LAST := 0.7      ## the last stretch, as a share of a rung's

static func climb_marks(total: float, payment: float) -> Array:
	var marks := [0.0]
	for i in range(1, win_tier(total, payment) + 1):
		marks.append(TITLES[i][2] * maxf(1.0, payment))
	if total > marks.back():
		marks.append(total)
	return marks


## How long each stretch takes, as shares of the whole climb (they add up to 1).
static func climb_weights(total: float, payment: float) -> Array:
	var n: int = climb_marks(total, payment).size() - 1
	var w := []
	var sum := 0.0
	for k in range(n):
		var x: float = 1.0 / (1.0 + CLIMB_QUICKEN * k) * (CLIMB_LAST if k == n - 1 and n > 1 else 1.0)
		w.append(x)
		sum += x
	for k in range(n):
		w[k] /= sum
	return w


static func climb_value(total: float, payment: float, p: float) -> float:
	if total <= 0.0:
		return 0.0
	p = clampf(p, 0.0, 1.0)
	if p >= 1.0:
		return total
	var marks: Array = climb_marks(total, payment)
	var w: Array = climb_weights(total, payment)
	var acc := 0.0
	for k in range(w.size()):
		if p <= acc + w[k] or k == w.size() - 1:
			var f: float = clampf((p - acc) / maxf(1e-9, w[k]), 0.0, 1.0)
			var a: float = marks[k]
			var b: float = marks[k + 1]
			if a <= 0.0:   # the first stretch counts up from nothing
				return b * f
			return exp(lerpf(log(a), log(b), f))
		acc += w[k]
	return total


## How long the climb runs (seconds): longer for more rungs, quicker at Fastest, never so fast
## that a rung lands closer than `beat` after the one before.
static func climb_duration(total: float, payment: float, fast: bool, beat: float = 0.16) -> float:
	var rungs: int = climb_marks(total, payment).size() - 2
	var d: float = (0.45 + 0.22 * rungs) * (0.45 if fast else 1.0)
	d = minf(d, 1.3 if fast else 3.0)
	var w: Array = climb_weights(total, payment)
	var top: int = win_tier(total, payment)
	var tail: bool = total > TITLES[top][2] * maxf(1.0, payment) + 1e-9   # a last stretch past the top rung
	var smallest: float = 1.0
	for k in range(1, w.size() - (1 if tail else 0)):   # each rung after the first lands one stretch after the last
		smallest = minf(smallest, w[k])
	if rungs >= 2:
		d = maxf(d, beat / smallest)
	return d
