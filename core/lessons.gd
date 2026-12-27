extends RefCounted
## The guides' lessons (Uncle Wei and Auntie Mei): short coached explanations the first time you meet each part of the game.
## Each line is [text, target, who]: who is "W" (Uncle Wei), "M" (Auntie Mei) or "B" (both).
## Each line points at something on screen (a target name the screen resolves with
## coach_target(), or "felt:KEY" for a spot on the felt; "" for nothing). Seen lessons are kept
## in profile.seen_beats as "lesson_<id>"; `covers` names the older one-time tips (Story.TIPS)
## a lesson replaces, so nothing is told twice.

const LESSONS := {
	"free_chip": {"covers": ["free_chip"], "lines": [
		["On the house! Every night, after the first table, the Cage gives you a free felt chip. Pick one of three.", "", "W"],
		["Tap one to read it, then drag it out of the box to take it. Pick the one that fits your build.", "", "M"]]},
	"enforcer": {"covers": [], "lines": [
		["The third table of every night belongs to an Enforcer. Each one bends a rule against you.", "boss", "W"],
		["Read this panel and play around it. Beat them and you raid their stash: a trophy no one else sells.", "boss", "M"]]},
	"jobs": {"covers": ["job", "condition"], "lines": [
		["A side job: an optional goal that pays cash if you clear the table doing it. Cash is next Cage's chips.", "job", "M"],
		["From night 2 a condition can twist the table too. Don't abandon your build for it, just bend around it.", "job", "W"]]},
	"nudges": {"covers": [], "lines": [
		["The ball's landed, but the wheel's still in reach. A nudge moves it one pocket along, and there's a better one close by.", "", "W"],
		["You get 3 at each table. Each box here is a pocket and what it would score. Tap the one you want, or leave the ball where it is.", "", "M"]]},
	"house_rules": {"covers": [], "lines": [
		["A House Rule! The Pit Boss sells them. They change how every spin scores, all run.", "rules", "M"],
		["Only a few slots, so take the ones your build feeds. A rule that multiplies your area is gold.", "rules", "W"]]},
	"levels": {"covers": ["level"], "lines": [
		["Another one of those! Twins can't share a spot: put this one on a different square and both pay.", "rack", "W"],
		["Levels come from Chip Polish, chips that grow and SETS (copies on other spots). Level 3 pays three times level 1.", "", "M"]]},
	"clusters": {"covers": [], "lines": [
		["These chips pay for your other chips nearby. That's why we keep saying: one area, piled high.", "", "W"],
		["Cluster chips sit on the lines between numbers and multiply the chips under them. Overlap them.", "", "M"]]},
	"ball_bag": {"covers": [], "lines": [
		["The Ballmaker! Your bag holds one ball for each throw, shown up there beside your rack.", "balls", "W"],
		["Drag a new ball onto the ball it should replace. Swap out a plain Ivory first.", "balls", "M"]]},
	"paid_off": {"covers": [], "lines": [
		["You made it: the run's Take goal is reached. You've won, and every table from here asks more.", "hud", "W"],
		["Play on as long as your build keeps up: more levels, more multipliers. It still counts as a win.", "hud", "M"]]},
}

static func id_of(lesson: String) -> String:
	return "lesson_" + lesson


## A lesson line's speaker.
static func speaker(code: String) -> String:
	return {"W": "Uncle Wei", "M": "Auntie Mei", "B": "Wei & Mei"}.get(code, "Auntie Mei")
