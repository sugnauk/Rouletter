extends RefCounted
## Lore: what the people of the Gilded Ace let slip the more often you meet them. Each person
## has four pieces, told on the 1st, 5th, 15th and 30th meeting (MEETINGS), kept in the profile
## (profile.met) and read in the Casebook's PEOPLE page.
## A meeting: sitting down at an Enforcer's table; a Cage visit with that window open (vendors);
## starting a run (the guides, who are always with you).

const MEETINGS := [1, 5, 15, 30]

## who -> {"name", "role", "lines": [4 strings]}. Enforcer ids match Content.ENFORCERS; vendor
## ids match Content.VENDORS; "wei" and "mei" are the guides.
const PEOPLE := {
	"wei": {"name": "Uncle Wei", "role": "Your guide", "lines": [
		"Uncle Wei has bet black at the Gilded Ace for thirty-one years. He says it's loyalty. Auntie Mei says it's stubbornness with a hat on.",
		"He was a croupier here once, before Mr. Vance's time. He still flinches when a ball rattles out of the wheel, as if someone will blame him.",
		"He keeps a black chip from the night the old owner lost the building at cards. It isn't worth anything. He won't spend it.",
		"The old owner's name was Wei too. He doesn't talk about it. He comes back every night to sit at the table his father lost."]},
	"mei": {"name": "Auntie Mei", "role": "Your guide", "lines": [
		"Auntie Mei bets red because, in her words, someone in this family has to be able to count.",
		"She ran the Cage's books for twelve years. The Cashier still asks her to check his sums when he thinks no one's looking.",
		"She knows exactly how much the house keeps from every spin. She tells you anyway, because she thinks you'll play better knowing.",
		"She married into the Wei family the year they lost the Ace. She has a plan to buy it back, and a ledger in her handbag that says how far off it is."]},
	"cashier": {"name": "The Cashier", "role": "Cage window: chips for cash", "lines": [
		"The Cashier has never been seen outside the Cage. Staff swear the window was built around him.",
		"He counts every note twice: once for the house, once for himself. The totals always match. He seems disappointed.",
		"He keeps a photograph taped under the counter, face down. Nobody has seen the face up side.",
		"It's a photograph of the Ace's opening night. Every person in it is smiling, including a young man behind the Cage who looks just like him."]},
	"pit_boss": {"name": "The Pit Boss", "role": "Cage window: House Rules for spare Take", "lines": [
		"The Pit Boss decides how each table plays. He sells his rules because, as he puts it, a rule you paid for is one you'll follow.",
		"The back room behind his window used to be a chapel, when the building was something else. He keeps the candles lit.",
		"Every ball he takes in trade goes into a glass jar on his desk. He's been filling it since before Vance arrived.",
		"When the jar is full, he says, he's leaving. He's been saying it for nineteen years. The jar is very nearly full."]},
	"dealer": {"name": "The Dealer", "role": "Cage window: favours for spare Take", "lines": [
		"Off shift, the Dealer trades favours for Take nobody needed. On shift, he never smiles.",
		"He's dealt at every table on both floors. He can tell a wheel's mood by the sound the ball makes on the first lap.",
		"Vance has fired him three times. He's still here. Nobody knows who rehires him.",
		"He rehires himself. He forged the Owner's signature in 1987 and has been forging it every year since, out of habit."]},
	"ballmaker": {"name": "The Ballmaker", "role": "Cage window: balls and engravings", "lines": [
		"The Ballmaker turns every ball by hand in a workshop under the stairs. Ivory, glass, lead, things he won't name.",
		"He weighs each ball against the house balls on a brass scale. Then he adds a little something the scale can't see.",
		"He was banned from three casinos before the Ace. The Ace hired him the week after the third ban.",
		"He made the ball that landed on zero eleven times in a row the night the old owner lost everything. He has never made one like it since, he says. He's lying."]},
	"tailor": {"name": "The Tailor", "role": "Cage window: felt upgrades", "lines": [
		"The Tailor sews the felt for every table in the building. He says the cloth remembers every chip that sat on it.",
		"His thread is gold wire, pulled from old trophies. He won't say whose.",
		"He keeps a square of felt from every table that's ever been retired, pinned to a board like butterflies.",
		"One square on the board is empty. It's for the Owner's table. He's waiting for the night it's retired."]},
	"fence": {"name": "The Fence", "role": "Cage window: flawed chips, half price", "lines": [
		"The Fence's chips fell off a truck. Several trucks. The same truck, several times.",
		"Every chip he sells has a flaw, and he can tell you exactly where each one came from. He chooses not to.",
		"He owes Silk Montague money. Montague owes him a favour. Neither of them can remember who started it.",
		"Half his stock comes from the Ace's own vault. Vance knows. It's cheaper than paying him to stop."]},
	"twins": {"name": "The Twins", "role": "Enforcer, Twin Ball wheel", "lines": [
		"The Twins share one table, one wheel and, it's said, one opinion, which they take turns having.",
		"Nobody knows which twin is which. The Twins claim not to know either, and settle it with a coin each morning.",
		"They were born in the Ace, in the room that's now the Velvet Lounge. Their mother was dealing at the time.",
		"There were three of them. The third ran off with a winning ticket at sixteen. They still set a third chair at their table."]},
	"mechanic": {"name": "The Mechanic", "role": "Enforcer, Crooked wheel", "lines": [
		"The Mechanic keeps the crooked wheel running, and crooked, in exactly the way the house likes.",
		"He can feel a heavy pocket through the rim with one finger. He shifts them while you're reading his face.",
		"He built the crooked wheel himself, from parts of three honest ones. He says the honest ones never forgave him.",
		"He's been quietly making the crooked wheel fairer, a fraction a year. In about a decade it'll be perfectly honest, and nobody will notice."]},
	"ringmaster": {"name": "The Ringmaster", "role": "Enforcer, Carousel wheel", "lines": [
		"The Ringmaster ran a travelling circus before the Ace. The carousel wheel was its centrepiece.",
		"He still announces every spin to a crowd only he can see. Some nights the crowd boos.",
		"The circus folded the year he lost it in a bet to Mr. Vance. The wheel was the only thing he was allowed to keep.",
		"He tells everyone he's saving to buy the circus back. The tent is in Vance's basement. He visits it on Sundays."]},
	"bookie": {"name": "The Bookie", "role": "Enforcer, Mini wheel", "lines": [
		"The Bookie sets the odds on everything in the building: the wheels, the weather, who quits first.",
		"He writes every bet in pencil. He says ink is for people who think they're right.",
		"His book has a page for you. It started with long odds. They've been shortening.",
		"The last page of his book is a bet on whether the Ace stands another ten years. He won't say which side he took."]},
	"sweeper": {"name": "The Sweeper", "role": "Enforcer, Zero Wheel", "lines": [
		"The Sweeper's wheel has three zeros, and he treats each like a favourite pet.",
		"He really was a sweeper once, on the casino floor. He found enough dropped chips in one year to buy a seat at the table.",
		"He still sweeps the floor after closing. He says it's the only time the building is honest.",
		"He's kept every chip he ever found. They fill a storeroom. He's never counted them, because then he'd have to decide what they're for."]},
	"cardsharp": {"name": "The Cardsharp", "role": "Enforcer, Cheater's Wheel", "lines": [
		"The Cardsharp plays a wheel with no zero, and keeps his own edge with a deck of cards nobody else may touch.",
		"Every card in his deck is marked, and he'll tell you so. Knowing doesn't seem to help anyone.",
		"He learned on riverboats from a man who claimed to have cheated three kings. He believes two of them.",
		"There is one unmarked card in the deck. He's been looking for it for twenty years. He suspects it's the one he started with."]},
	"accountant": {"name": "The Accountant", "role": "Enforcer", "lines": [
		"The Accountant works for Mr. Vance directly. She dislikes round numbers, outside bets and small talk.",
		"She can total a felt of chips at a glance. She's never wrong. She checks anyway.",
		"She keeps two ledgers: the one Vance reads and the one that's true. They differ by exactly one chip.",
		"The one chip is yours, from your very first night. She's been carrying it forward for you. She hasn't decided why."]},
	"oro": {"name": "Madame Oro", "role": "Enforcer", "lines": [
		"Madame Oro takes a cut every time green comes up. She considers it a tax on luck.",
		"She wears a gold coin on a chain. It's from the first zero she ever bet on, the night she arrived with nothing.",
		"She reads palms for the staff after hours. She's never once told anyone they'd be lucky.",
		"Her own palm, she says, shows a long life in a building that falls down. She bought shares in a demolition firm."]},
	"vic": {"name": "Vic \"The Rake\"", "role": "Enforcer", "lines": [
		"Vic freezes your biggest chip because, in his words, a stack that big is asking for it.",
		"He earned the nickname as a croupier, for how fast he could rake a losing table clean.",
		"He reports every loss to Mr. Vance in person, standing up, hat in hand. Vance has never once looked up.",
		"Vic keeps a list of every player who beat him. Yours is the only name he wrote in ink."]},
	"sal": {"name": "Big Sal", "role": "Enforcer", "lines": [
		"Big Sal calls the spins at her table. On a called spin, nobody bets. Nobody argues, either.",
		"She was the Ace's first doorwoman. She threw out a senator, two bishops and Mr. Vance, before he owned the place.",
		"She has a whistle she blows when someone tries to bet on a called spin. It's been blown nine times. She remembers each one.",
		"Vance hired her out of fear. She took the job out of curiosity. She's still curious."]},
	"duchess": {"name": "The Duchess", "role": "Enforcer", "lines": [
		"The Duchess finds piles of chips vulgar. Spread them out, darling, or pay for it.",
		"Her title is real, from a country that no longer exists. She lost the country at baccarat.",
		"She dresses for a ball every night. The ball has never been held. She's not sure it ever will be.",
		"She's been courting Countess Ilsa by letter for forty years. They live two floors apart. Neither has knocked."]},
	"tempo": {"name": "Miss Tempo", "role": "Enforcer", "lines": [
		"Miss Tempo plays to a beat. Miss one, and the band stops playing for you.",
		"She was the Ace's bandleader until the band was let go. She still counts in the house band before every spin.",
		"The metronome on her table belonged to her drummer. It's been running, unwound, for eleven years.",
		"The band wasn't let go. They're upstairs, still playing, in a room Vance had soundproofed. She plays the night shift."]},
	"timekeeper": {"name": "The Timekeeper", "role": "Enforcer", "lines": [
		"The Timekeeper makes every tick cost you. He's never been late, or early, or anything else.",
		"Every clock in the building is set by his pocket watch. The watch is set by nothing at all.",
		"He has calculated the exact second the Ace will close for good. It's written on a card in his breast pocket.",
		"He's crossed the time out and rewritten it four times. Each time a player beat him. You're the fifth."]},
	"ilsa": {"name": "Countess Ilsa", "role": "Enforcer", "lines": [
		"Countess Ilsa won't allow the same bet twice. She finds repetition dreadfully dull.",
		"She's never worn the same dress twice in the Ace. She has worn the same shoes for thirty years.",
		"She arrived on a train with a single suitcase and a letter of introduction from a duke. The duke has never been found.",
		"She answers every one of the Duchess's letters. She just never sends them. They fill three trunks."]},
	"juggler": {"name": "The Juggler", "role": "Enforcer", "lines": [
		"The Juggler shuffles your balls about mid-table. Watch them. No, the other ones.",
		"He came with the Ringmaster's circus. When it folded, he was the only one Vance kept.",
		"He has never once dropped a ball. He's terrified of the day he does.",
		"He dropped one, once, the night he met you. You didn't notice. He's been grateful ever since."]},
	"collector": {"name": "The Collector", "role": "Enforcer", "lines": [
		"The Collector minds your balls for you. You'll get them back. Probably.",
		"His cabinet holds a ball from every player who ever sat at his table, tagged with a name and a date.",
		"He gives every ball back, polished, every time. He keeps the tags.",
		"He's looking for one particular ball, the one the Ballmaker made the night the old owner lost. He thinks someone carries it without knowing."]},
	"inspector": {"name": "The Inspector", "role": "Enforcer", "lines": [
		"The Inspector says he's from the gaming commission. Keep your chips in the middle of the squares, please.",
		"There is no record of him at the gaming commission. There is no record of the gaming commission he names.",
		"He has inspected the Ace every week for nine years and filed a report every time. Nobody knows where they go.",
		"They go to Auntie Mei. He's her brother. The reports are how she knows exactly what Vance is hiding."]},
	"velvet": {"name": "Velvet", "role": "Enforcer, upstairs", "lines": [
		"Upstairs, Velvet doesn't count chips. She watches them leave.",
		"She runs the Velvet Lounge, which was named after her, not the other way round.",
		"She was a player once, the best the Ace had seen. Vance offered her the lounge instead of paying out.",
		"She still has the winning ticket in her purse, uncashed. She takes it out when the lounge is empty, just to look at it."]},
	"kline": {"name": "Mr. Kline", "role": "Enforcer, upstairs", "lines": [
		"Mr. Kline is a busy man. Four spins. Make them count.",
		"He's Vance's lawyer, accountant and alibi. He bills for all three at once.",
		"His watch runs four minutes fast, on purpose, so he's never the one kept waiting.",
		"He drew up the papers the night the Ace changed hands. He kept a copy with a clause nobody read."]},
	"auditor": {"name": "The Auditor", "role": "Enforcer, upstairs", "lines": [
		"The Auditor reviews your arrangements. Until he's done, they don't exist.",
		"He audits the Ace for the bank that holds its debts. The Ace has a great many debts.",
		"He has never found an error he couldn't explain. He's found plenty he chose not to.",
		"The bank stopped sending him years ago. He keeps coming because no one else would notice if the numbers were wrong."]},
	"montague": {"name": "Silk Montague", "role": "Enforcer, upstairs", "lines": [
		"Silk Montague skims a little off the top. It's how the lights stay on, dear.",
		"He started as a coat-check boy and skimmed his way to the second floor, a cufflink at a time.",
		"Every chip he skims, he logs in a little book. He's never spent a single one.",
		"The skim pays the staff's wages when Vance forgets to, which is most months. Montague would deny this under oath."]},
	"winter": {"name": "Mr. Winter", "role": "Enforcer, upstairs", "lines": [
		"Mr. Winter doesn't care for red. Red's a warm colour.",
		"His table is kept cold enough to see your breath. He says it keeps players honest. Mostly it keeps them brief.",
		"He used to bet red, every spin, like Auntie Mei. He stopped the night he lost his house on it.",
		"He still keeps one red chip in his glove. He takes it out when he thinks nobody's watching, to warm his hand."]},
	"owner": {"name": "Mr. Vance", "role": "The Owner", "lines": [
		"Mr. Vance owns the Gilded Ace: the wheels, the felt, the rules and, he'd say, everyone in it.",
		"He won the building at cards, in a single night, from a man named Wei. He has never sat at a card table since.",
		"He keeps the old owner's chair in his office, empty. He says it reminds him what losing looks like.",
		"He knows Uncle Wei comes back every night. He's told the staff to let him. He's been waiting thirty years for someone to win the Ace back the honest way."]},
}


