extends RefCounted
## Rosa's words: the How to Play pages she reads out (TUTORIAL) and her one-time tips (TIPS).
## (There's no story: the game's personality lives in quips from the Enforcers and the Cage
## vendors, core/content.gd, and in Rosa's lessons, core/lessons.gd.)
## Lines are {speaker, text}; each tip has an id, recorded in profile.seen_beats once shown.

## First-run lessons, played the first time you sit at a table and visit the Cage.
const TUTORIAL := {
	"table": {"id": "tut_table", "title": "How to Play: The Table", "lines": [
		{"speaker": "Rosa", "text": "First time at a wheel? I'm Rosa, I run this table. Listen close, I only say it once. Well. Twice, in the Casebook."},
		{"speaker": "Rosa", "text": "Tap a square to bet chips from your stack. Splits and corners sit on the lines between squares."},
		{"speaker": "Rosa", "text": "Winning bets add to your Take, losing ones come off it. Reach the payment before your balls run out."},
		{"speaker": "Rosa", "text": "Your bets go back down every spin by themselves. Undo or Clear to change them. Right-click takes one back; on a phone, hold a bet."},
		{"speaker": "Rosa", "text": "In a hurry? The > button by MENU (or F) speeds my wheel up. The big moments still get their due."}]},
	"shop": {"id": "tut_shop", "title": "How to Play: The Cage", "lines": [
		{"speaker": "Rosa", "text": "Between tables you visit the Cage. Every window takes a different kind of money."},
		{"speaker": "Rosa", "text": "Chips you buy go on the felt for good and score every time they hit. Place them before you leave."}]},
}

## One-time tips, the first time something new turns up.
const TIPS := {
	"flaw": {"id": "tip_flaw", "lines": [
		{"speaker": "Rosa", "text": "See the red tag on that chip? CRK, HOT or STK. The Fence's goods are cheap for a reason. Check its card."}]},
	"rarity": {"id": "tip_rarity", "lines": [
		{"speaker": "Rosa", "text": "Blue frame: rare. Gold: legendary. I see one of those maybe once a week."}]},
	"spare": {"id": "tip_spare", "lines": [
		{"speaker": "Rosa", "text": "You scored past the payment. That extra is spare Take: the Dealer takes it as payment, when he's working."}]},
	"free_chip": {"id": "tip_free_chip", "lines": [
		{"speaker": "Rosa", "text": "Each night, at the first table, the house slips you a chip. Pick one of three: each points your build a different way. The Cage gets dearer as the night wears on, so make them count."}]},
	"job": {"id": "tip_job", "lines": [
		{"speaker": "Rosa", "text": "See the side job over the felt? Optional. Pull it off before you clear and you pocket a little extra."}]},
	"condition": {"id": "tip_condition", "lines": [
		{"speaker": "Rosa", "text": "Some tables have a twist tonight. It's written over the felt: play around it and it can even help you."}]},
	"route": {"id": "tip_route", "lines": [
		{"speaker": "Rosa", "text": "You choose your High Roller table now. The Back Room is short and easy, the Long Table long and tight. Or take the usual."}]},
	"event": {"id": "tip_event", "lines": [
		{"speaker": "Rosa", "text": "People talk to you in the Cage now. Offers come and go: take what helps, pass on the rest."}]},
	"refine": {"id": "tip_refine", "lines": [
		{"speaker": "Rosa", "text": "One of your number chips has some levels on it. The Cashier can REFINE it ($6) for a second act. TRADE swaps a chip for a cousin."}]},
	"odds": {"id": "tip_odds", "lines": [
		{"speaker": "Rosa", "text": "A word on the odds from the one who spins them: red, black or a column comes in about half the time, or a third. One number, once in thirty-seven."},
		{"speaker": "Rosa", "text": "Start steady on the boxes and build them up. Numbers pay big, but they want spins and backing: upstairs gives you both."}]},
	"level": {"id": "tip_level", "lines": [
		{"speaker": "Rosa", "text": "You've already got one of those on the felt. Stack this right on top and it levels up. You lose nothing: a stack does what both chips would do apart."}]},
}
