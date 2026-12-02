extends RefCounted
## The guides' lessons (Uncle Wei and Auntie Mei): short coached explanations the first time you meet each part of the game.
## Each line is [text, target, who]: who is "W" (Uncle Wei), "M" (Auntie Mei) or "B" (both).
## Each line points at something on screen (a target name the screen resolves with
## coach_target(), or "felt:KEY" for a spot on the felt; "" for nothing). Seen lessons are kept
## in profile.seen_beats as "lesson_<id>"; `covers` names the older one-time tips (Story.TIPS)
## a lesson replaces, so nothing is told twice.

const LESSONS := {
	"free_chip": {"covers": ["free_chip"], "lines": [
		["Every table starts with a free chip. Three to choose from, each pushing your build a different way.", "offer", "W"],
		["Read their cards first: on a phone, tap once to read, tap again to take. Or pass with No thanks.", "offer", "M"]]},
	"enforcer": {"covers": [], "lines": [
		["The third table of every night belongs to an Enforcer. Each one bends a rule against you.", "boss", "W"],
		["This panel says what they've changed. Beat their payment anyway and you raid their stash: a trophy no one else sells, or a rare chip.", "boss", "M"]]},
	"jobs": {"covers": ["job", "condition"], "lines": [
		["Tables can come with extras. A side job is an optional goal: do it while you clear and it pays cash.", "job", "M"],
		["From night 2, a condition can twist the table too, like fewer bet spots or a closed box. Plan around it.", "job", "W"]]},
	"house_rules": {"covers": [], "lines": [
		["That's a House Rule. Rules aren't chips: they change how every spin scores, for the rest of the run.", "rules", "M"],
		["You only get a few slots, so pick the ones your build feeds.", "rules", "W"]]},
	"levels": {"covers": ["level"], "lines": [
		["Drop a chip on another of the same kind and they stack into one chip a level higher.", "rack", "W"],
		["A level 3 chip pays three times what a level 1 does. Rare chips arrive at level 2, legendary at level 3.", "", "M"]]},
	"clusters": {"covers": [], "lines": [
		["Some chips care where your other chips are. Area chips pay more for every chip of yours in their part of the felt.", "", "W"],
		["Cluster chips sit on the lines between numbers and multiply the number chips under them. Overlap a few and they multiply each other.", "", "M"]]},
	"ball_bag": {"covers": [], "lines": [
		["These are your balls for the table, thrown in order. The ring shows which one is next.", "balls", "W"],
		["The Ballmaker sells special balls and engravings. A ball can light extra pockets or multiply its throw. They go in this bag.", "balls", "M"]]},
	"call_bets": {"covers": [], "lines": [
		["You've got the call bets: three bets on slices of the wheel, not of the felt. Hover or hold one to see its numbers light up on the wheel.", "felt:VOI", "W"],
		["Voisins du Zero is the 17 numbers around 0 on the wheel.", "felt:VOI", "M"],
		["Tiers du Cylindre is the 12 numbers opposite 0.", "felt:TIE", "W"],
		["Orphelins, the orphans, are the 8 numbers left over between them. Each pays a little, but covers a whole slice.", "felt:ORP", "M"]]},
	"paid_off": {"covers": [], "lines": [
		["You made it: the run's Take goal is reached. You've won, and every table from here asks more than the last.", "hud", "W"],
		["Play on as long as your build keeps up. The run ends at the first table that beats you, and it still counts as a win.", "hud", "M"]]},
}

static func id_of(lesson: String) -> String:
	return "lesson_" + lesson


## A lesson line's speaker.
static func speaker(code: String) -> String:
	return {"W": "Uncle Wei", "M": "Auntie Mei", "B": "Wei & Mei"}.get(code, "Auntie Mei")