## How many of `who`'s lore pieces `meetings` meetings unlock (0..4).
static func unlocked(meetings: int) -> int:
	var n := 0
	for m in MEETINGS:
		if meetings >= m:
			n += 1
	return n


## The meeting count that unlocks the next piece (-1 when all four are known).
static func next_at(meetings: int) -> int:
	for m in MEETINGS:
		if meetings < m:
			return m
	return -1


# --- Endings ---------------------------------------------------------------------------------------
## A won run closes with two lines from Wei and Mei: one about how you won (the run's build, from
## core/builds.gd), one about where (the wheel).

const ENDING_BUILD := {
	"columns": ["Uncle Wei", "One column, stacked to the ceiling. Vance's carpenters will be measuring it for weeks."],
	"dozens": ["Auntie Mei", "Twelve numbers at a time. Sensible. Like a woman who can count."],
	"all_red": ["Auntie Mei", "Every red on the felt. I've never been prouder, and I've been very proud."],
	"all_black": ["Uncle Wei", "Black, always black. Tell Mei I said so. Twice."],
	"even_money": ["Auntie Mei", "Even money, spin after spin. Slow, safe and very, very rich."],
	"straights": ["Uncle Wei", "A few numbers stacked sky-high. Every time one hit, the croupier needed a sit-down."],
	"areas": ["Auntie Mei", "A little neighbourhood of numbers, all lifting each other. That's how families work too."],
	"zero": ["Uncle Wei", "You took the house's own pocket and made it yours. Vance won't sleep tonight."],
	"wheel_sector": ["Auntie Mei", "You played the wheel, not the felt. Hardly anyone sees that. You did."],
	"": ["Uncle Wei", "A bit of everything, and all of it worked. No one will copy that, because no one understands it."],
}

