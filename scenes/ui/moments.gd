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


## A multiplier slam's size: 8px, then 16, then 24 as the stack grows.
static func slam_size(m: float) -> int:
	return 8 if m < 2.0 else (16 if m < 5.0 else 24)
