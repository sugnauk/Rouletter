extends RefCounted
## The guides' lessons (Uncle Wei and Auntie Mei): short coached explanations the first time you meet each part of the game.
## Each line is [text, target, who]: who is "W" (Uncle Wei), "M" (Auntie Mei) or "B" (both).
## Each line points at something on screen (a target name the screen resolves with
## coach_target(), or "felt:KEY" for a spot on the felt; "" for nothing). Seen lessons are kept
## in profile.seen_beats as "lesson_<id>"; `covers` names the older one-time tips (Story.TIPS)
## a lesson replaces, so nothing is told twice.

const LESSONS := {
	"free_chip": {"covers": ["free_chip"], "lines": [
		["A free felt chip, every night's first table. Three to choose from: take the one that fits your build.", "offer", "W"],
		["Felt chips are the engine. A chip on your build's area beats a shiny one on its own. Tap once to read.", "offer", "M"]]},
	"enforcer": {"covers": [], "lines": [
		["The third table of every night belongs to an Enforcer. Each one bends a rule against you.", "boss", "W"],
		["Read this panel and play around it. Beat them and you raid their stash: a trophy no one else sells.", "boss", "M"]]},
	"jobs": {"covers": ["job", "condition"], "lines": [
		["A side job: an optional goal that pays cash if you clear the table doing it. Cash is next Cage's chips.", "job", "M"],
		["From night 2 a condition can twist the table too. Don't abandon your build for it, just bend around it.", "job", "W"]]},
	"house_rules": {"covers": [], "lines": [
		["A House Rule! The Pit Boss sells them. They change how every spin scores, all run.", "rules", "M"],
		["Only a few slots, so take the ones your build feeds. A rule that multiplies your area is gold.", "rules", "W"]]},
	"levels": {"covers": ["level"], "lines": [
		["You've got its twin! Drop it on the same chip and they stack into one, a level higher.", "rack", "W"],
		["A level 3 chip pays three times a level 1. Same spot on the felt, triple the money.", "", "M"]]},
	"clusters": {"covers": [], "lines": [
		["These chips pay for your other chips nearby. That's why we keep saying: one area, piled high.", "", "W"],
		["Cluster chips sit on the lines between numbers and multiply the chips under them. Overlap them.", "", "M"]]},
	"ball_bag": {"covers": [], "lines": [
		["The Ballmaker! These are your balls for the table, thrown in order. The ring shows which is next.", "balls", "W"],
		["A special ball can light extra pockets or multiply its throw. Engrave one with your build's number.", "balls", "M"]]},
	"call_bets": {"covers": [], "lines": [
		["You've got the call bets: three bets on slices of the wheel, not of the felt. Hold one to see its numbers.", "felt:VOI", "W"],
		["Voisins du Zero is the 17 numbers around 0 on the wheel.", "felt:VOI", "M"],
		["Tiers du Cylindre is the 12 numbers opposite 0.", "felt:TIE", "W"],
		["Orphelins, the orphans, are the 8 numbers left over between them. Each pays a little, but covers a whole slice.", "felt:ORP", "M"]]},
	"paid_off": {"covers": [], "lines": [
		["You made it: the run's Take goal is reached. You've won, and every table from here asks more.", "hud", "W"],
		["Play on as long as your build keeps up: more levels, more multipliers. It still counts as a win.", "hud", "M"]]},
}

static func id_of(lesson: String) -> String:
	return "lesson_" + lesson


## A lesson line's speaker.
static func speaker(code: String) -> String:
	return {"W": "Uncle Wei", "M": "Auntie Mei", "B": "Wei & Mei"}.get(code, "Auntie Mei")