const ENDING_WHEEL := {
	"french": ["Auntie Mei", "The French wheel, where everybody starts. You'll remember tonight longer than they will."],
	"european": ["Uncle Wei", "The European wheel. One zero, fair as Vance gets. And you beat it fair."],
	"american": ["Auntie Mei", "Three zeros and you still walked out ahead. They'll put that wheel in a museum."],
	"mini": ["Uncle Wei", "Twelve numbers. Small wheel, big night."],
	"twin": ["Auntie Mei", "Two balls, two Twins, one winner. You."],
	"crooked": ["Uncle Wei", "The Mechanic's crooked wheel, and you read it straighter than he built it."],
	"carousel": ["Auntie Mei", "The Carousel's still spinning. Let it. We're going home."],
	"no_zero": ["Uncle Wei", "The Cheater's Wheel. No zero, and still the house couldn't catch you."],
}


## The two closing lines for a won run, as dialogue lines ({speaker, text, mood}). `builds` are the
## builds the run made (Builds.found_in); the first one names it, none gives the "a bit of everything" line.
static func ending(builds: Array, wheel: String) -> Array:
	var b: String = ""
	for id in builds:
		if ENDING_BUILD.has(id):
			b = id
			break
	var out := []
	for pair in [ENDING_BUILD[b], ENDING_WHEEL.get(wheel, ENDING_WHEEL.european)]:
		out.append({"speaker": pair[0], "text": pair[1], "mood": "smile"})
	return out


