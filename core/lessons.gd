extends RefCounted
## The guides' lessons after the guided night: one short note the first time you meet each part of
## the game, on the same card that taught you (scenes/ui/coach_card.gd). It never stops the game.
## `who`, `title`, `text`, and `target`, a spot on the screen for the pointer (coach_target(); "" for
## none). Seen lessons are kept in profile.seen_beats as "lesson_<id>"; `covers` names the older
## one-time tips (Story.TIPS) a lesson replaces, so nothing is told twice.

const LESSONS := {
	"free_chip": {"title": "ON THE HOUSE", "who": "Uncle Wei", "target": "", "covers": ["free_chip"],
		"text": "A free felt chip after the first table of every night. Take the one that fits what you've got."},
	"enforcer": {"title": "THE ENFORCER", "who": "Auntie Mei", "target": "boss", "covers": [],
		"text": "The third table of every night bends a rule against you. Read it, play round it, and you raid their stash."},
	"jobs": {"title": "SIDE JOBS", "who": "Auntie Mei", "target": "job", "covers": ["job", "condition"],
		"text": "A side job pays extra cash if you clear the table doing it. Nice to have, never worth losing for."},
	"nudges": {"title": "THE NUDGE", "who": "Uncle Wei", "target": "", "covers": [],
		"text": "3 nudges a table: each moves the ball one pocket. Tap the pocket you want, or leave it where it is."},
	"house_rules": {"title": "HOUSE RULES", "who": "Auntie Mei", "target": "rules", "covers": [],
		"text": "A House Rule changes how every spin scores, all run. You've only a few slots: pick ones your chips feed."},
	"levels": {"title": "LEVELS", "who": "Uncle Wei", "target": "rack", "covers": ["level"],
		"text": "A second one goes on a different spot and makes a SET. Chip Polish levels up too: level 3 pays triple."},
	"clusters": {"title": "CLUSTERS", "who": "Uncle Wei", "target": "", "covers": [],
		"text": "Some chips pay for the chips near them. Pick one area of the felt and pile it high."},
	"ball_bag": {"title": "THE BALL BAG", "who": "Uncle Wei", "target": "balls", "covers": [],
		"text": "Your bag holds a ball for each throw. Drag a new one onto the ball it replaces: a plain Ivory first."},
	"paid_off": {"title": "YOU'VE WON", "who": "Auntie Mei", "target": "hud", "covers": [],
		"text": "The run's goal is reached, and that counts. Play on for as long as your felt keeps up."},
}


static func id_of(lesson: String) -> String:
	return "lesson_" + lesson
