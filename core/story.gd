extends RefCounted
## The guides' words: the How to Play pages Uncle Wei and Auntie Mei read out (TUTORIAL) and their
## one-time tips (TIPS). He always bets black, she always bets red, and they bicker about it.
## (The game's other personalities live in quips from the Enforcers and the Cage vendors,
## core/content.gd, and in the guides' lessons, core/lessons.gd.)
## Lines are {speaker, text}; each tip has an id, recorded in profile.seen_beats once shown.

## First-run lessons, played the first time you sit at a table and visit the Cage.
const TUTORIAL := {
	"table": {"id": "tut_table", "title": "How to Play: The Table", "lines": [
		{"speaker": "Uncle Wei", "text": "First time at a wheel? I'm Uncle Wei. Black, always black."},
		{"speaker": "Auntie Mei", "text": "And I'm Auntie Mei. Red, because I can count. Tap a square to bet a chip from your hand. Splits and corners sit on the lines."},
		{"speaker": "Uncle Wei", "text": "Winning bets add to your Take, losing ones come off it. Reach the payment before your balls run out."},
		{"speaker": "Auntie Mei", "text": "Every spin clears your bets: winners are paid, losers are gone, and you get a fresh hand. With REBET on (it starts on), your last bets go back down by themselves; tap it off for a clean felt. Before the spin, right-click takes a bet back; on a phone, hold it."},
		{"speaker": "Uncle Wei", "text": "In a hurry? The > button by MENU (or F) speeds the wheel up. The big moments still get their due."}]},
	"shop": {"id": "tut_shop", "title": "How to Play: The Cage", "lines": [
		{"speaker": "Auntie Mei", "text": "Between tables you visit the Cage. Every window takes a different kind of money."},
		{"speaker": "Uncle Wei", "text": "Chips you buy go on the felt for good and score every time they hit. Place them before you leave."}]},
}

## One-time tips, the first time something new turns up.
const TIPS := {
	"flaw": {"id": "tip_flaw", "title": "SECOND-HAND", "lines": [
		{"speaker": "Auntie Mei", "text": "See the red tag on that chip? CRK, HOT or STK. The Fence's goods are cheap for a reason. Read the card."}]},
	"rarity": {"id": "tip_rarity", "title": "RARITY", "lines": [
		{"speaker": "Uncle Wei", "text": "Blue frame: rare. Gold: legendary. I had three of those once."},
		{"speaker": "Auntie Mei", "text": "You had one. Then you sold it."}]},
	"spare": {"id": "tip_spare", "title": "SPARE TAKE", "lines": [
		{"speaker": "Auntie Mei", "text": "You scored past the payment. That extra is spare Take: the Dealer takes it as payment, when he's working."}]},
	"free_chip": {"id": "tip_free_chip", "title": "ON THE HOUSE", "lines": [
		{"speaker": "Uncle Wei", "text": "Each night, in the Cage after the first table, the house slips you a free chip. Pick one of three: each pushes your build a different way."},
		{"speaker": "Auntie Mei", "text": "The Cage gets dearer as the night goes on, so make them count."}]},
	"press": {"id": "tip_press", "title": "PRESS YOUR LUCK", "lines": [
		{"speaker": "Auntie Mei", "text": "Paid, and you still have balls! CASH OUT and it's all yours: the spare Take, and money for the balls."},
		{"speaker": "Uncle Wei", "text": "Or PRESS your luck: one more ball, and it has to score what the button says. It asks more each time. Miss, and you lose everything over the payment, never the payment itself."}]},
	"trick": {"id": "tip_trick", "title": "TRICKS", "lines": [
		{"speaker": "Auntie Mei", "text": "That little card at the Cashier's window is a Trick. Not a chip: you hold two, and each one works once."},
		{"speaker": "Uncle Wei", "text": "Play it at the table, before the spin. I save mine for the last ball. She says that's why I lose."}]},
	"job": {"id": "tip_job", "title": "SIDE JOBS", "lines": [
		{"speaker": "Uncle Wei", "text": "See the side job over the felt? Optional. Pull it off before you clear and you pocket a little extra."}]},
	"condition": {"id": "tip_condition", "title": "TABLE TWISTS", "lines": [
		{"speaker": "Auntie Mei", "text": "Some tables have a twist tonight. It's written over the felt: play around it and it can even help you."}]},
	"route": {"id": "tip_route", "title": "PICK A TABLE", "lines": [
		{"speaker": "Uncle Wei", "text": "You choose your High Roller table now. The Back Room is short and easy, the Long Table long and tight. Or take the usual."}]},
	"event": {"id": "tip_event", "title": "OFFERS", "lines": [
		{"speaker": "Auntie Mei", "text": "People talk to you in the Cage now. Offers come and go: take what helps, pass on the rest."}]},
	"refine": {"id": "tip_refine", "title": "REFINE", "lines": [
		{"speaker": "Uncle Wei", "text": "One of your number chips has some levels on it. The Cashier can REFINE it ($6) for a second act. TRADE swaps a chip for a cousin."}]},
	"bag_order": {"id": "tip_bag_order", "title": "BAG ORDER", "lines": [
		{"speaker": "Auntie Mei", "text": "That ball cares when it's thrown. Your bag goes left to right, slot 1 first: drag it along the bag to set its turn."},
		{"speaker": "Uncle Wei", "text": "Kisses up front, avalanches at the back. Everybody knows that."}]},
	"odds": {"id": "tip_odds", "title": "THE ODDS", "lines": [
		{"speaker": "Auntie Mei", "text": "A word on the odds: red, black or a column comes in about half the time, or a third. One number, once in thirty-seven."},
		{"speaker": "Wei & Mei", "text": "Start steady on the boxes and build them up. Numbers pay big, but they want spins and backing."}]},
	"level": {"id": "tip_level", "title": "TWINS", "lines": [
		{"speaker": "Auntie Mei", "text": "You've already got one of those on the felt. Twins can't share a spot, so this one goes on a different square: two chips, two chances to hit."}]},
}