# --- The Enforcer comic -------------------------------------------------------------------------
## The Enforcer comic's third panel (scenes/ui/comic.gd): Wei and Mei's word for each Enforcer's table: [who speaks, line].
const COMIC_ADVICE := {
	"twins": ["Mei", "Two balls, one counts. Spread your chips so either ball can find you."],
	"mechanic": ["Wei", "His fat pockets wander. Don't marry one number tonight."],
	"ringmaster": ["Mei", "The hot arc runs backwards. Read it before you chase it."],
	"bookie": ["Wei", "Every win pays one less. Long shots feel it least."],
	"sweeper": ["Mei", "Zero takes a fifth. Cover zero, or bank early."],
	"cardsharp": ["Wei", "The last number is marked. Move off it every spin."],
	"accountant": ["Mei", "No outside bets. Corners and streets will have to do."],
	"oro": ["Wei", "Every zero costs a tenth. A chip on zero is cheap insurance."],
	"vic": ["Mei", "He freezes your biggest chip. Let the others carry tonight."],
	"sal": ["Wei", "Every third spin is his. Lay a good spread before it comes."],
	"duchess": ["Mei", "Piles pay half here. Keep every stack under three."],
	"tempo": ["Wei", "A blank spin costs you. Cover more, even if it's thinner."],
	"timekeeper": ["Mei", "The payment grows every spin. Score early, not late."],
	"ilsa": ["Wei", "No encores. Have two layouts and swap between them."],
	"juggler": ["Mei", "Your bag is shuffled. Trust your felt, not your order."],
	"collector": ["Wei", "Your two best balls are held. Lean on your chips."],
	"inspector": ["Mei", "No inside bets. Dozens, columns and colours tonight."],
	"velvet": ["Wei", "Your hand is short. Make every chip count."],
	"kline": ["Mei", "Four spins only. No warming up."],
	"auditor": ["Wei", "Your House Rules are off. Only your chips and balls are left."],
	"montague": ["Mei", "He skims every spin. You'll need a bigger margin."],
	"winter": ["Wei", "Red runs cold. Black and the outside are warmer."],
	"owner": ["Mei", "This is it. Everything you've learned, all at once."],
}


## Should the comic show for `who` now? Only before the first meeting is counted, with the setting on.
static func comic_wanted(profile, who: String) -> bool:
	return preload("res://core/content.gd").ENFORCERS.has(who) and profile.settings.get("comics", true) and profile.meetings(who) == 0
