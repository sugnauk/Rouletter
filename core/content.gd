extends RefCounted
## All content and balance numbers.
## Originality guard: every entry carries a `note` on why it is roulette-specific.
## Before adding an item, check it is not a reskin of a Balatro joker, enhancement or seal.
## `unlock` (wheels, vendors, features, kits, table styles): Marker cost in the Pawn Shop.
## `tier` (chips, upgrades, House Rules, balls): how plain it is, 0 = plainest. These are never
## locked; a higher tier only turns up less often on the early nights (tier_weight).

# --- Run structure ------------------------------------------------------------------
const NIGHTS := 4
const TABLE_NAMES := ["Floor", "High Roller", "Enforcer"]
const TABLE_NAMES_ACT2 := ["Private Room", "Velvet Room", "Enforcer"]
const ACT2_NIGHTS := 8                  ## Act II runs go on upstairs for nights 5-8
## Take target of each night's first table (three tables a night: Floor, High Roller, Enforcer).
## (Three nudges a table make most spins score, so these ask for a build, not a lucky ball.)
## One good number on night 1, twenty-five thousand by night 7, the run's million-Take goal around
## night 8. After that payments keep climbing x3 a night, steep but playable: a solid build keeps up
## for a while. The towering numbers (quadrillions by night 14, e-notation by 17 or 18) are what
## a perfect build's spins reach, not what the tables ask.
const FIRST_TARGET := 32.0
const NIGHT_TARGETS := [32.0, 252.0, 624.0, 2080.0, 3510.0, 7290.0, 25740.0, 200000.0, 600000.0, 1600000.0]
## Building up pays off: levels compound, a crowded square lifts every chip on it, and a
## crowded neighbourhood lifts the chips in it. These are what carry a build up the wall.
## Each kicks in once you've committed: levels compound past level 3, a stack counts from three
## chips on a number, a neighbourhood from four chips touching it.
const LEVEL_COMPOUND := 1.1          ## a permanent number chip pays x1.1 more per level past 3 (on top of the level itself)
## (Only chips on single numbers compound: straight bets are the backbone of a big build.)
const COMPOUND_FROM := 3             ## levels past this compound (chip payouts and multiplier chips)
const STACK_STEP := 1.15             ## with 3+ chips of yours on a number: x1.15 to each per other chip there
const STACK_FROM := 2                ## (other chips needed on the number)
const NEIGHBOUR_STEP := 1.06         ## with 4+ chips of yours on the numbers right next to it (above, below, left, right): x1.06 per chip
const NEIGHBOUR_FROM := 4
const TOWER_STEP := 0.5              ## Tower: chips on its number x(1 + 0.5 per chip there), per level
const CAPTAIN_BONUS := 3.0           ## Block Captain: +3 Take per chip of yours touching its number, per level
const PACKED_STEP := 0.1             ## Packed House: Take x(1.1) per chip of yours touching the ball's number...
const PACKED_LEVEL_STEP := 0.05      ## ...+0.05 to that step per level above 1 (x1.15, x1.2...)
const PACKED_CAP := 12               ## ...counting at most this many chips
const WALL_GROWTH := 3.0      ## each night past the table above asks this much more...
const WALL_ACCEL := 1.2       ## ...and that step grows by this much each night after
const TABLE_GROWTH := 1.45    ## (the old flat curve's step: kept for tools)
const SPINS := 6
const TWIN_MULT := 3.0                  ## Twin Ball: both balls in one pocket
const ARC_LEN := 7                      ## Carousel: pockets in the hot arc...
const ARC_STEP := 5                     ## ...how far it moves after each spin...
const ARC_MULT := 2.0                   ## ...and what a ball inside it does to the spin
const CROOKED_FAT := 4                  ## Crooked Wheel: fat pockets per table...
const CROOKED_WIDTH := 3                ## ...and how much wider they are
const UPSTAIRS_SPINS := 7               ## Act II tables (the floor above) and endless: room to hunt numbers
## Betting chips: a fresh hand every spin (run_table.gd). Inside chips go on numbers and line
## bets, outside chips on the boxes, wild chips anywhere. Unplaced chips are gone after the spin.
const NUDGES := 3                      ## nudges a table: after the ball lands, shift it a pocket for each
const NUDGE_WORTH := 0.08              ## what a nudge kept is worth to auto-spin and the bots, as a share of what's still to pay
const NUDGE_MULT := 0.25               ## Thumb on the Rail: Take per pocket nudged
const COOL_STEP := 0.15                ## Cool Head: Take per nudge still in hand
const HAND_START := {"inside": 4, "outside": 4, "wild": 0}
const HAND_MAX := 8                     ## inside or outside chips per hand, at most (Cage buys stop here)
const HAND_PRICE := 4                   ## the Cage's +1 INSIDE / +1 OUTSIDE: $4...
const HAND_PRICE_STEP := 2              ## ...+$2 for each one of that kind bought before
const HOARD_X := 3                      ## Chip Leader and Whale read the hand (6-19), x3 to match the old stack
const START_CASH := 4
const CLEAR_CASH := [3, 4, 6]            ## base cash for clearing each table type
const CLEAR_CASH_STEP := 1               ## ...plus this much per night after the first, so pay keeps pace with prices
const CASH_PER_SPIN_LEFT := 1
const COMPS_PER := 5                     ## +$1 per $5 held when a table clears...
const COMPS_MAX := 5                     ## ...up to $5
const RELIC_SLOTS := 5
const REROLL_BASE := 2
const RELOCATE_PRICE := 2
const CONVERT_PRICE := 3                ## Cashier trade-in: swap a placed chip for a related one
const PRESS_STEP := 0.25                ## press your luck: the nth press must score n x this share of the payment
const EARLY_CLEAR_SPINS := 3            ## clear with this many balls left to pick a bonus
## Build directions for the opening pick (one chip or rule from each of three of these).
const DIRECTIONS := {"numbers": "Numbers", "outside": "Outside bets", "even": "Even money",
	"inside": "Inside bets", "zero": "Zeros", "multiplier": "Multipliers", "cash": "Cash"}
const SELL_SHARE := 0.5
const SELL_PER_LEVEL := 1                ## a levelled chip sells for +$1 per level above 1...
const SELL_LEVEL_MAX := 6                ## ...up to +$6

# --- Vendors (windows in the Cage) ---------------------------------------------------------
## Each vendor sells different things and takes a different currency:
##   "cash"  - dollars, as usual
##   "take"  - spare Take: what you scored past each payment
##   "ball"  - one ball out of your bag, for good (the Pit Boss's back room)
const VENDORS := {
	"cashier": {"job": "deepen your build", "name": "Cashier", "currency": "cash", "unlock": 0,
		"blurb": "Chips, and moving or trading the chips on your felt. Cash only, fair prices.", "desc": "Chips for cash.",
		"note": "The casino cage: the one window that deals in money."},
	"pit_boss": {"job": "the rules", "name": "Pit Boss", "currency": "take", "unlock": 0,
		"blurb": "Sells House Rules for spare Take. Every rule you own raises his price. His best one is in the back room: it costs a ball from your bag, for good.", "desc": "House Rules for spare Take, and a back-room rule for one of your balls.",
		"note": "The pit boss sets table rules and is paid in what you won past the payment, not cash."},
	"dealer": {"job": "invest in the run", "name": "Dealer", "currency": "take", "unlock": 0,
		"blurb": "Trades favours for spare Take: whatever you scored past the payment.", "desc": "Favours and perks, paid in spare Take.",
		"note": "Croupiers trade in tokes and favours; here the currency is your surplus."},
	"ballmaker": {"job": "the balls you throw", "name": "Ballmaker", "currency": "cash", "unlock": 0,
		"blurb": "Sells balls for your bag and engraves the ones you have.", "desc": "Balls for your bag, and engravings for them.",
		"note": "A croupier's balls are matched and weighed; his are made to misbehave."},
	"tailor": {"job": "felt upgrades", "name": "Tailor", "currency": "cash", "unlock": 0,
		"blurb": "Sews upgrades into the felt itself. They belong to a square or box, not a chip, and stay there all run.", "desc": "Felt upgrades for cash: they sit on the felt, not on a chip.",
		"note": "Casino felt is cut and sewn by hand; this one works a few extras into the cloth."},
	"fence": {"job": "cheap gambles", "name": "Fence", "currency": "cash", "unlock": 2,
		"blurb": "Chips at half price. They fell off a truck, and every one has a flaw.", "desc": "A Cage window selling chips at half price. Every one is cracked, hot or sticky.",
		"note": "Stolen or doctored chips: cheap, but never quite right."},
}
## The Dealer is paid in spare Take: what you scored past each payment. Prices scale with the
## night (x this night's first target / Night 1's).
const FAVOURS := {
	"extra_spin": {"name": "Extra Spin", "icon": "respin", "price": 4,
		"desc": "+1 ball at the next table."},
	"fat_stack": {"name": "Wild Hand", "icon": "stack", "price": 3,
		"desc": "+2 wild chips in every hand at the next table.", "more": "Wild chips go on any bet."},
	"head_start": {"name": "Head Start", "icon": "momentum", "price": 6,
		"desc": "Next table starts with 20% already paid."},
}
## Skipping a Floor or High Roller table (never the boss): you give up its Take, its pay and the
## Cage after it, and take one of these small rewards instead. Each table's is rolled ahead, so
## the night map can show it.
const SKIP_REWARDS := {
	"cash": {"name": "Pocket Money", "icon": "cash", "short": "+$%d CASH", "desc": "+$%d cash, right now."},
	"extra_spin": {"name": "Extra Ball", "icon": "respin", "short": "+1 BALL", "desc": "One more ball to throw at %s."},
	"fat_stack": {"name": "Wild Chips", "icon": "stack", "short": "+2 WILD CHIPS",
		"desc": "+2 wild chips in your hand every spin at %s. Wild chips go on any bet."},
	"head_start": {"name": "Head Start", "icon": "momentum", "short": "20% PAID", "desc": "%s starts with 20%% of its payment already made."},
	"free_rerolls": {"name": "Free Rerolls", "icon": "reroll", "short": "2 REROLLS", "desc": "2 free rerolls in your next Cage."},
	"spare": {"name": "Spare Take", "icon": "spin", "short": "+%s SPARE", "desc": "+%s spare Take, right now. The Dealer takes spare Take as payment for his favours."},
}
const BOSS_SWAP_BASE := 4       ## cash to swap tonight's Enforcer in the Cage before them (night 1), +NIGHT_PRICE_STEP a night
const BOSS_SWAP_GROWTH := 2     ## ...and each more swap in the same Cage costs this many times more
const SKIP_CASH := 3            ## Pocket Money: this, plus $1 a night after the first
const SKIP_REROLLS := 2
const SKIP_SPARE := 0.25        ## Spare Take: this share of the skipped table's payment

## Each night is a room of the Gilded Ace with its own light (the backdrop, the night map, the
## table banner). Act I is the four rooms downstairs; upstairs has four more; endless cycles.
const NIGHT_ROOMS := [
	{"name": "The Ground Floor", "art": "ground_floor", "top": "#0c1a14", "low": "#1c2a12", "lamp": "#ffd27a", "accent": "#7fd08a"},
	{"name": "The Velvet Lounge", "art": "velvet_lounge", "top": "#1a0a14", "low": "#3a0e1c", "lamp": "#ff9a8a", "accent": "#ff7a90"},
	{"name": "The Sapphire Room", "art": "sapphire_room", "top": "#08122a", "low": "#14203e", "lamp": "#9ac8ff", "accent": "#7ab4ff"},
	{"name": "The Gold Room", "art": "gold_room", "top": "#14100a", "low": "#2a1e08", "lamp": "#ffcc55", "accent": "#ffd24a"},
	{"name": "The Mezzanine", "art": "mezzanine", "top": "#101424", "low": "#2a1838", "lamp": "#e0b0ff", "accent": "#c79cff"},
	{"name": "The Penthouse Bar", "art": "penthouse_bar", "top": "#0a1418", "low": "#0e2a2c", "lamp": "#8affe8", "accent": "#5fe0d0"},
	{"name": "The Smoke Room", "art": "smoke_room", "top": "#141414", "low": "#2a2420", "lamp": "#ffb070", "accent": "#e8a060"},
	{"name": "The Owner's Office", "art": "owners_office", "top": "#180808", "low": "#2a0a0a", "lamp": "#ff6a4a", "accent": "#ff5a4a"},
]


## Tricks: single-use cards, not chips. The Cashier deals one from Night 3; you hold two at most
## and play them at the table, before a spin. "now": works the moment you play it; otherwise it
## waits on the felt for the next spin.
const TRICKS := {
	"tell": {"name": "The Tell", "price": 4, "now": true,
		"desc": "See where the next ball is heading: the nine pockets around it light up on the felt.",
		"more": "The ball still has to land; it will land in one of them."},
	"sleeve": {"name": "Ace Up the Sleeve", "price": 3, "now": true,
		"desc": "+2 wild chips in your hand, this spin only. Wild chips go on any bet."},
	"hot": {"name": "Hot Square", "price": 4, "aim": true,
		"desc": "Pick a spot on the felt: everything on it pays x3 this spin.",
		"more": "Your betting chips there and any felt chips on it, numbers or outside boxes alike."},
	"double": {"name": "Double Down", "price": 5,
		"desc": "This spin's Take x2."},
	"second": {"name": "Second Chance", "price": 4,
		"desc": "If this spin's ball would miss every bet, it's thrown again (once)."},
}
const TRICK_SLOTS := 2          ## tricks you can hold
const TRICKS_FROM_NIGHT := 2    ## the Cashier deals them from Night 3 (0-based night 2)
const TELL_SPREAD := 4          ## The Tell lights the pocket and this many either side on the wheel
const HOT_SQUARE_MULT := 3.0    ## Hot Square: everything on the chosen spot pays this many times


const VOUCHERS := {
	"comp_card": {"name": "Comp Card", "icon": "perk_comp_card", "rarity": "rare", "price": 10,
		"desc": "+$2 per table cleared, all run."},
	"vip_rack": {"name": "VIP Rack", "icon": "perk_vip_rack", "rarity": "legendary", "price": 13,
		"desc": "+1 House Rule slot, all run."},
	"patience": {"name": "Patience", "icon": "perk_patience", "rarity": "legendary", "price": 16,
		"desc": "+1 ball at every table, all run."},
	"house_credit": {"name": "House Credit", "icon": "perk_house_credit", "rarity": "rare", "price": 12,
		"desc": "Cage cash prices $1 cheaper, all run.", "more": "Never below $1."},
	"loyalty_card": {"name": "Loyalty Card", "icon": "perk_loyalty_card", "rarity": "rare", "price": 11,
		"desc": "+1 free reroll at every Cage, all run."},
	"high_roller_pass": {"name": "High Roller Pass", "icon": "perk_high_roller_pass", "rarity": "rare", "price": 12,
		"desc": "High Roller tables ask 10% less, all run."},
	"night_cap": {"name": "Night Cap", "icon": "perk_night_cap", "rarity": "legendary", "price": 14,
		"desc": "Balls left when you clear pay double cash, all run."},
	"back_room": {"name": "Back Room", "icon": "perk_back_room", "rarity": "legendary", "price": 15,
		"desc": "The Cashier sells 1 more chip every visit, all run."},
	"wild_card": {"name": "Wild Card", "icon": "perk_wild_card", "rarity": "rare", "price": 10,
		"desc": "+1 wild chip in every hand, all run.", "more": "Wild chips go on any bet, inside or outside."},
}
const HIGH_ROLLER_PASS := 0.9
const FAT_STACK := 2   ## Wild Hand: wild chips per spin
const HEAD_START := 0.2
const COMP_CARD_CASH := 2
## Flaws on the Fence's chips (`short` is the badge on the token).
const FLAWS := {
	"cracked": {"name": "Cracked", "short": "CRK", "desc": "Scores half."},
	"hot": {"name": "Hot", "short": "HOT", "desc": "Confiscated the first time a zero hits."},
	"sticky": {"name": "Sticky", "short": "STK", "desc": "Can't be moved or sold once placed."},
}
const FENCE_SHARE := 0.5
const ALWAYS_VENDOR := "cashier"
const FELT_VENDOR := "tailor"           ## always beside the Cashier: felt upgrades have their own window
## A line from each Cage vendor when their window opens: always the first time, now and then after.
## A vendor's word when you buy from them (now and then: see the Cage's spree).
const VENDOR_BARKS := {
	"cashier": ["Pleasure.", "Next.", "Counted. Twice.", "Don't spend it all at once.", "Cash is king."],
	"pit_boss": ["The house thanks you.", "Spend it while you've got it.", "Rules are rules.", "Good choice. For me."],
	"dealer": ["Our secret.", "Quietly does it.", "Consider it dealt.", "Nobody saw a thing."],
	"ballmaker": ["She'll roll true. Mostly.", "Mind the spin.", "Polished it myself.", "Lucky? We'll see."],
	"tailor": ["Measured once, stitched for good.", "Fine work, that.", "It'll wear well.", "Mind my seams."],
	"fence": ["Never saw you.", "No receipts.", "Fell off a truck.", "Pleasure doing business."],
}

const VENDOR_QUIPS := {
	"cashier": ["Cash on the counter. I don't do credit, and I don't do sad stories.",
		"Anything you buy goes on the felt before you leave my window. House policy.",
		"Count it twice. I already did."],
	"pit_boss": ["I don't take dollars. I take what you won past the payment.",
		"The good stuff's in the back. It'll cost you a ball, and you don't get it back.",
		"Every rule you own, the next one costs more. Keeps the floor honest.",
		"Rules are just bets the house already won."],
	"dealer": ["Off shift, I deal in favours. Pay me in Take you didn't need.",
		"Money's loud. Spare Take is quiet. I like quiet.",
		"A spin here, a stack there. Vance never counts what's spare."],
	"ballmaker": ["Ivory's honest. Honest is dull. Mine split, bounce and burst.",
		"One throw, five pockets. Superstition pays, friend.",
		"I engrave too. A number, a lacquer, a lucky seven.",
		"Order matters. First ball in the bag, first ball on the wheel. Shuffle them about, no charge."],
	"tailor": ["Chips come and go. What I sew into the felt stays put.",
		"Pick a square, any square. I'll make it worth landing on.",
		"Your chips sit on my work. Mind the stitching."],
	"fence": ["Half price. Don't ask where they're from.",
		"Some are cracked, some are hot. All of them are cheap.",
		"If the house finds a hot one, it was never mine."],
}
## What the vendors say once they know you (from the 5th meeting; scenes/main.gd memory_line).
## {visits} times you've met them, {runs} runs, {wins} wins, {best} best Take, {wheel} the wheel
## you play most, {night} your furthest night.
const VENDOR_MEMORY := {
	"cashier": ["Visit {visits}. I've started keeping your change in a separate drawer.",
		"Best Take {best}. I wrote it on the wall back here. Don't let it go to your head.",
		"{runs} runs and you still count your cash like it might bite."],
	"pit_boss": ["You again. {visits} visits. The jar on my desk knows your name by now.",
		"Furthest you've got is Night {night}. The rules don't get kinder up there.",
		"{wins} wins. The house noticed. The house always notices."],
	"dealer": ["Back for favour number {visits}? I've stopped counting. I haven't, actually.",
		"I dealt your best night, you know. {best} Take. I remember every chip.",
		"You play {wheel} more than anyone. It's starting to like you."],
	"ballmaker": ["{visits} visits. I've a ball on the lathe with your initials. Not ready yet.",
		"You keep coming back to {wheel}. I keep a spare set polished for it, just in case you ask.",
		"{runs} runs, and you've never once asked how I make them. I respect that."],
	"tailor": ["I've sewn {visits} felts for you. I could do your stitching in my sleep.",
		"I keep a square from your best felt. {best} Take. It's on the board with the famous ones.",
		"Every time you sit at {wheel} the cloth sighs. Happy sigh, I think."],
	"fence": ["You're a regular. {visits} times. Regulars pay the same as everyone. I'm a Fence, not a friend.",
		"{wins} wins and still shopping off the back of a truck. A person after my own heart.",
		"I never forget a face. Yours I see {visits} times, so I've had practice."],
}
const VENDORS_PER_VISIT := 3              ## windows open at each Cage visit: the Cashier, one merchant in rotation, and the Tailor
const RULE_TAKE_PRICE := 6                ## a House Rule costs this much spare Take (scaled by the night, like the Dealer's)...
const RULE_TAKE_STEP := 3                 ## ...plus this much per rule you already own
const MIN_THROWS := 4                     ## the back room never leaves you fewer balls than this a table
const MIN_HAND := 2                       ## the Pit Boss never leaves a hand smaller than this

# --- The Ball Bag ----------------------------------------------------------------------------
## You own a bag of balls (run.balls). Each table throws them in bag order (slot 1 first; the
## player arranges it in the Cage), one
## ball per spin. Every ball lands with a fair roll: no ball steers where it goes. A ball either
## changes what its throw pays ("payout") or lights more pockets ("multi"): each extra pocket
## scores the whole felt again, as if it were its own throw, at a share. See core/balls.gd.
## `share`: the landing pocket's share (multi balls that split); `extra`: the extra pockets' share.
## `tier`: how plain the ball is (0 = plainest). Every ball is in the Ballmaker's pool from the
## first run; higher tiers are just rarer on the early nights (tier_weight).
const BALLS := {
	"ivory": {"icon": "ball:ivory", "name": "Ivory Ball", "family": "plain", "price": 0, "rarity": "common", "tier": 0,
		"desc": "A plain ball: pays whatever your felt pays."},
	"lucky": {"icon": "ball:lucky", "name": "Lucky Ball", "family": "payout", "price": 3, "rarity": "common", "tier": 0,
		"desc": "+$2 every throw, win or lose."},
	"bouncing": {"icon": "ball:bouncing", "name": "Bouncing Ball", "family": "multi", "price": 3, "rarity": "common", "tier": 0, "extra": 1.0 / 3.0,
		"desc": "Also hops to a wheel neighbour, which pays a third."},
	"comet": {"icon": "ball:comet", "name": "Comet Ball", "family": "multi", "price": 4, "rarity": "common", "tier": 0, "extra": 0.25,
		"desc": "The 2 pockets it rolled past also pay a quarter."},
	"twin_balls": {"icon": "ball:twin_balls", "name": "Twin Balls", "family": "multi", "price": 7, "rarity": "rare", "tier": 0, "share": 0.6, "extra": 0.6,
		"desc": "Splits in two: 2 random pockets, each pays 60%."},
	"cue": {"icon": "ball:cue", "name": "Cue Ball", "family": "multi", "price": 4, "rarity": "common", "tier": 0, "extra": 0.5,
		"desc": "The pocket opposite on the wheel also pays half."},
	"mirror_ball": {"icon": "ball:mirror_ball", "name": "Mirror Ball", "family": "multi", "price": 5, "rarity": "common", "tier": 0, "extra": 0.5,
		"desc": "Its mirror number (1 & 36, 2 & 35...) also pays half."},
	"piggy": {"icon": "ball:piggy", "name": "Piggy Ball", "family": "payout", "price": 5, "rarity": "common", "tier": 0,
		"desc": "Saves $2 each miss; its next win pays it all out."},
	"triplets": {"icon": "ball:triplets", "name": "Triplets", "family": "multi", "price": 7, "rarity": "rare", "tier": 2, "share": 0.4, "extra": 0.4,
		"desc": "Splits in three: 3 random pockets, each pays 40%."},
	"gold": {"icon": "ball:gold", "name": "Gold Ball", "family": "payout", "price": 8, "rarity": "rare", "tier": 0,
		"desc": "Its throw's Take x1.5."},
	"glass": {"icon": "ball:glass", "name": "Glass Ball", "family": "payout", "price": 11, "rarity": "legendary", "tier": 0,
		"desc": "Take x3. Breaks after 3 wins (turns plain, +$5)."},
	"avalanche": {"icon": "ball:avalanche", "name": "Avalanche Ball", "family": "payout", "price": 6, "rarity": "rare", "tier": 2,
		"desc": "+25% Take for each ball already thrown this table."},
	"rubber": {"icon": "ball:rubber", "name": "Rubber Ball", "family": "multi", "price": 9, "rarity": "rare", "tier": 2, "extra": 0.25,
		"desc": "Bounces twice: those 2 pockets also pay a quarter."},
	"ripple": {"icon": "ball:ripple", "name": "Ripple Ball", "family": "multi", "price": 7, "rarity": "rare", "tier": 2, "extra": 0.25,
		"desc": "Neighbours pay a quarter; the next two out an eighth."},
	"prism": {"icon": "ball:prism", "name": "Prism Ball", "family": "multi", "price": 9, "rarity": "rare", "tier": 3, "extra": 0.25,
		"desc": "The nearest red and black pockets also pay a quarter."},
	"chain": {"icon": "ball:chain", "name": "Chain Ball", "family": "multi", "price": 6, "rarity": "rare", "tier": 3, "extra": 0.5,
		"desc": "A win lights the next pocket at half, then a quarter..."},
	"scatter": {"icon": "ball:scatter", "name": "Scatter Ball", "family": "multi", "price": 7, "rarity": "rare", "tier": 3, "share": 0.25, "extra": 0.25,
		"desc": "Bursts into 5: 5 random pockets, each pays 25%."},
	"thief": {"icon": "ball:thief", "name": "Thief Ball", "family": "payout", "price": 8, "rarity": "rare", "tier": 3,
		"desc": "Its throw ignores the Enforcer's twist."},
	"ghost": {"icon": "ball:ghost", "name": "Ghost Ball", "family": "multi", "price": 7, "rarity": "rare", "tier": 4, "extra": 1.0,
		"desc": "Misses? Rolls again in full (once a table)."},
	"popcorn": {"icon": "ball:popcorn", "name": "Popcorn Ball", "family": "multi", "price": 13, "rarity": "legendary", "tier": 4, "extra": 0.5,
		"desc": "Each win pops a mini ball at half, up to 3 pops."},
	"firework": {"icon": "ball:firework", "name": "Firework Ball", "family": "multi", "price": 12, "rarity": "legendary", "tier": 5, "extra": 0.25,
		"desc": "3 more numbers in its dozen pay a quarter."},
	"splitter": {"icon": "ball:splitter", "name": "Splitter Ball", "family": "multi", "price": 8, "rarity": "rare", "tier": 2, "extra": 1.0,
		"desc": "Lands on 0? Splits into 2 fresh balls, in full."},
	"relay": {"icon": "ball:relay", "name": "Relay Ball", "family": "multi", "price": 12, "rarity": "legendary", "tier": 3, "extra": 1.0,
		"desc": "A win relaunches it once into a fresh pocket, in full."},
	"bomb": {"icon": "ball:bomb", "name": "Bomb Ball", "family": "multi", "price": 11, "rarity": "legendary", "tier": 5, "extra": 0.5,
		"desc": "Both wheel neighbours pay half; losing bets lose double."},
}
const BAG_SIZE := 6                     ## balls in a new bag (all Ivory)
const BAG_MAX := 6                      ## one ball per throw: a new ball replaces one (older saves may hold more)
const BALL_RARITY_WEIGHT := {"common": 6, "rare": 3, "legendary": 1}
const GLASS_HITS := 3
const GLASS_SHARDS := 5
const PIGGY_SAVE := 2
const LUCKY_BALL_CASH := 2
const CHAIN_MAX := 5
const POPCORN_MAX := 3
const FIREWORK_COUNT := 3
const SNOWBALL_STEP := 0.25
## Enchants: balls arrive from the Ballmaker already enchanted, now and then (one enchant per
## ball, it never comes off). Rarer enchants turn up more on later nights. Several compound:
## they grow every time their ball scores, so a ball kept all run becomes a monster.
## (Saves and code call the field `eng`, from when they were engravings bought separately.)
const ENCHANTS := {
	"number": {"name": "Engraved Number", "rarity": "rare", "price": 7,
		"desc": "A number is carved on it: landing there, Take x3."},
	"seven": {"name": "Sevens Charm", "rarity": "common", "price": 3,
		"desc": "Landing on 7, 17 or 27: +15 Take."},
	"red_lacquer": {"name": "Red Lacquer", "rarity": "common", "price": 3,
		"desc": "On red: Take x1.5. On black: x0.75."},
	"black_lacquer": {"name": "Black Lacquer", "rarity": "common", "price": 3,
		"desc": "On black: Take x1.5. On red: x0.75."},
	"chalk": {"name": "Chalk Mark", "rarity": "common", "price": 3,
		"desc": "Marks where it lands: a later ball near it, +8 Take."},
	"rabbit": {"name": "Rabbit's Foot", "rarity": "rare", "price": 6,
		"desc": "Your straight bet's wheel neighbours also pay half."},
	"horseshoe": {"name": "Horseshoe", "rarity": "rare", "price": 5,
		"desc": "Its first miss at each table: +1 ball."},
	"crest": {"name": "House Crest", "rarity": "common", "price": 3,
		"desc": "+$1 for each bet its throw wins."},
	"kiss": {"name": "Kissed for Luck", "rarity": "common", "price": 3,
		"desc": "Take x1.25 (x1.5 if it's the table's first throw)."},
	"oiled": {"name": "Oiled", "rarity": "rare", "price": 5,
		"desc": "On a miss it rolls on into a neighbour (once a table)."},
	"seam": {"name": "Split Seam", "rarity": "rare", "price": 5,
		"desc": "Splits once a table: a random pocket scores at half."},
	"weighted": {"name": "Weighted", "rarity": "common", "price": 3,
		"desc": "The Enforcers can't touch it."},
	"golden_touch": {"name": "Golden Touch", "rarity": "common", "price": 4,
		"desc": "+3 Take per chip of yours on the number it lands on."},
	"lucky_zero": {"name": "Lucky Zero", "rarity": "common", "price": 4,
		"desc": "Landing on a zero: +20 Take and +$5."},
	"midas": {"name": "Midas", "rarity": "common", "price": 4,
		"desc": "+$2 for each bet its throw wins."},
	"straight_shooter": {"name": "Straight Shooter", "rarity": "rare", "price": 6,
		"desc": "Straight-up bets it wins pay double."},
	"compound": {"name": "Veteran", "rarity": "rare", "price": 6,
		"desc": "Take +10% for every win it's scored this run."},
	"gilded_ball": {"name": "Gilded Ball", "rarity": "rare", "price": 6,
		"desc": "Lands on your chip: that chip gains a level."},
	"fever": {"name": "Fever", "rarity": "legendary", "price": 9,
		"desc": "Take x1.5, x1.5 again per scoring throw in a row."},
	"echo": {"name": "Reverb", "rarity": "rare", "price": 7,
		"desc": "Its throw's Take scores again at half: x1.5."},
	"hex": {"name": "Hex", "rarity": "rare", "price": 5,
		"desc": "Slips past the Enforcer's twist."},
	"crowd": {"name": "Crowd Favourite", "rarity": "rare", "price": 6,
		"desc": "Take x1.1 per chip of yours next to the number it lands on."},
	"royal": {"name": "Royal", "rarity": "legendary", "price": 11,
		"desc": "Every multiplier on its throw counts x1.5 more."},
	"infinity": {"name": "Infinity", "rarity": "legendary", "price": 10,
		"desc": "Take x1.15 for every win it's scored this run. Forever."},
	"on_fire": {"name": "On Fire", "rarity": "rare", "price": 7,
		"desc": "Take x2, +0.5 per hit at this table. A miss puts it out."},
	"jackpot_charm": {"name": "Jackpot Charm", "rarity": "legendary", "price": 10,
		"desc": "Take x3; x10 if your straight-up bet hits."},
}
const ENGRAVINGS := ENCHANTS   ## (the old name: saves and older code)
const ENCHANT_CHANCE := 0.25          ## a Ballmaker ball's chance to arrive enchanted on night 1...
const ENCHANT_CHANCE_STEP := 0.03     ## ...rising this much a night...
const ENCHANT_CHANCE_MAX := 0.45      ## ...up to this
const GOLDEN_TOUCH := 3.0
const FIRE_MULT := 2.0      ## On Fire: a lit ball's Take x2...
const FIRE_STEP := 0.5      ## ...+0.5 for each throw it has scored at this table
const LUCKY_ZERO_TAKE := 20.0
const LUCKY_ZERO_CASH := 5
const MIDAS_CASH := 2
const ENCH_COMPOUND_STEP := 0.1
const FEVER_MULT := 1.5
const FEVER_MAX := 6                  ## Fever stacks at most this many times
const ECHO_MULT := 1.5
const ENCH_CROWD_STEP := 1.1
const ROYAL_MULT := 1.5
const INFINITY_STEP := 1.15
const CHARM_MULT := 3.0
const CHARM_STRAIGHT := 10.0


## How likely a rarity of enchant is on `night` (rare and legendary grow more common late).
static func enchant_weight(rarity: String, night: int) -> float:
	match rarity:
		"rare":
			return 2.0 + 0.5 * night
		"legendary":
			return 0.25 + 0.2 * night
	return 6.0


const SEVENS := [7, 17, 27]
const SEVEN_BONUS := 15.0
const NUMBER_MULT := 3.0
const LACQUER_UP := 1.5
const LACQUER_DOWN := 0.75
const CHALK_BONUS := 8.0
const CHALK_RANGE := 2
const RABBIT_SHARE := 0.5
const KISS_MULT := 1.25
const KISS_FIRST := 1.5
const SEAM_SHARE := 0.5
const BALLMAKER_BALLS := 3            ## balls on the Ballmaker's counter (some arrive enchanted)
const BALLMAKER_ENGRAVINGS := 0       ## (enchants come on the balls now)
const JUGGLE_SHARE := 0.5               ## The Juggler: extra pockets score half
const COLLECTOR_TAKES := 2              ## The Collector holds your best balls as a deposit

# --- Effect numbers -------------------------------------------------------------------
const LINK_SHARE := 0.25
const RED_STREAK_STEP := 0.10
const RENT_CONTROL_CUT := 0.10
const WILDCARD_BONUS := 15.0
const HOT_HAND_MULT := 4.0
const SIGNATURE_RANGE := 3
const SIGNATURE_BONUS := 0.5
const ZERO_TAX := 0.10
const BRIDGE_PER_NUMBER := 3.0            ## Bridge: +Take per number its bet covers
const COMPOUND_STEP := 0.1               ## Compound Interest: any win +10% per level
## Cluster chips go on one kind of inside line bet: flag -> bet type.
const LINE_FLAGS := {"split_only": "split", "street_only": "street", "corner_only": "corner", "sixline_only": "line"}
const LANDSLIDE_CAP := 16
const COMPOUNDING_CAP := 8
const SNOWBALL_CAP := 12
const BELL_STEP := 0.25                  ## Jackpot Bell: x(1 + 0.25 per level) when it rings
const WAR_CHEST_PER := 30.0              ## War Chest: x(1 + cash/30) per level
const KINGMAKER_STEP := 0.5               ## Kingmaker: +0.5 per level past the first
const KINGMAKER_MULT := 1.5               ## Kingmaker: the spin's Take x1.5 when it hits, x1.5 more per level
const ACE_MULT := 2.0                     ## Ace of Spades: x2 when it hits...
const ACE_STEP := 1.0                     ## ...and +1 more per level
const MOMENTUM_STEP := 0.25               ## Momentum: +25% per scoring spin in a row

# --- Meta ------------------------------------------------------------------------------
## Marker grades: the difficulty ladder. Winning at a grade opens the next. Each grade keeps
## every twist of the grades below it.
const GRADES := [
	{"name": "House Stakes", "desc": "The standard goal."},
	{"name": "Short Hand", "desc": "1 fewer outside chip in every hand."},
	{"name": "Tight Cage", "desc": "Everything sold for cash in the Cage costs $1 more."},
	{"name": "Heavy Payments", "desc": "Every payment is 10% bigger."},
	{"name": "Cracked Luck", "desc": "From night 2, each night one of your permanent chips cracks (scores half)."},
	{"name": "Fast Tables", "desc": "High Roller and Enforcer tables have one spin fewer."},
	{"name": "Mean Enforcers", "desc": "Enforcer tables ask 10% more."},
	{"name": "One Window", "desc": "Only the Cashier works the Cage."},
	{"name": "Vance's Own Stakes", "desc": "Every payment is a further 10% bigger. Mr. Vance's personal table."},
]
## House Rules that level up: buying one you already own raises its level instead of taking a
## slot. A multiplying rule multiplies again per level (x1.5 -> x2.25 -> x3.38); a payout rule
## adds its bonus again per level; safety, money and bridge rules grow their bonus.
## Every House Rule levels when you buy it again.
const LEVELLING_RULES := [
	"la_partage", "red_streak", "rent_control", "thirteen", "en_prison", "hot_hand", "dealer_signature", "split_decision", "sevens",
	"satin_gloves", "last_call", "comped", "insurance", "high_society", "black_tie", "zero_tolerance", "bankroll", "compound_interest",
	"double_down", "corner_office", "big_spender", "patron", "late_bloomer", "veterans", "momentum", "outside_connection", "inside_track",
	"colour_coded", "sals_whistle", "oros_coin", "accountants_book", "velvet_rope", "klines_watch", "crowd_pleaser", "purist", "high_rise",
	"encore", "second_wind", "standing_ovation", "house_odds", "high_stakes", "rainy_day", "soft_touch", "thumb_on_the_rail", "cool_head"
]
const RULE_LEVEL_PRICE_STEP := 3      ## each level a rule already has adds this to its price
const AUTOSPIN_NIGHT := 0               ## AUTO spin is there from the first night (once the guided night is over)
const GOAL_GRADE_STEP := 0.25            ## each grade adds 25% to the run's Take goal
const MARKER_GRADE_STEP := GOAL_GRADE_STEP

## Every run chases a Take goal: score this much in all (every table's Take counts) and the run
## is won. It's tuned to arrive around night 10; after it the run plays on, every table asking
## more than the last, until one beats you (endless runs never stop at all).
const GOAL_ACT1 := 1000000.0
const GOAL_ACT2 := 5000000.0             ## Act II (the Floor Above's high-stakes run) aims higher
const GOAL_NIGHTS := 10                  ## about how many nights a winning run takes (shown in hints)
const MARKERS_PER_NIGHT := 1
const MARKERS_VICTORY := 3

# --- Chips (permanent; bought in the shop, placed at a table) -------------------------
## Chips whose special effect works with the ball on their number or on one touching it (their
## odds still need the number itself). Landlord, Block Captain, Green Thumb and the "near" triggers
## do the same. (On its own number alone an effect came up 1 spin in 37: it felt like luck.)
const NEAR := {"croupier": 1, "penny": 1, "snowball": 1, "landslide": 1, "ledger": 1, "deep_pockets": 1, "chip_leader": 1,
	"full_felt": 1, "collector": 1, "keystone": 1, "echo": 1, "kingmaker": 1, "fractal": 1}
const WIND_UP_CAP := 20
const CHIPS := {
	"perm": {"name": "Keeper", "desc": "Ball lands on its bet: pays the bet's odds x its level.", "more": "Stays on the felt all run; it is never lost like a betting chip.",
		"price": 3, "tier": 0, "any_bet": true,
		"note": "The core idea: a bet that is never collected."},
	"magnet": {"name": "Magnet", "desc": "Ball lands next to it on the felt: it hops there and pays.", "more": "It moves onto the ball's number for the rest of the run. Next to = directly above, below, left or right.",
		"price": 5, "tier": 0,
		"note": "Uses the physical 3xN felt layout only a roulette table has."},
	"compounding": {"name": "Compounding", "desc": "Every spin, win or lose: it gains a level (up to 8).", "more": "Levels last the rest of the run.",
		"price": 6, "tier": 0,
		"note": "'Let it ride' on a bet nobody ever collects."},
	"croupier": {"name": "Croupier", "desc": "Ball on or near it: +1 Take per bet chip lost, per level.", "per": "level", "more": "Near = directly above, below, left or right on the felt. Counts the betting chips you lose on that same spin.",
		"price": 3, "tier": 0,
		"note": "The rake sweeping the losers off the layout, paid to you."},
	"wildcard_zero": {"name": "Wildcard Zero", "desc": "Ball lands on 0: +15 Take; losing outside bets cost no Take.", "per": "stack", "more": "Normally every losing bet comes off the spin's Take.",
		"price": 8, "tier": 0, "zero_only": true,
		"note": "Targets the green pockets, the literal source of the house edge."},
	"mint": {"name": "Mint", "desc": "Every spin, win or lose: +$1 per level.", "per": "level",
		"price": 4, "tier": 0,
		"note": "A comp from the pit for staying at the table."},
	"respin": {"name": "Respin", "desc": "Ball lands on it: +1 ball at this table.", "per": "stack",
		"price": 7, "tier": 0,
		"note": "Buys time against the payment clock."},
	"ledger": {"name": "Ledger", "desc": "Ball on or near it: chips next to the ball gain a level.", "per": "stack", "more": "Near = directly above, below, left or right on the felt. Levels last the rest of the run.",
		"price": 7, "tier": 2,
		"note": "Growth spreads along felt neighbours, the same geometry splits and corners use."},
	"collector": {"name": "Collector", "desc": "Ball on or near: +1 Take per level in its dozen or column.", "per": "stack", "more": "Near = directly above, below, left or right on the felt. Adds up the levels of your other chips on single numbers that share its dozen or its column.",
		"price": 6, "tier": 2,
		"note": "Pays off roulette's own groupings when you crowd them."},
	"bridge": {"name": "Bridge", "desc": "Its line wins: +3 Take per number on the line, per level.", "per": "level",
		"price": 3, "tier": 0, "line_only": true,
		"note": "Lives on the felt's lines, the inside bets only a roulette layout has."},
	"mirror": {"name": "Mirror", "desc": "Also pays its odds when the ball lands on its mirror number.", "more": "Mirror = the same distance from the far end: 1 & 36, 2 & 35, 18 & 19.",
		"price": 7, "tier": 0,
		"note": "Uses the numbering of the layout itself: every number has a twin at the other end."},
	"porch_light": {"name": "Porch Light", "desc": "Ball lands next to it on the wheel: pays half its odds.", "more": "Half of 35 to 1 x its level: 17.5 Take per level.",
		"price": 9, "tier": 0,
		"note": "Rewards the wheel's physical order, not the felt's: the 'neighbours' gamblers chase."},
	"black_cat": {"name": "Black Cat", "desc": "Ball lands on black: +1 Take per chip on black, per level.", "per": "level", "more": "Counts your chips on black numbers, itself always included.",
		"price": 3, "tier": 0,
		"note": "Superstition turned upside down: the black numbers bring the luck."},
	"penny": {"name": "Lucky Penny", "desc": "Ball on or near it: +$2 per level.", "more": "Near = directly above, below, left or right on the felt.", "per": "level",
		"price": 3, "tier": 0,
		"note": "A coin that pays the gambler, not the house."},
	"snowball": {"name": "Snowball", "desc": "Ball on or near it: it gains a level (up to 12).", "per": "stack", "more": "Near = directly above, below, left or right on the felt. Levels last the rest of the run.",
		"price": 7, "tier": 0,
		"note": "'Let it ride', but only when it wins."},
	"street_light": {"name": "Street Light", "desc": "Another number in its street wins: +3 Take per level.", "per": "level", "more": "Street = the row of 3 numbers it sits in. Its own number doesn't fire it.",
		"price": 5, "tier": 0,
		"note": "Lights up the three-number street a straight bet sits in."},
	"red_herring": {"name": "Red Herring", "desc": "Ball lands on red: +1 Take per chip on red, per level.", "per": "level", "more": "Counts your chips on red numbers, itself always included.",
		"price": 4, "tier": 0,
		"note": "The Black Cat's cousin, for the other colour."},
	"jar": {"name": "Jackpot Jar", "desc": "Each miss: +1 level. Ball lands on it: pays, then resets.", "more": "It pays its odds x its level (35 per level), then drops back to level 1. Levels last until it pays.",
		"price": 4, "tier": 0,
		"note": "Saving up for the one big night."},
	"hedge": {"name": "Hedge", "desc": "Its box loses (0 too): +6 Take per level. Never pays odds.", "per": "level", "more": "Insurance, not a bet: it never pays its box's odds.",
		"price": 4, "tier": 0, "even_only": true, "pays_odds": false,
		"note": "Pays you a little for being wrong: a hedge, built into the felt."},
	"wheel_spoke": {"name": "Wheel Spoke", "desc": "Ball 1-2 pockets from it on the wheel: +8 Take per level.", "per": "level", "more": "Its own number doesn't fire it.",
		"price": 8, "tier": 2,
		"note": "Plays the wheel's order, the way a 'neighbours' bet does."},
	"echo": {"name": "Echo", "desc": "Ball on or near it: chips in its column gain a level.", "per": "stack", "more": "Near = directly above, below, left or right on the felt. Every other chip of yours on a number in its column. Levels last the rest of the run.",
		"price": 12, "tier": 3,
		"note": "One hit that ripples across the whole felt."},
	"ace": {"name": "Ace of Spades", "desc": "Ball lands on it: the whole spin's Take x2.", "more": "Level 2: x3. Level 3: x4. Each level after: x1.5 more (level 4 is x6).",
		"price": 13, "tier": 3, "black_only": true,
		"note": "The death card of the deck, dealt onto roulette's black squares."},
	"tip_jar": {"name": "Tip Jar", "desc": "Every spin: +$1 per betting chip lost (max 5), per level.", "per": "level",
		"price": 5, "tier": 0,
		"note": "The croupier's tip box, emptied into your pocket."},
	"green_thumb": {"name": "Green Thumb", "desc": "Ball on or near 0: it gains a level.", "per": "stack", "more": "Near = 1, 2 or 3 on most felts: the numbers touching the zero. Levels last the rest of the run.",
		"price": 4, "tier": 0, "zero_only": true,
		"note": "Grows on the green, the one colour the house owns."},
	"signpost": {"name": "Signpost", "desc": "Its line wins: +$3 per level.", "per": "level",
		"price": 4, "tier": 0, "line_only": true,
		"note": "Marks a crossroads on the felt's lines, and charges a toll."},
	"sentinel": {"name": "Sentinel", "desc": "Ball lands on 0: +18 Take per level, then the spin x2.", "more": "The x grows too. Level 2: x3. Level 3: x4. Each level after: x1.5 more.",
		"price": 6, "tier": 0, "zero_only": true,
		"note": "Guards the green pockets, where the house edge lives."},
	"crown": {"name": "Column Crown", "desc": "Its column wins: the whole spin's Take x1.25.", "more": "Level 2: x1.5. Level 3: x1.75. Each level after: x1.2 more (level 4 is x2.1).",
		"price": 10, "tier": 2, "column_only": true,
		"note": "Turns one of the long 2:1 boxes into a multiplier."},
	# Box chips: sit on the outside boxes, hit about half the time (or a third), pay small. The
	# reliable start of a build; they can't keep up with later payments alone.
	"even_stevens": {"name": "Even Stevens", "desc": "Its box wins: +1 Take per chip of yours in it, per level.", "per": "level", "more": "Counts your chips on single numbers in the box, plus itself.",
		"price": 3, "tier": 0, "even_only": true, "trigger": {"on": "hit", "take": 1.0, "per_chip": true},
		"note": "A sure-ish thing: the even-money boxes are the closest roulette gets to a coin flip."},
	"box_office": {"name": "Box Office", "desc": "Its box wins: +2 Take per chip of yours in it, per level.", "per": "level", "more": "Counts your chips on single numbers in the box, plus itself.",
		"price": 6, "tier": 0, "coldoz_only": true, "trigger": {"on": "hit", "take": 2.0, "per_chip": true},
		"note": "Sells tickets to a third of the wheel: the 2:1 columns and dozens only a roulette felt has."},
	"coin_purse": {"name": "Coin Purse", "desc": "Its box wins: +$1 per level.", "per": "level",
		"price": 3, "tier": 0, "box_only": true, "trigger": {"on": "hit", "cash": 1},
		"note": "Small change from the outside boxes, every time they come in."},
	"streak_rider": {"name": "Streak Rider", "desc": "Its box wins: it gains a level (up to 10).", "more": "Levels last the rest of the run. Up to 10 levels.",
		"price": 5, "tier": 0, "even_only": true, "trigger": {"on": "hit", "grow": 1, "cap": 10},
		"note": "Rides a colour or a parity streak, the run gamblers swear by at the wheel."},
	"odds_maker": {"name": "Odds Maker", "desc": "Everything on its box pays +0.5 to 1 more, per level.", "per": "level", "more": "Betting chips too: at level 2, red pays 2 to 1.",
		"price": 4, "tier": 0, "box_only": true,
		"note": "Shortens the house's odds on the one place it's always been generous: the outside boxes."},
	"keystone": {"name": "Keystone", "desc": "Ball on or near it: +4 Take.", "per": "stack", "more": "Near = directly above, below, left or right on the felt. Levels don't raise it.",
		"price": 6, "tier": 0,
		"note": "The tall stack in the middle of the layout: the more you pile on, the more it holds up."},
	"tall_stack": {"name": "Skyline", "desc": "Every spin: +1 Take per chip in its column, per level.", "per": "level", "more": "Counts your chips on single numbers in its column, itself included.",
		"price": 7, "tier": 0,
		"note": "Pays for the one towering pile every table regular builds."},
	"wind_up": {"name": "Wind-Up", "desc": "Each nudge used or extra ball earned: it gains a level.", "per": "stack", "more": "Up to level 20. Levels last the rest of the run.",
		"price": 8, "tier": 0,
		"note": "Every extra ball winds the spring a little tighter."},
	"ivory_tower": {"name": "Ivory Tower", "desc": "Any bet wins: your top-level chip pays half its odds again.", "more": "Half of that chip's own odds x its level, on top of whatever else hit.",
		"price": 13, "tier": 0,
		"note": "The tallest stack on the felt, paid every time anything lands."},
	"odd_fellow": {"name": "Odd Fellow", "desc": "Odd number wins: +1 Take per chip on odd ones, per level.", "per": "level", "more": "Counts your chips on odd numbers, itself always included.",
		"price": 4, "tier": 0, "trigger": {"on": "odd", "take": 1.0, "per_chip": true},
		"note": "Plays the parity boxes from a single square."},
	"even_keel": {"name": "Even Keel", "desc": "Even number wins: +1 Take per chip on even ones, per level.", "per": "level", "more": "Counts your chips on even numbers, itself always included.",
		"price": 3, "tier": 0, "trigger": {"on": "even", "take": 1.0, "per_chip": true},
		"note": "Steady as she goes, on every even ball."},
	"low_roller": {"name": "Low Roller", "desc": "1-18 wins: +1 Take per chip on 1-18, per level.", "per": "level", "more": "Counts your chips on 1-18 (the low half on smaller wheels), itself included.",
		"price": 4, "tier": 0, "trigger": {"on": "low", "take": 1.0, "per_chip": true},
		"note": "The cheap seats, paid out."},
	"penthouse": {"name": "Penthouse", "desc": "19-36 wins: +1 Take per chip on 19-36, per level.", "per": "level", "more": "Counts your chips on 19-36 (the high half on smaller wheels), itself included.",
		"price": 4, "tier": 0, "trigger": {"on": "high", "take": 1.0, "per_chip": true},
		"note": "Top floor, top half."},
	"dozen_watch": {"name": "Dozen Watch", "desc": "Ball in its dozen, not on it: +1 Take per chip there/level.", "per": "level", "more": "Counts your chips on numbers in its dozen, itself included.",
		"price": 3, "tier": 0, "trigger": {"on": "dozen", "take": 1.0, "per_chip": true},
		"note": "Keeps an eye on its twelve neighbours."},
	"pillar": {"name": "Pillar", "desc": "Ball in its column, not on it: +1 Take per chip there/level.", "per": "level", "more": "Counts your chips on numbers in its column, itself included.",
		"price": 4, "tier": 0, "trigger": {"on": "column", "take": 1.0, "per_chip": true},
		"note": "Holds up one of the felt's long columns."},
	"night_owl": {"name": "The Regular", "desc": "Every spin, win or lose: +1 Take per level.", "per": "level",
		"price": 9, "tier": 0, "trigger": {"on": "every", "take": 1.0},
		"note": "Always awake at the table."},
	"piggy_bank": {"name": "Piggy Bank", "desc": "Every spin the ball misses it: +$1 per level.", "per": "level",
		"price": 4, "tier": 0, "trigger": {"on": "miss", "cash": 1},
		"note": "Saves a coin every time you lose."},
	"clover": {"name": "Four-Leaf Clover", "desc": "Ball 1-3 pockets from it on the wheel: +2 Take per level.", "per": "level", "more": "Its own number doesn't fire it.",
		"price": 8, "tier": 0, "trigger": {"on": "wheel", "arg": 3, "take": 2.0},
		"note": "Luck spread wide around one pocket of the wheel."},
	"doorbell": {"name": "Next Door", "desc": "A number next to it on the felt wins: +3 Take per level.", "per": "level", "more": "Next to = directly above, below, left or right.",
		"price": 3, "tier": 0, "trigger": {"on": "grid", "take": 3.0},
		"note": "Rings when the ball lands next door on the felt."},
	"prime_time": {"name": "Prime Time", "desc": "A prime wins: +1 Take per chip on primes, per level.", "per": "level", "more": "Primes: 2, 3, 5, 7, 11, 13, 17, 19, 23, 29, 31. Counts your chips on them, itself included.",
		"price": 5, "tier": 2, "trigger": {"on": "set", "arg": [2, 3, 5, 7, 11, 13, 17, 19, 23, 29, 31], "take": 1.0, "per_chip": true},
		"note": "Mathematics on the felt."},
	"square_deal": {"name": "Square Deal", "desc": "A square wins: +2 Take per chip on squares, per level.", "per": "level", "more": "Squares: 1, 4, 9, 16, 25, 36. Counts your chips on them, itself included.",
		"price": 5, "tier": 2, "trigger": {"on": "set", "arg": [1, 4, 9, 16, 25, 36], "take": 2.0, "per_chip": true},
		"note": "A fair deal, squared."},
	"teen_idol": {"name": "Teen Idol", "desc": "13-19 wins: +2 Take per chip on 13-19, per level.", "per": "level", "more": "Counts your chips on 13-19, itself included.",
		"price": 5, "tier": 0, "trigger": {"on": "set", "arg": [13, 14, 15, 16, 17, 18, 19], "take": 2.0, "per_chip": true},
		"note": "Seven teenage numbers in a row on the felt."},
	"fibonacci": {"name": "Fibonacci", "desc": "Fibonacci number wins: +1 Take per chip on them, per level.", "per": "level", "more": "Fibonacci: 1, 2, 3, 5, 8, 13, 21, 34. Counts your chips on them, itself included.",
		"price": 5, "tier": 2, "trigger": {"on": "set", "arg": [1, 2, 3, 5, 8, 13, 21, 34], "take": 1.0, "per_chip": true},
		"note": "The sequence every system-better swears by."},
	"nickel": {"name": "Nickel & Dime", "desc": "Ends in 5 or 0 wins: +2 Take per chip on those, per level.", "per": "level", "more": "5, 10, 15 ... 35. Counts your chips on them, itself included.",
		"price": 4, "tier": 0, "trigger": {"on": "set", "arg": [5, 10, 15, 20, 25, 30, 35], "take": 2.0, "per_chip": true},
		"note": "Pays on the round-ish numbers."},
	"seventh_heaven": {"name": "Seventh Heaven", "desc": "7, 17 or 27 wins: +6 Take per chip on them, per level.", "per": "level", "more": "Counts your chips on 7, 17 and 27, itself included.",
		"price": 4, "tier": 0, "trigger": {"on": "set", "arg": [7, 17, 27], "take": 6.0, "per_chip": true},
		"note": "For the gambler's favourite digit."},
	"last_digit": {"name": "Last Digit", "desc": "Same last digit wins: +2 Take per chip on those, per level.", "per": "level", "more": "On 17: 7 or 27 fires it, not 17 itself. Zero never counts. Counts your chips on those numbers, itself included.",
		"price": 4, "tier": 0, "trigger": {"on": "digit", "take": 2.0, "per_chip": true},
		"note": "Matches the last digit, a classic 'finals' bet."},
	"far_side": {"name": "Far Side", "desc": "Ball lands across the wheel from it: +20 Take per level.", "more": "Straight across, or a pocket to either side.", "per": "level",
		"price": 3, "tier": 2, "trigger": {"on": "opposite", "take": 20.0},
		"note": "Bets on the pocket opposite on the wheel, the farthest one."},
	"seedling": {"name": "Seedling", "desc": "Each spin the ball misses it: it gains a level (up to 5).", "per": "stack", "more": "Levels last the rest of the run. Up to 5 levels.",
		"price": 7, "tier": 0, "trigger": {"on": "miss", "grow": 1, "cap": 5},
		"note": "Plant it early; it pays later."},
	"golden_goose": {"name": "Golden Goose", "desc": "Ball on or near it: +$5 per level.", "more": "Near = directly above, below, left or right on the felt.", "per": "level",
		"price": 8, "tier": 0, "trigger": {"on": "near", "cash": 5},
		"note": "Lays a golden egg each time."},
	"heart_of_gold": {"name": "Heart of Gold", "desc": "Ball on or near it: +10 Take per level.", "more": "Near = directly above, below, left or right on the felt.", "per": "level",
		"price": 8, "tier": 0, "trigger": {"on": "near", "take": 10.0},
		"note": "A generous chip with a big bonus."},
	"spare_key": {"name": "Zero Stash", "desc": "Ball on or near 0: +$4 per level.", "more": "Near = 1, 2 or 3 on most felts: the numbers touching the zero.", "per": "level",
		"price": 4, "tier": 0, "trigger": {"on": "by_zero", "cash": 4},
		"note": "For the night the green comes up."},
	"conductor": {"name": "Conductor", "desc": "Ball lands on it: your Kingmaker, Ace and Crown all fire.", "more": "Each multiplies the spin wherever it sits,, once per Conductor that fires. Sentinel isn't included.",
		"price": 13, "tier": 0, "note": "Strikes up the whole band at once."},
	"relay": {"name": "Relay", "desc": "Ball lands on it: your other number chips pay half odds.", "more": "Each scores half its straight-up pay (17.5 per level).",
		"price": 12, "tier": 0, "note": "Passes the win down the line."},
	"fuse": {"name": "Cheerleader", "desc": "Each level your other chips gain: +2 Take, per level.", "per": "level", "more": "Counts every level any other chip gains on that spin.",
		"price": 8, "tier": 0, "note": "Growth chips light it; it turns growing into scoring."},
	# Chips that read the rest of your felt: how strong they are depends on what's around them.
	"spotlight": {"name": "Spotlight", "desc": "Ball lands on it: other chips on its square pay half again.", "per": "stack", "more": "Half their odds x their level, once more.",
		"price": 9, "tier": 0, "note": "Puts the whole square on stage: pile your best chips under it."},
	"crescendo": {"name": "Crescendo", "desc": "Take +10% per kind of chip that scored (max 8), per level.", "per": "level", "more": "Multiplies the spin. Counts each kind of chip once; betting chips don't count.",
		"price": 12, "tier": 0, "note": "The band gets louder with every instrument that comes in."},
	"block_party": {"name": "Block Party", "desc": "Take +15% per number of yours near the ball (max 5)/level.", "per": "level", "more": "Multiplies the spin. Counts each of your numbers within 2 wheel pockets of the ball, the ball's own included.",
		"price": 10, "tier": 0, "note": "A whole street of neighbours on the wheel, throwing a party when the ball drops in."},
	"true_colours": {"name": "True Colours", "desc": "All your number chips one colour: Take x1.5, +0.5/level.", "more": "Needs 2 or more chips on numbers (zeros don't count), all red or all black. Works on every spin that scores.",
		"price": 9, "tier": 0, "note": "Commit to a colour and the colour commits to you."},
	"amplifier": {"name": "Amplifier", "desc": "Your other chips on outside boxes pay double bonuses.", "per": "stack", "more": "Their + Take and + $ bonuses (Hedge included), not their odds.",
		"price": 5, "tier": 0, "box_only": true, "note": "Turns up the volume on the outside boxes."},
	"compound": {"name": "Nest Egg", "desc": "Every scoring spin: Take +10% per level. +1 level a night.", "more": "Gains a level when you clear a night's Enforcer. Levels last the rest of the run.",
		"price": 9, "tier": 1,
		"note": "The house's own trick, turned round: money that makes money."},
	"landslide": {"name": "Landslide", "desc": "Ball on or near it: its level doubles (up to 16).", "more": "Near = directly above, below, left or right on the felt. Levels last the rest of the run.",
		"price": 7, "tier": 0,
		"note": "One pebble, then the whole mountainside."},
	"jackpot_bell": {"name": "Jackpot Bell", "desc": "Each miss: +1 level. Ball lands on it: Take x(1 + level/4).", "more": "Then it drops back to level 1. Level 8 rings x3.",
		"price": 10, "tier": 1,
		"note": "The longer it stays quiet, the louder it rings."},
	"war_chest": {"name": "War Chest", "desc": "Every scoring spin: Take x(1 + level x your cash / 30).", "more": "$30 in hand at level 1 is x2. Counts your cash as the ball is thrown.",
		"price": 8, "tier": 0,
		"note": "Money in the pocket makes a player bold."},
	"fractal": {"name": "Fractal", "desc": "Ball on or near it: multiplier chips count +1 level.", "per": "stack", "more": "Near = directly above, below, left or right on the felt. Kingmaker, Ace of Spades, Column Crown and Nest Egg, when they fire that spin. Their real levels don't change.",
		"price": 10, "tier": 2,
		"note": "A pattern inside the pattern."},
	# Cluster chips: sit on an inside line bet and multiply your permanent number chips inside it.
	# The smaller the area, the bigger the multiplier; overlapping lines multiply each other.
	"hinge": {"name": "Hinge", "desc": "Your chips on its 2 numbers score x2, +0.5 per level.", "more": "Ball lands on one of its numbers: your chips there score more. Multiplies with every other cluster chip over the same number.", "region": 0.5, "region_base": 1.5,
		"price": 11, "tier": 1, "split_only": true,
		"note": "Two numbers, one door, and it swings both ways."},
	"street_sign": {"name": "Street Sign", "desc": "Your chips on its 3 numbers score x1.75, +0.5 per level.", "more": "Ball lands on one of its numbers: your chips there score more. Multiplies with every other cluster chip over the same number.", "region": 0.5, "region_base": 1.25,
		"price": 12, "tier": 0, "street_only": true,
		"note": "Three numbers on one block, one name on the corner."},
	"corner_post": {"name": "Corner Post", "desc": "Your chips on its 4 numbers score x1.5, +0.25 per level.", "more": "Ball lands on one of its numbers: your chips there score more. Multiplies with every other cluster chip over the same number.", "region": 0.25, "region_base": 1.25,
		"price": 11, "tier": 0, "corner_only": true,
		"note": "Where four numbers meet, somebody always plants a post."},
	"six_shooter": {"name": "Six Shooter", "desc": "Your chips on its 6 numbers score x1.25, +0.25 per level.", "more": "Ball lands on one of its numbers: your chips there score more. Multiplies with every other cluster chip over the same number.", "region": 0.25, "region_base": 1.0,
		"price": 7, "tier": 0, "sixline_only": true,
		"note": "Six numbers, six chambers."},
	"tower": {"name": "Tall Stack", "desc": "Chips on its number score x(1 + 0.5 per chip there).", "more": "Counts every chip in the pile, itself included: 3 chips is x2.5. Each level adds the bonus again.",
		"price": 13, "tier": 1, "note": "Pile them high. The house hates a skyline."},
	"block_captain": {"name": "Block Captain", "desc": "Ball on or near it: +3 Take per chip next to it/level.", "per": "level", "more": "Near = directly above, below, left or right on the felt.",
		"price": 5, "tier": 0, "note": "Knows every neighbour by name, and what they owe."},
	"landlord": {"name": "Landlord", "desc": "Ball on or near it: chips next to it gain a level.", "more": "Near = directly above, below, left or right on the felt. 1 level each. Levels last the rest of the run.",
		"price": 9, "tier": 2, "note": "Collects rent in levels, not dollars."},
	"packed_house": {"name": "Packed House", "desc": "Take x1.1 per chip of yours on or next to the ball's number.", "more": "Every scoring spin. Compounds: 12 chips (the most it counts) is x3.1. Each level adds 0.05 per chip: level 2 is x1.15 a chip.",
		"price": 13, "tier": 2, "note": "Standing room only, and every seat is yours."},
	"kingmaker": {"name": "Kingmaker", "desc": "Ball on or near it: the whole spin's Take x1.5.", "more": "Near = directly above, below, left or right on the felt. Level 2: x2. Level 3: x2.5. Each level after: x1.33 more (level 4 is x3.33).",
		"price": 10, "tier": 0,
		"note": "A crowned number: one pocket that makes the whole spin."},
	# --- Chips that scale with what you hold: cash, betting chips, felt chips, purchases ---
	"deep_pockets": {"name": "Deep Pockets", "desc": "Ball on or near it: +1 Take per $3 you hold, per level.", "per": "level", "more": "Near = directly above, below, left or right on the felt. Counts your cash as the ball is thrown.", "price": 5, "tier": 0,
		"note": "Money talks, louder the more of it you carry."},
	"chip_leader": {"name": "Chip Leader", "desc": "Ball on or near it: +3 Take per chip in hand, per level.", "per": "level", "more": "Near = directly above, below, left or right on the felt. Counts the betting chips you're dealt each spin.", "price": 5, "tier": 0,
		"note": "The tallest stack at the table sets the tone."},
	"whale": {"name": "Whale", "desc": "Every scoring spin: Take +6% per chip in hand, per level.", "per": "level", "more": "Multiplies the spin. A 10-chip hand at level 1 is x1.6.", "price": 8, "tier": 1,
		"note": "Casinos roll out the carpet for whales."},
	"full_felt": {"name": "Full Felt", "desc": "Ball on or near it: +2 Take per chip on felt, per level.", "per": "level", "more": "Near = directly above, below, left or right on the felt. Counts each spot of yours on the felt once.", "price": 5, "tier": 1,
		"note": "Every chip on the cloth chips in."},
	"gallery": {"name": "Gallery", "desc": "Every scoring spin: Take +5% per chip on felt, per level.", "per": "level", "more": "Multiplies the spin. 20 chips on the felt at level 1 is x2.", "price": 11, "tier": 2,
		"note": "A collector's wall, every piece on show."},
	"shopaholic": {"name": "Shopaholic", "desc": "Every spin: +1 Take per item you've bought, per level.", "per": "level", "pays_odds": false,
		"more": "Counts everything you've bought in the Cage this run: chips, upgrades, rules, balls, perks.", "price": 7, "tier": 1,
		"note": "Keeps every receipt."},
	# --- Mythic: one at a time in the Cage, from night 3. They arrive at level 4. ---
	"lightning_rod": {"name": "Lightning Rod", "desc": "Ball lands on a struck number: Take x(level + 1).", "more": "3 numbers are struck each spin and flash before the throw. Level 4 is x5. It never pays odds itself.",
		"price": 18, "tier": 2, "pays_odds": false,
		"note": "Lightning roulette's struck numbers, on a felt you built."},
	"gravity_well": {"name": "Gravity Well", "desc": "Ball 1-2 pockets from it on the wheel: its square pays.", "more": "Every chip on its number pays its odds x level as if hit. Their on-hit effects don't fire.",
		"price": 17, "tier": 2,
		"note": "Bends the wheel itself, not the felt."},
	"philosophers_stone": {"name": "Philosopher's Stone", "desc": "Every spin: your lowest-level chip gains a level.", "more": "From level 8, it lifts your two lowest. Levels last the rest of the run.",
		"price": 16, "tier": 2, "pays_odds": false,
		"note": "Base metal into gold, one spin at a time."},
	"hall_of_mirrors": {"name": "Hall of Mirrors", "desc": "Kingmaker, Ace, Crown and Sentinel bonuses count twice.", "more": "x1.5 becomes x2, x2 becomes x3. Past level 4, +25% more per level.",
		"price": 20, "tier": 2, "pays_odds": false,
		"note": "Every multiplier, reflected."},
	"doppelganger": {"name": "Doppelganger", "desc": "Copies the effect of your highest-level other chip.", "more": "It keeps its own square and level; ties go to the chip placed first.",
		"price": 18, "tier": 2,
		"note": "Whatever your best chip does, twice."},
	"open_house": {"name": "Open House", "desc": "Ball lands on it: chips on numbers next to it pay too.", "more": "Bets and chips directly above, below, left and right of it pay their odds.",
		"price": 19, "tier": 2,
		"note": "The house throws its doors open, just this once."},
	# Earned, not found: it joins the Cage's pool once every family in the Casebook's COLLECTION is complete.
	"grand_collection": {"name": "Grand Collection", "desc": "Scoring spin: Take +10% per chip kind on felt, per level.", "per": "level",
		"more": "Multiplies the spin. Counts kinds, not copies: 10 different chips on the felt at level 1 is x2.", "price": 18, "tier": 2, "reward": "collection",
		"note": "Earned, not found: finish every family in the Casebook's collection and it joins the Cage."},
}
const GRAND_COLLECTION_STEP := 0.1   ## Grand Collection: +10% per different chip on the felt, per level
const MYTHIC_FROM_NIGHT := 2          ## (0-based) Mythic chips can turn up in the Cage from night 3
const LIGHTNING_STRIKES := 3
const SPECIAL_ON_STRAIGHT := ["magnet", "compounding", "croupier", "wildcard_zero", "mint", "respin", "ledger", "collector", "kingmaker", "mirror", "porch_light"]

## Rarity: how often something shows up in the Cage (common unless listed) and the frame it gets.
const RARITY := {
	"thumb_on_the_rail": "rare", "cool_head": "rare",
	"whale": "rare", "shopaholic": "rare", "gallery": "legendary",
	"lightning_rod": "mythic", "gravity_well": "mythic", "philosophers_stone": "mythic", "hall_of_mirrors": "mythic", "doppelganger": "mythic",
	"open_house": "mythic", "grand_collection": "mythic",
	"accountants_book": "legendary", "ace": "legendary", "block_party": "legendary", "conductor": "legendary", "corner_post": "legendary",
	"crescendo": "legendary", "crowd_pleaser": "legendary", "crown": "legendary", "diamond": "legendary", "thirteen": "rare", "cornerstone": "rare", "polish": "rare", "gold_trim": "rare", "double_felt": "legendary",
	"echo": "legendary", "fractal": "legendary", "hinge": "legendary", "hot_hand": "legendary", "house_odds": "legendary", "ivory_tower": "legendary",
	"jackpot_bell": "legendary", "kingmaker": "legendary", "klines_watch": "legendary", "momentum": "legendary", "oros_coin": "legendary",
	"packed_house": "legendary", "relay": "legendary", "rent_control": "legendary", "sals_whistle": "legendary", "standing_ovation": "legendary",
	"street_sign": "legendary", "sweet_spot": "legendary", "tower": "legendary", "velvet_rope": "legendary", "veterans": "legendary",
	"big_spender": "rare", "black_tie": "rare", "box_office": "rare", "clover": "rare", "collector": "rare", "compound": "rare", "compounding": "rare",
	"dealer_signature": "rare", "double_down": "rare", "encore": "rare", "fuse": "rare", "gilded": "rare", "golden_goose": "rare",
	"heart_of_gold": "rare", "high_rise": "rare", "high_society": "rare", "high_stakes": "rare", "hot": "rare", "insurance": "rare", "keystone": "rare",
	"landlord": "rare", "landslide": "rare", "last_call": "rare", "late_bloomer": "rare", "ledger": "rare", "lucky_colour": "rare",
	"magnetized": "rare", "mirror": "rare", "night_owl": "rare", "porch_light": "rare", "purist": "rare", "red_streak": "rare", "repeat_box": "rare",
	"respin": "rare", "satin_gloves": "rare", "seedling": "rare", "six_shooter": "rare", "snowball": "rare", "spoke": "rare", "spotlight": "rare",
	"tall_stack": "rare", "true_colours": "rare", "twin_square": "rare", "war_chest": "rare", "wheel_spoke": "rare", "wildcard_zero": "rare",
	"wind_up": "rare", "zero_tolerance": "rare", "sentinel": "rare",
}

const RARITY_WEIGHT := {"common": 6, "rare": 3, "legendary": 1, "mythic": 0.3}
## Every chip, upgrade, rule and ball is in the pool from the first run; `tier` (0 = plainest)
## only leans the early nights toward the simpler ones. Night n (0-based) shows tiers up to n+1
## at full weight; each tier above that is a quarter as likely (never below a tenth).
const TIER_STEP := 0.25
const TIER_FLOOR := 0.1


static func tier_of(id: String) -> int:
	for t in [CHIPS, UPGRADES, HOUSE_RULES, BALLS]:
		if t.has(id):
			return int(t[id].get("tier", 0))
	return 0


static func tier_weight(tier: int, night: int) -> float:
	var over: int = tier - (night + 1)
	return 1.0 if over <= 0 else maxf(TIER_FLOOR, pow(TIER_STEP, over))
const PORCH_SHARE := 0.5
const BLACK_CAT_BONUS := 1.0   ## per chip of yours on black
const RAINY_DAY_CASH := 2
const CROWD_STEP := 0.1   ## Crowd Pleaser: +10% per chip of yours on the winning colour
const SKIM_CUT := 0.15
const OROS_COIN_TAKE := 10.0
const OROS_COIN_MULT := 2.0   ## ...and then the zero's spin doubles (a flat +10 was worth less than a $5 chip on 0)
const VELVET_ROPE_CHIPS := 1
const HIGH_STAKES_CHIPS := 6   ## ...and every chip of the hand placed
const RELAY_SHARE := 0.5
const FUSE_BONUS := 2.0
## Refine: a second act for a levelled-up number chip (one path per chip, at the Cashier).
const REFINE_PRICE := 6
const REFINE_LEVEL := 2
const STEADY_BONUS := 1.0
const REFINES := {
	"focused": {"name": "Focused", "desc": "Ball lands on its number: its own odds pay x2."},
	"steady": {"name": "Steady", "desc": "Every spin the ball misses its number: +1 Take per level."},
}
const INSIDE_TRACK_CAP := 5
const PENNY_CASH := 2
const SENTINEL_BONUS := 18.0
const SENTINEL_MULT := 2.0   # a zero with a Sentinel: the spin x2, +1 per level
const SENTINEL_STEP := 1.0
const CROWN_MULT := 1.25
const CROWN_STEP := 0.25                ## Column Crown: +0.25 per level past the first
const LAMP_CASH := 3
const STREET_LIGHT_BONUS := 3.0
const RED_HERRING_BONUS := 1.0   ## per chip of yours on red
const HEDGE_BONUS := 6.0
const SPOKE_CHIP_BONUS := 8.0
const TIP_JAR_CAP := 5
const SIGNPOST_CASH := 3
const EVEN_KEYS := ["RED", "BLACK", "ODD", "EVEN", "LOW", "HIGH"]


## The even-money style boxes on this board: its colour boxes plus odd / even / low / high.
static func even_keys(B) -> Array:
	var out: Array = B.colour_keys() if B != null else ["RED", "BLACK"]
	return out + ["ODD", "EVEN", "LOW", "HIGH"]
const COMPED_CASH := 3
const KING_STEP := 0.5                   ## Kingmaker: +0.5x per level past the first
const ODDS_STEP := 0.5                   ## Odds Maker: +payout per level on its box
const KEYSTONE_BONUS := 4.0              ## Keystone: +Take per chip stacked, on a hit
const CRESCENDO_STEP := 0.1              ## Crescendo: +10% per kind of chip that scored, per level...
const CRESCENDO_CAP := 8                 ## ...counting up to 8 kinds
const BLOCK_RANGE := 2                   ## Block Party: chips within this many wheel pockets of the ball...
const BLOCK_STEP := 0.15                 ## ...add +15% each (distinct numbers)...
const BLOCK_CAP := 5                     ## ...up to 5 numbers
const BLOCK_LEVEL := 0.05                ## ...and +5% more each per level past one
const TRUE_COLOURS_STEP := 0.5           ## True Colours: all number chips on one colour, +0.5 per level
const TALL_STACK_STEP := 1.0             ## Skyline: +Take per chip of yours in its column
const HIGH_RISE_LEVEL := 4


## Build families, for "works with your ..." hints in the Cage.
const TAGS := {
	"soft_touch": ["easy", "wheel"], "thumb_on_the_rail": ["multiplier", "wheel"], "cool_head": ["multiplier"],
	"deep_pockets": ["cash"], "chip_leader": ["numbers"], "whale": ["multiplier"], "full_felt": ["numbers"], "gallery": ["multiplier"],
	"shopaholic": ["grow"],
	"lightning_rod": ["numbers", "multiplier"], "gravity_well": ["numbers", "wheel"], "philosophers_stone": ["grow"],
	"hall_of_mirrors": ["multiplier"], "doppelganger": ["grow"], "open_house": ["numbers", "inside"],
	"grand_collection": ["multiplier"],
	"tower": ["numbers", "multiplier", "stack"], "block_captain": ["numbers", "neighbours"], "landlord": ["numbers", "neighbours", "grow"],
	"packed_house": ["numbers", "neighbours", "multiplier"],
	"perm": ["numbers"], "magnet": ["numbers"], "mirror": ["numbers"], "kingmaker": ["numbers", "multiplier"],
	"hinge": ["multiplier", "numbers", "cluster"], "street_sign": ["multiplier", "numbers", "cluster"], "corner_post": ["multiplier", "numbers", "cluster"], "six_shooter": ["multiplier", "numbers", "cluster"],
	"compound": ["multiplier", "grow"], "landslide": ["numbers", "grow"], "jackpot_bell": ["multiplier", "grow"],
	"war_chest": ["multiplier", "cash"], "fractal": ["multiplier"],
	"gilded": ["numbers"], "double_felt": ["numbers"], "link": ["numbers", "neighbours"], "thirteen": ["numbers"],
	"sevens": ["numbers"], "ledger": ["numbers", "neighbours"], "collector": ["numbers"], "compounding": ["numbers"],
	"bridge": ["inside"], "cornerstone": ["inside"], "split_decision": ["inside"],
	"satin_gloves": ["even"], "la_partage": ["even", "zero"], "en_prison": ["even", "zero"], "red_streak": ["even", "multiplier"],
	"hot": ["outside"], "porch_light": ["neighbours", "wheel"], "dealer_signature": ["wheel", "multiplier"],
	"odd_fellow": ["numbers"], "even_keel": ["numbers"], "low_roller": ["numbers"], "penthouse": ["numbers"],
	"dozen_watch": ["numbers"], "pillar": ["numbers", "outside"], "night_owl": ["numbers"], "piggy_bank": ["cash"],
	"clover": ["wheel", "neighbours"], "doorbell": ["neighbours"], "prime_time": ["numbers"], "square_deal": ["numbers"],
	"teen_idol": ["numbers"], "fibonacci": ["numbers"], "nickel": ["numbers"], "seventh_heaven": ["numbers"],
	"last_digit": ["numbers"], "far_side": ["wheel"], "seedling": ["numbers"], "golden_goose": ["cash"],
	"heart_of_gold": ["numbers"], "spare_key": ["zero", "cash"],
	"zero_tolerance": ["zero", "even"], "bankroll": ["easy"], "compound_interest": ["cash"], "double_down": ["multiplier"],
	"corner_office": ["inside"], "big_spender": ["cash"], "patron": ["spins"], "late_bloomer": ["multiplier", "spins"],
	"veterans": ["numbers", "multiplier"],
"wildcard_zero": ["zero"], "momentum": ["multiplier"], "hot_hand": ["multiplier"],
	"odds_maker": ["outside", "even", "box"], "keystone": ["numbers", "grow"], "tall_stack": ["grow"], "wind_up": ["numbers", "spins", "grow"],
	"ivory_tower": ["grow", "numbers"], "standing_ovation": ["spins"], "house_odds": ["outside", "even", "box"],
	"high_rise": ["grow", "multiplier"], "encore": ["spins", "multiplier"], "second_wind": ["spins", "numbers"],
	"croupier": ["numbers"], "mint": ["cash"], "respin": ["spins"], "rent_control": ["easy"],
	"black_cat": ["numbers"], "penny": ["cash", "numbers"], "snowball": ["numbers"], "sentinel": ["zero"],
	"crown": ["outside", "multiplier"], "lamp": ["cash", "numbers"], "silk": ["outside"], "sweet_spot": ["numbers", "inside"],
	"last_call": ["multiplier"], "comped": ["cash"], "insurance": ["even", "outside"], "high_society": ["outside"],
	"black_tie": ["numbers"],
	"even_stevens": ["even", "box"], "box_office": ["outside", "box"], "coin_purse": ["outside", "even", "cash", "box"], "streak_rider": ["even", "box"],
	"street_light": ["numbers"], "red_herring": ["numbers"], "jar": ["numbers"], "hedge": ["even"],
	"wheel_spoke": ["wheel", "neighbours"], "echo": ["numbers", "multiplier"], "ace": ["numbers", "multiplier"],
	"tip_jar": ["cash"], "green_thumb": ["zero"], "signpost": ["inside", "cash"],
	"diamond": ["numbers"], "magnetized": ["numbers", "neighbours"], "twin_square": ["numbers"], "spoke": ["wheel", "neighbours"],
	"sals_whistle": ["multiplier"], "oros_coin": ["zero"], "accountants_book": ["outside", "cash"],
	"velvet_rope": ["spins"], "klines_watch": ["spins"],
	"crowd_pleaser": ["multiplier", "numbers"], "purist": ["multiplier", "numbers"], "high_stakes": ["multiplier"],
	"conductor": ["multiplier"], "relay": ["numbers"], "fuse": ["numbers", "multiplier"],
	"spotlight": ["numbers", "multiplier"], "crescendo": ["multiplier"], "block_party": ["wheel", "neighbours", "multiplier"],
	"true_colours": ["numbers", "multiplier"], "amplifier": ["box", "outside", "even"],
	"outside_connection": ["outside", "numbers"], "inside_track": ["inside", "numbers"],
	"colour_coded": ["even", "numbers"], "rainy_day": ["cash", "even"],
	"gold_trim": ["outside", "cash"], "fat_box": ["outside"], "repeat_box": ["outside", "multiplier"], "lucky_colour": ["even"],
}
const TAG_NAMES := {"numbers": "single numbers", "inside": "inside bets", "even": "even-money bets", "outside": "outside bets",
	"neighbours": "neighbouring numbers", "wheel": "the wheel's order", "zero": "zeros", "multiplier": "multipliers", "box": "box chips", "grow": "growing chips", "spins": "extra spins"}
## How each Enforcer rule meets your purchases: tags that help or are useless against it.
const COUNTERS := {
	"no_outside": {"good": ["numbers", "inside"], "bad": ["outside", "even"]},
	"one_ball": {"good": ["numbers", "multiplier"], "bad": []},
	"shifty": {"good": ["outside", "even"], "bad": []},
	"reverse_arc": {"good": ["wheel", "multiplier"], "bad": []},
	"zero_tax": {"good": ["zero"], "bad": []},
	"short_odds": {"good": ["multiplier", "grow"], "bad": ["even"]},
	"zero_sweep": {"good": ["zero", "multiplier"], "bad": []},
	"marked": {"good": ["outside", "neighbours"], "bad": []},
	"frozen": {"good": ["numbers", "inside"], "bad": []},
	"called": {"good": ["numbers", "inside", "multiplier"], "bad": []},
	"no_inside": {"good": ["numbers", "outside", "even"], "bad": ["inside"]},
	"drain": {"good": ["multiplier"], "bad": []},
	"short": {"good": ["spins", "multiplier"], "bad": []},
	"no_rules": {"good": ["numbers", "inside"], "bad": ["even", "multiplier"]},
	"skim": {"good": ["multiplier", "numbers"], "bad": []},
	"cold_red": {"good": ["even", "outside"], "bad": []},
	"crowd": {"good": ["outside", "inside", "even"], "bad": []},
	"tempo": {"good": ["even", "outside"], "bad": []},
	"clock": {"good": ["multiplier", "numbers"], "bad": ["spins"]},
	"no_repeat": {"good": ["wheel", "neighbours", "numbers"], "bad": []},
	"juggle": {"good": ["numbers", "multiplier"], "bad": []},
	"deposit": {"good": ["numbers", "outside", "multiplier"], "bad": []},
}

## Table conditions: a twist on ordinary tables from night 2 on, each with visible counterplay.
const CONDITIONS := {
	"regions": {"name": "Spread Out", "desc": "Spins where your bets cover all three dozens score +25%."},
	"scarce": {"name": "Tight Felt", "desc": "At most 6 bet spots at once."},
	"early": {"name": "Early Bird", "desc": "Clear by the 3rd ball: +$2."},
	"short_stack": {"name": "Thin Stack", "desc": "1 fewer inside and outside chip each spin, but +$2 when you clear."},
}
const REGIONS_MULT := 1.25
const SCARCE_SPOTS := 6
const CROWD_PILE := 3
const TEMPO_CUT := 0.1
const CLOCK_STEP := 0.05
## Side objectives: one optional job per table, paid on the clear.
const OBJECTIVES := {
	"outside_only": {"name": "Clean Hands", "desc": "Clear using only outside bets.", "cash": 2},
	"straight": {"name": "Bullseye", "desc": "Win a straight-up bet.", "cash": 2},
	"three_hits": {"name": "Hat Trick", "desc": "Score on 3 different spins.", "cash": 2},
	"few": {"name": "Light Touch", "desc": "Never bet on more than 3 spots in a spin.", "cash": 2},
}
## Route choice before the High Roller table each night.
const ROUTES := {
	"back_room": {"name": "The Back Room", "desc": "4 balls, payment x0.8. +$1 when you clear.", "spins": 4, "target": 0.8, "cash": 1},
	"long_table": {"name": "The Long Table", "desc": "8 balls, payment x1.2, Tight Felt (6 spots). +$2 when you clear.", "spins": 8, "target": 1.2, "cash": 2, "condition": "scarce"},
}
## Between-table events: someone in the Cage offers a choice.
const EVENTS := {
	"dolores_tip": {"who": "Auntie Mei", "text": "Psst. An Enforcer's table is next. I know the croupier: an extra ball, or a couple of bucks from my purse?",
		"options": [["An extra ball", "+1 ball at the next table."], ["$2", "+$2 now."]]},
	"lou_bet": {"who": "Lucky Lou", "text": "Side bet, pal: $3 says you can't clear the next one with 2 balls to spare. You do, I pay $9.",
		"options": [["Take the bet", "Pay $3. Clear the next table with 2+ balls left: +$9."], ["Pass", "Keep your money."]]},
	"fence_hot": {"who": "Fence", "text": "Free chip. Don't ask where it's been. Don't let it near a zero, either.",
		"options": [["Take it", "A random chip, free, but HOT: lost the first time a zero hits."], ["Pass", "Leave it."]]},
	# Between the other tables (TABLE_EVENTS): quick choices that shape the next table.
	"quick_bet": {"who": "Lucky Lou", "text": "Five bucks says you can't clear the next table in three balls or fewer. Do it, I pay fifteen.",
		"options": [["Take the bet", "Pay $5. Clear the next table within 3 balls: +$15."], ["Pass", "Keep your money."]]},
	"stranger": {"who": "The Collector", "text": "That chip on your felt... I'll trade you something rarer for it. No peeking at what.",
		"options": [["Trade", "A random chip on your felt becomes a random rare chip, same square and level."], ["Keep it", "Your felt stays as it is."]]},
	"rigged": {"who": "Pit Boss", "text": "Next table's a special one. Asks a little more. Pays double if you clear it.",
		"options": [["Deal me in", "Next table: the payment is 20% bigger, and clearing it pays double cash."], ["Play it straight", "A normal table."]]},
	"tip_dealer": {"who": "Dealer", "text": "Four bucks and there's an extra ball in your hand at the next table. Nobody has to know.",
		"options": [["Tip $4", "+1 ball at the next table."], ["Keep it", "Keep your money."]]},
}
const EVENT_CHANCE := 0.6                ## before an Enforcer: the chance someone has an offer
const ENFORCER_EVENTS := ["dolores_tip", "lou_bet", "fence_hot"]
const TABLE_EVENTS := ["quick_bet", "stranger", "rigged", "tip_dealer"]
const TABLE_EVENT_CHANCE := 0.25         ## before the other tables
const QUICK_BET_STAKE := 5
const QUICK_BET_PAY := 15
const QUICK_BET_BALLS := 3
const RIGGED_TARGET := 1.2
const TIP_PRICE := 4
const CASHIER_CHIPS := 3                ## chips on the Cashier's counter each visit
const TAILOR_UPGRADES := 2              ## felt upgrades on the Tailor's counter each visit
## Progression: the Cage gets dearer as the run goes on, and spreading chips all over the felt
## costs more than levelling the ones you have.
const NIGHT_PRICE_STEP := 2             ## +$ on everything sold for cash, per night after the first
const CHIP_CROWD := 3                   ## +$1 on chips for every this many permanent chips you own
const FREE_PICK_TABLES := []            ## (retired: the night's free chip is offered in the Cage after its first table)
const PERM_CHANCE := 0.15               ## chance a shop chip slot is a plain Permanent

## Named challenges: handcrafted runs with their own Feat (Act I, base goal).
const CHALLENGES := {
	"no_outside": {"name": "No Outside Bets", "wheel": "european",
		"desc": "The outside boxes are closed all run. Numbers, splits and streets only."},
	"fence_run": {"name": "The Fence's Run", "wheel": "european",
		"desc": "Only the Fence works the Cage. You start with a Magnet, a Permanent and +$10."},
	"gauntlet": {"name": "Enforcer Gauntlet", "wheel": "french",
		"desc": "Every table is an Enforcer table."},
	"shoestring": {"name": "Shoestring", "wheel": "european",
		"desc": "A hand of 2 inside and 2 outside chips, and no Pit Boss to lean on."},
}
const CHALLENGE_LEVELS := 3            ## each level adds two marker grades (I: base, II: grade 3, III: grade 5)
const SHOESTRING_HAND := 2
const FENCE_RUN_CASH := 10
## Run modes: whole-run rules bought at the Pawn Shop and picked on the wheel screen (the run's
## `starter`). The wheel's own kit is always given; a mode only adds a rule. Every mode that helps
## also raises every table's payment (`target_x`), so the Take still has teeth. Sandbox is the free
## one: lots of help, no raise, but it earns nothing (no Markers, Feats, titles or records).
const STARTERS := {
	"rich": {"name": "Rich Mode", "unlock": 3, "cash": 8, "interest": 2, "target_x": 1.15,
		"desc": "Start with +$8, and interest pays up to $2 more. Payments +15%."},
	"big_stack": {"name": "Big Stack", "unlock": 4, "hand": 1, "target_x": 1.15,
		"desc": "+1 inside and +1 outside chip every spin. Payments +15%."},
	"golden_cage": {"name": "Golden Cage", "unlock": 5, "discount": 1, "target_x": 1.2,
		"desc": "Everything in the Cage costs $1 less (min $1). Payments +20%."},
	"long_nights": {"name": "Long Nights", "unlock": 5, "spins": 1, "target_x": 1.3,
		"desc": "+1 ball at every table. Payments +30%."},
	"lucky_bag": {"name": "Lucky Bag", "unlock": 6, "rare_balls": 2, "target_x": 1.2,
		"desc": "Your bag starts with two random rare balls. Payments +20%."},
	"sandbox": {"name": "Sandbox", "unlock": 2, "cash": 46, "hand": 3, "spins": 2, "no_twists": true, "practice": true,
		"desc": "Practice: $50 to start, +3 inside and +3 outside chips, +2 balls, no Enforcer twists. Earns no Markers, Feats or records."},
}
## The Daily's twist: one a day, the same for everyone (RunTable.daily_preset). Built from the
## same levers as the run modes (Content.STARTERS), and like them each help raises the payments.
const DAILY_MODS := {
	"payday": {"name": "Payday", "cash": 12, "target_x": 1.1, "desc": "Start with +$12. Payments +10%."},
	"fat_hand": {"name": "Fat Hand", "hand": 2, "target_x": 1.3, "desc": "+2 inside and +2 outside chips every spin. Payments +30%."},
	"bargain_bin": {"name": "Bargain Bin", "discount": 2, "target_x": 1.25, "desc": "Everything in the Cage costs $2 less (min $1). Payments +25%."},
	"lucky_strike": {"name": "Lucky Strike", "rare_balls": 3, "target_x": 1.25, "desc": "Your bag starts with three random rare balls. Payments +25%."},
	"lights_out": {"name": "Lights Out", "no_twists": true, "target_x": 1.15, "desc": "No Enforcer twists tonight. Payments +15%."},
	"high_interest": {"name": "High Interest", "interest": 4, "target_x": 1.1, "desc": "Interest pays up to $4 more when a table clears. Payments +10%."},
	"marathon": {"name": "Marathon", "spins": 2, "target_x": 1.45, "desc": "+2 balls at every table. Payments +45%."},
	"short_fuse": {"name": "Short Fuse", "spins": -1, "cash": 6, "target_x": 0.8, "desc": "One ball fewer at every table, +$6 to start. Payments -20%."},
}
const DAILY_ORDER := ["payday", "fat_hand", "bargain_bin", "lucky_strike", "lights_out", "high_interest", "marathon", "short_fuse"]

## Old starter kits (before 0.3.36): kept ones become a mode, the rest refund their Markers.
const RETIRED_STARTERS := {"banker_kit": "rich", "collector_kit": 5, "high_roller_kit": 6}


## The run mode's short line: "+$8 to start · payments +15%".
static func mode_line(id: String) -> String:
	var m: Dictionary = STARTERS.get(id, {})
	if m.is_empty():
		return "The house rules, nothing extra."
	var bits := []
	if m.get("practice", false):
		bits.append("$%d to start" % (START_CASH + int(m.get("cash", 0))))
	elif m.has("cash"):
		bits.append("+$%d to start" % m.cash)
	if m.has("interest"):
		bits.append("interest up to +$%d" % m.interest)
	if m.has("stack"):
		bits.append("+%d chips" % m.stack)
	if m.has("spins"):
		bits.append("+%d ball%s a table" % [m.spins, "" if m.spins == 1 else "s"])
	if m.has("discount"):
		bits.append("Cage $%d off" % m.discount)
	if m.has("rare_balls"):
		bits.append("%d rare balls" % m.rare_balls)
	if m.get("no_twists", false):
		bits.append("no Enforcer twists")
	if m.get("practice", false):
		bits.append("practice: no Markers, Feats or records")
	else:
		bits.append("payments +%d%%" % int(round((m.get("target_x", 1.0) - 1.0) * 100.0)))
	return " · ".join(bits)


const LOU_STAKE := 3
const LOU_PAYOUT := 9


## The Almanac's categories: [title, source table name, ids]. Every item appears exactly once.
const ALMANAC := [
	["BOX CHIPS", "CHIPS", ["even_stevens", "box_office", "coin_purse", "streak_rider", "odds_maker"]],
	["SCORING CHIPS", "CHIPS", ["perm", "magnet", "mirror", "porch_light", "black_cat", "red_herring", "street_light", "wheel_spoke", "hedge", "croupier", "collector", "ledger"]],
	["GROWTH CHIPS", "CHIPS", ["compounding", "snowball", "jar", "seedling", "echo", "keystone", "tall_stack", "wind_up", "ivory_tower"]],
	["MODIFIER CHIPS", "CHIPS", ["kingmaker", "ace", "crown", "bridge"]],
	["HOARD CHIPS", "CHIPS", ["deep_pockets", "chip_leader", "whale", "full_felt", "gallery", "shopaholic"]],
	["MYTHIC CHIPS", "CHIPS", ["lightning_rod", "gravity_well", "philosophers_stone", "hall_of_mirrors", "doppelganger", "open_house", "grand_collection"]],
	["CROWD CHIPS", "CHIPS", ["tower", "block_captain", "landlord", "packed_house"]],
	["CLUSTER CHIPS", "CHIPS", ["hinge", "street_sign", "corner_post", "six_shooter"]],
	["SCALING CHIPS", "CHIPS", ["compound", "landslide", "jackpot_bell", "war_chest", "fractal"]],
	["CHAIN CHIPS", "CHIPS", ["conductor", "relay", "fuse", "spotlight", "crescendo", "block_party", "true_colours", "amplifier"]],
	["ZERO CHIPS", "CHIPS", ["wildcard_zero", "sentinel", "green_thumb"]],
	["PATTERN CHIPS", "CHIPS", ["odd_fellow", "even_keel", "low_roller", "penthouse", "prime_time", "square_deal", "teen_idol", "fibonacci", "nickel", "seventh_heaven", "last_digit"]],
	["WATCH CHIPS", "CHIPS", ["dozen_watch", "pillar", "doorbell", "clover", "far_side", "night_owl", "heart_of_gold"]],
	["CASH & TIME CHIPS", "CHIPS", ["mint", "penny", "tip_jar", "signpost", "piggy_bank", "golden_goose", "spare_key", "respin"]],
	["BALLS", "BALLS", ["lucky", "bouncing", "comet", "twin_balls", "cue", "mirror_ball", "piggy", "triplets", "gold", "glass", "avalanche", "rubber", "ripple", "prism", "chain", "scatter", "thief", "ghost", "popcorn", "firework", "bomb"]],
	["NUMBER UPGRADES", "UPGRADES", ["gilded", "double_felt", "diamond", "magnetized", "twin_square", "link", "spoke", "sweet_spot", "lamp", "cornerstone"]],
	["OUTSIDE UPGRADES", "UPGRADES", ["hot", "silk", "gold_trim", "fat_box", "repeat_box", "lucky_colour", "polish"]],
	["PAYOUT RULES", "HOUSE_RULES", ["split_decision", "corner_office", "sevens", "satin_gloves", "high_society", "black_tie", "thirteen", "veterans"]],
	["MULTIPLIER RULES", "HOUSE_RULES", ["red_streak", "hot_hand", "dealer_signature", "momentum", "last_call", "double_down", "late_bloomer"]],
	["SAFETY RULES", "HOUSE_RULES", ["la_partage", "en_prison", "insurance", "zero_tolerance", "rent_control", "patron", "bankroll"]],
	["MONEY RULES", "HOUSE_RULES", ["comped", "compound_interest", "big_spender"]],
	["BRIDGE RULES", "HOUSE_RULES", ["outside_connection", "inside_track", "colour_coded", "rainy_day"]],
	["NUDGE RULES", "HOUSE_RULES", ["soft_touch", "thumb_on_the_rail", "cool_head"]],
	["SCALING RULES", "HOUSE_RULES", ["crowd_pleaser", "purist", "high_stakes", "high_rise", "encore", "second_wind", "standing_ovation", "house_odds"]],
	["TROPHIES", "HOUSE_RULES", ["sals_whistle", "oros_coin", "accountants_book", "velvet_rope", "klines_watch"]],
	["DEALER FAVOURS", "FAVOURS", ["extra_spin", "fat_stack", "head_start"]],
	["DEALER PERKS", "VOUCHERS", ["comp_card", "vip_rack", "patience", "house_credit", "loyalty_card", "high_roller_pass", "night_cap", "back_room", "wild_card"]],
]


static func almanac_table(name: String) -> Dictionary:
	match name:
		"CHIPS":
			return CHIPS
		"UPGRADES":
			return UPGRADES
		"HOUSE_RULES":
			return HOUSE_RULES
		"FAVOURS":
			return FAVOURS
		"BALLS":
			return BALLS
	return VOUCHERS


static func tags_of(id: String) -> Array:
	return TAGS.get(id, [])


static func rarity_of(id: String) -> String:
	return RARITY.get(id, BALLS.get(id, {}).get("rarity", "common"))


## Rarer chips arrive already levelled: what you get when you buy or are given one.
const ARRIVAL_LEVEL := {"common": 1, "rare": 2, "legendary": 3, "mythic": 4}


static func arrival_level(kind: String) -> int:
	return int(ARRIVAL_LEVEL.get(rarity_of(kind), 1)) if CHIPS.has(kind) else 1

# --- "Works well with" ------------------------------------------------------------------
## One hand-picked nudge per chip: chips that play off it. Cards name only ones the player has
## already seen, and never say why; working out the synergy is the player's job.
const PAIRS := {
	"tower": ["landlord", "kingmaker"], "block_captain": ["landlord", "packed_house"], "landlord": ["tower", "packed_house"],
	"packed_house": ["block_captain", "tower"],
	"deep_pockets": ["war_chest", "piggy_bank"], "chip_leader": ["whale", "deep_pockets"], "whale": ["chip_leader", "war_chest"],
	"full_felt": ["gallery", "block_party"], "gallery": ["full_felt", "crescendo"], "shopaholic": ["mint", "tip_jar"],
	"lightning_rod": ["kingmaker", "tower"], "gravity_well": ["packed_house", "porch_light"], "philosophers_stone": ["landslide", "ivory_tower"],
	"hall_of_mirrors": ["kingmaker", "conductor"], "doppelganger": ["compounding", "snowball"], "open_house": ["block_captain", "street_light"],
	"grand_collection": ["gallery", "full_felt"],
	"perm": ["kingmaker", "keystone"], "magnet": ["keystone", "spotlight"], "compounding": ["tall_stack", "ivory_tower"],
	"croupier": ["tip_jar", "hedge"], "wildcard_zero": ["sentinel", "green_thumb"], "mint": ["golden_goose", "piggy_bank"],
	"respin": ["wind_up", "night_owl"], "ledger": ["fuse", "block_party"], "collector": ["box_office", "pillar"],
	"bridge": ["doorbell", "street_light"], "mirror": ["relay", "kingmaker"], "porch_light": ["clover", "block_party"],
	"black_cat": ["true_colours", "red_herring"], "penny": ["signpost", "golden_goose"], "snowball": ["fuse", "tall_stack"],
	"street_light": ["doorbell", "bridge"], "red_herring": ["true_colours", "black_cat"], "jar": ["seedling", "ivory_tower"],
	"hedge": ["croupier", "amplifier"], "wheel_spoke": ["clover", "far_side"], "echo": ["fuse", "kingmaker"],
	"ace": ["conductor", "black_cat"], "tip_jar": ["croupier", "hedge"], "green_thumb": ["sentinel", "spare_key"],
	"signpost": ["penny", "coin_purse"], "sentinel": ["wildcard_zero", "green_thumb"], "crown": ["pillar", "conductor"],
	"even_stevens": ["amplifier", "streak_rider"], "box_office": ["collector", "amplifier"], "coin_purse": ["amplifier", "streak_rider"],
	"streak_rider": ["odds_maker", "even_stevens"], "odds_maker": ["streak_rider", "amplifier"], "keystone": ["magnet", "spotlight"],
	"tall_stack": ["snowball", "compounding"], "wind_up": ["respin", "fuse"], "ivory_tower": ["compounding", "snowball"],
	"odd_fellow": ["even_keel", "crescendo"], "even_keel": ["odd_fellow", "crescendo"], "low_roller": ["penthouse", "crescendo"],
	"penthouse": ["low_roller", "crescendo"], "dozen_watch": ["collector", "box_office"], "pillar": ["crown", "collector"],
	"night_owl": ["crescendo", "respin"], "piggy_bank": ["mint", "hedge"], "clover": ["porch_light", "block_party"],
	"doorbell": ["street_light", "magnet"], "prime_time": ["fibonacci", "crescendo"], "square_deal": ["fibonacci", "prime_time"],
	"teen_idol": ["seventh_heaven", "street_light"], "fibonacci": ["prime_time", "square_deal"], "nickel": ["last_digit", "crescendo"],
	"seventh_heaven": ["teen_idol", "last_digit"], "last_digit": ["nickel", "seventh_heaven"], "far_side": ["wheel_spoke", "block_party"],
	"seedling": ["jar", "fuse"], "golden_goose": ["mint", "penny"], "heart_of_gold": ["spotlight", "relay"],
	"spare_key": ["sentinel", "green_thumb"], "conductor": ["kingmaker", "ace"], "relay": ["mirror", "heart_of_gold"],
	"fuse": ["echo", "ledger"], "spotlight": ["keystone", "heart_of_gold"], "crescendo": ["night_owl", "odd_fellow"],
	"block_party": ["clover", "porch_light"], "true_colours": ["red_herring", "black_cat"], "amplifier": ["box_office", "hedge"],
	"kingmaker": ["conductor", "magnet"],
	"hinge": ["corner_post", "perm"], "street_sign": ["six_shooter", "street_light"], "corner_post": ["hinge", "perm"], "six_shooter": ["street_sign", "bridge"],
	"compound": ["kingmaker", "fractal"], "landslide": ["snowball", "echo"], "jackpot_bell": ["seedling", "jar"],
	"war_chest": ["piggy_bank", "golden_goose"], "fractal": ["kingmaker", "ace"],
}


# --- Table styles (Pawn Shop cosmetics; no effect on play) ---------------------------
## Cloths re-cover every table's felt (colour, printed lines, weave). Pocket colours never change.
const CLOTHS := {
	"midnight": {"name": "Midnight Cloth", "felt": "#12234a", "trim": "#c9d1dc", "weave": "pinstripe", "unlock": 1,
		"desc": "Deep blue baize with silver lines."},
	"oxblood": {"name": "Oxblood Cloth", "felt": "#4a1018", "trim": "#f2c14e", "weave": "chevrons", "unlock": 1,
		"desc": "Dark red baize, gold lines, chevron weave."},
	"emerald": {"name": "Emerald Club", "felt": "#0e6b3e", "trim": "#f2c14e", "weave": "diamond", "unlock": 2,
		"desc": "Bright club green with a diamond lattice."},
	"smoke": {"name": "Smoke Cloth", "felt": "#26282e", "trim": "#d08a4a", "weave": "dots", "unlock": 2,
		"desc": "Charcoal baize with copper lines."},
	"royal": {"name": "Royal Cloth", "felt": "#3b1a5c", "trim": "#f2c14e", "weave": "fans", "unlock": 3,
		"desc": "Purple baize with gold art-deco fans."},
	"suede": {"name": "Tan Suede", "felt": "#6b4a2a", "trim": "#f4ead5", "weave": "checks", "unlock": 3,
		"desc": "Warm tan suede with cream lines."},
	"lagoon": {"name": "Teal Lagoon", "felt": "#0e5a5e", "trim": "#bff0ff", "weave": "dots", "unlock": 1,
		"desc": "Sea-glass teal with pale aqua lines."},
	"burgundy": {"name": "Burgundy Velvet", "felt": "#5a1430", "trim": "#f4ead5", "weave": "diamond", "unlock": 2,
		"desc": "Wine-dark velvet with cream lines."},
	"baccarat": {"name": "Baccarat Black", "felt": "#141418", "trim": "#f2c14e", "weave": "fans", "unlock": 4,
		"desc": "Black baize and gold: the high-limit room."},
	"rose_gold": {"name": "Rose Gold Cloth", "felt": "#7a3a44", "trim": "#ffc8a8", "weave": "pinstripe", "unlock": 3,
		"desc": "Dusky rose with blush-gold lines."},
	"ivory_silk": {"name": "Ivory Silk", "felt": "#8a7e66", "trim": "#2a1a10", "weave": "checks", "unlock": 4,
		"desc": "Pale silk with ink-dark lines. Bold."},
	"jade": {"name": "Jade Cloth", "felt": "#1e6a50", "trim": "#e8d8a0", "weave": "chevrons", "unlock": 5,
		"desc": "Polished jade green with old-gold chevrons."},
}
## Finishes re-wood every wheel: its bowl, rails and the turret.
const FINISHES := {
	"walnut": {"name": "Walnut Wheel", "style": "walnut", "wood": "#5a3a1e", "dark": "#2e1c0e", "turret": "#e0b45a", "metal": "#d8a848", "metal_l": "#fff0c0", "material": "wood", "unlock": 1,
		"desc": "Dark walnut with a brass turret."},
	"ebony": {"name": "Ebony Wheel", "style": "ebony", "wood": "#26202a", "dark": "#100c12", "turret": "#c9d1dc", "metal": "#b8c2d0", "metal_l": "#ffffff", "material": "ebony", "unlock": 2,
		"desc": "Black ebony with a chrome turret."},
	"rosewood": {"name": "Rosewood Wheel", "style": "rosewood", "wood": "#7a2e2a", "dark": "#3e1412", "turret": "#f2c14e", "metal": "#f2c14e", "metal_l": "#fff4c8", "material": "wood", "unlock": 2,
		"desc": "Red rosewood with a gold turret."},
	"gold_rim": {"name": "Gilded Wheel", "style": "gilded", "wood": "#d4a03a", "dark": "#6b4a12", "turret": "#fff1b0", "metal": "#f2c14e", "metal_l": "#fffbe0", "material": "brass", "unlock": 3,
		"desc": "Gold leaf, engraved scrollwork, ruby and sapphire studs."},
	"chrome": {"name": "Chrome Wheel", "style": "chrome", "wood": "#8a96a6", "dark": "#3a4250", "turret": "#e8f0ff", "metal": "#d8e2ee", "metal_l": "#ffffff", "material": "steel", "unlock": 3,
		"desc": "Polished steel, cold and modern."},
	"cherry": {"name": "Cherry Wheel", "style": "rosewood", "wood": "#9a3a24", "dark": "#4a160c", "turret": "#e0b45a", "metal": "#d8a848", "metal_l": "#fff0c0", "material": "wood", "unlock": 1,
		"desc": "Bright cherry wood with a brass turret."},
	"bone": {"name": "Bone Wheel", "style": "chrome", "wood": "#d8ccb0", "dark": "#7a6a50", "turret": "#f4ead5", "metal": "#e8dcc0", "metal_l": "#ffffff", "material": "bone", "unlock": 3,
		"desc": "Carved bone and old ivory, warm and pale."},
	"jade_wheel": {"name": "Jade Wheel", "style": "ebony", "wood": "#1e5a44", "dark": "#0a2a1e", "turret": "#e8d8a0", "metal": "#c8b878", "metal_l": "#fff8d8", "material": "stone", "unlock": 4,
		"desc": "Green jade with an old-gold turret."},
	"midnight_chrome": {"name": "Midnight Chrome", "style": "chrome", "wood": "#3a4a6a", "dark": "#141c30", "turret": "#bfe6ff", "metal": "#9ab8e0", "metal_l": "#e8f4ff", "material": "steel", "unlock": 5,
		"desc": "Blued steel that glints like the small hours."},
}


## What a wheel finish is made of (how the ball sounds on it: Sfx.MATERIALS). The house wheel is wood.
static func wheel_material(finish_id: String) -> String:
	return str(FINISHES.get(finish_id, {}).get("material", "wood"))


## Chip skins: the betting chips' colours (1 / 5 / 10 / 25).
const CHIP_SKINS := {
	"monte_carlo": {"name": "Monte Carlo Chips", "cols": ["#efe6f5", "#a98bd6", "#3fb0a6", "#d8b04a"], "unlock": 1,
		"desc": "Pearl, lilac, teal and gold: Riviera money."},
	"neon": {"name": "Neon Chips", "cols": ["#f4f4f4", "#ff4fa3", "#4cc9f0", "#a8ff4f"], "unlock": 2,
		"desc": "Strip-sign pink, cyan and lime."},
	"noir": {"name": "Noir Chips", "cols": ["#c9ccd4", "#7a1f24", "#3a4250", "#1a1a1a"], "unlock": 2,
		"desc": "Silver, oxblood, slate and black."},
	"gold_rush": {"name": "Gold Rush Chips", "cols": ["#f4e3b0", "#e0b45a", "#c9922a", "#8a5a12"], "unlock": 3,
		"desc": "Every chip a shade of gold."},
	"classic": {"name": "Classic Casino Chips", "cols": ["#f4f4f4", "#c0392b", "#2f9e44", "#1a1a1a"], "unlock": 1,
		"desc": "White, red, green and black: the real thing."},
	"pastel": {"name": "Pastel Chips", "cols": ["#fff4e0", "#ffb8c8", "#b8e0ff", "#c8f0c0"], "unlock": 2,
		"desc": "Sugared almonds: blush, sky and mint."},
	"vaporwave": {"name": "Vaporwave Chips", "cols": ["#e0f8ff", "#ff71ce", "#01cdfe", "#b967ff"], "unlock": 3,
		"desc": "Pink, cyan and violet, all neon."},
	"mono": {"name": "Monochrome Chips", "cols": ["#f4f4f4", "#a8a8a8", "#585858", "#202020"], "unlock": 2,
		"desc": "Four greys. Very serious money."},
}
## Collection skins: one set of betting chips for every family in the Casebook's COLLECTION, earned
## (never sold) by seeing every item in that family. They wear like any chip skin (Pawn Shop > STYLES).
const COLLECTION_SKINS := {
	"box_set": {"name": "Box Office Chips", "cols": ["#fff4d6", "#e76f51", "#2a9d8f", "#264653"], "family": "BOX CHIPS",
		"desc": "Ticket-booth red and teal. Earned by completing Box Chips in the Casebook."},
	"scoring_set": {"name": "Scorecard Chips", "cols": ["#f8f9fa", "#ffb703", "#219ebc", "#023047"], "family": "SCORING CHIPS",
		"desc": "Pencil yellow on scoreboard blue. Earned by completing Scoring Chips in the Casebook."},
	"growth_set": {"name": "Greenhouse Chips", "cols": ["#f1faee", "#a7c957", "#6a994e", "#386641"], "family": "GROWTH CHIPS",
		"desc": "Four greens, from shoot to oak. Earned by completing Growth Chips in the Casebook."},
	"modifier_set": {"name": "Crown Jewel Chips", "cols": ["#fdf0d5", "#c1121f", "#669bbc", "#780000"], "family": "MODIFIER CHIPS",
		"desc": "Ruby, sapphire and a velvet cushion. Earned by completing Modifier Chips in the Casebook."},
	"hoard_set": {"name": "Dragon's Hoard Chips", "cols": ["#fff3b0", "#e09f3e", "#9e2a2b", "#540b0e"], "family": "HOARD CHIPS",
		"desc": "Gold coins and dragon red. Earned by completing Hoard Chips in the Casebook."},
	"mythic_set": {"name": "Mythic Chips", "cols": ["#f0e6ff", "#c77dff", "#7b2cbf", "#240046"], "family": "MYTHIC CHIPS",
		"desc": "Starlight violet, deep as legend. Earned by completing Mythic Chips in the Casebook."},
	"crowd_set": {"name": "Full House Chips", "cols": ["#ffe5ec", "#ff8fab", "#fb6f92", "#6d2e46"], "family": "CROWD CHIPS",
		"desc": "Every seat taken, all in pink. Earned by completing Crowd Chips in the Casebook."},
	"cluster_set": {"name": "Constellation Chips", "cols": ["#e0fbfc", "#98c1d9", "#3d5a80", "#1b263b"], "family": "CLUSTER CHIPS",
		"desc": "Night sky blues, points of light. Earned by completing Cluster Chips in the Casebook."},
	"scaling_set": {"name": "Skyscraper Chips", "cols": ["#edf2f4", "#8d99ae", "#ef233c", "#2b2d42"], "family": "SCALING CHIPS",
		"desc": "Steel, glass and a red beacon. Earned by completing Scaling Chips in the Casebook."},
	"chain_set": {"name": "Chain Reaction Chips", "cols": ["#fff1e6", "#f4a261", "#e76f51", "#3a0ca3"], "family": "CHAIN CHIPS",
		"desc": "Fuse orange, sparking into indigo. Earned by completing Chain Chips in the Casebook."},
	"zero_set": {"name": "House Green Chips", "cols": ["#e9f5db", "#52b788", "#1b4332", "#081c15"], "family": "ZERO CHIPS",
		"desc": "The zero's green, in every shade. Earned by completing Zero Chips in the Casebook."},
	"pattern_set": {"name": "Kaleidoscope Chips", "cols": ["#fefae0", "#ffafcc", "#a2d2ff", "#cdb4db"], "family": "PATTERN CHIPS",
		"desc": "Patterns that never repeat. Earned by completing Pattern Chips in the Casebook."},
	"watch_set": {"name": "Night Watch Chips", "cols": ["#e5e5e5", "#fca311", "#14213d", "#000000"], "family": "WATCH CHIPS",
		"desc": "Lamplight on the midnight shift. Earned by completing Watch Chips in the Casebook."},
	"cash_set": {"name": "Bank Vault Chips", "cols": ["#f5f3f4", "#b1a7a6", "#d4af37", "#161a1d"], "family": "CASH & TIME CHIPS",
		"desc": "Brushed steel and a gold dial. Earned by completing Cash & Time Chips in the Casebook."},
	"balls_set": {"name": "Ivory Ball Chips", "cols": ["#fffcf2", "#eae0d5", "#c6ac8f", "#5e503f"], "family": "BALLS",
		"desc": "Polished like a fresh ivory ball. Earned by completing Balls in the Casebook."},
	"number_set": {"name": "Gilded Number Chips", "cols": ["#fff8e1", "#ffd166", "#cc9a06", "#4a3b00"], "family": "NUMBER UPGRADES",
		"desc": "Gold leaf, worth 40 to 1. Earned by completing Number Upgrades in the Casebook."},
	"outside_set": {"name": "Silk Box Chips", "cols": ["#fdf6fd", "#e0aaff", "#9d4edd", "#3c096c"], "family": "OUTSIDE UPGRADES",
		"desc": "Embroidered silk, box by box. Earned by completing Outside Upgrades in the Casebook."},
	"payout_set": {"name": "High Society Chips", "cols": ["#ffffff", "#d9d9d9", "#000000", "#b08d57"], "family": "PAYOUT RULES",
		"desc": "Black tie, white gloves, brass. Earned by completing Payout Rules in the Casebook."},
	"multiplier_set": {"name": "Hot Hand Chips", "cols": ["#fff0f3", "#ff4d6d", "#ff8800", "#590d22"], "family": "MULTIPLIER RULES",
		"desc": "Too hot to hold. Earned by completing Multiplier Rules in the Casebook."},
	"safety_set": {"name": "Safety Net Chips", "cols": ["#f8f9fa", "#adb5bd", "#0077b6", "#03045e"], "family": "SAFETY RULES",
		"desc": "Lifeguard blue. Nothing falls through. Earned by completing Safety Rules in the Casebook."},
	"money_set": {"name": "Comped Chips", "cols": ["#fefae0", "#dda15e", "#606c38", "#283618"], "family": "MONEY RULES",
		"desc": "Old money: olive and tan. Earned by completing Money Rules in the Casebook."},
	"nudge_set": {"name": "Sleight Chips", "cols": ["#e8f1f2", "#7fd1ae", "#ffb703", "#8338ec"], "family": "NUDGE RULES",
		"desc": "Palmed, not played. Earned by completing Nudge Rules in the Casebook."},
	"bridge_set": {"name": "Bridge Chips", "cols": ["#f0efeb", "#ffc8dd", "#b5e48c", "#34a0a4"], "family": "BRIDGE RULES",
		"desc": "Painted ironwork at dawn. Earned by completing Bridge Rules in the Casebook."},
	"scaling_rules_set": {"name": "Standing Ovation Chips", "cols": ["#fff5f5", "#ffbe0b", "#fb5607", "#8338ec"], "family": "SCALING RULES",
		"desc": "Spotlights and roses on stage. Earned by completing Scaling Rules in the Casebook."},
	"trophy_set": {"name": "Trophy Cabinet Chips", "cols": ["#fdfcdc", "#fed9b7", "#f07167", "#0081a7"], "family": "TROPHIES",
		"desc": "A shelf of things you took off them. Earned by completing Trophies in the Casebook."},
	"favour_set": {"name": "Dealer's Favour Chips", "cols": ["#e9ecef", "#2d6a4f", "#d00000", "#212529"], "family": "DEALER FAVOURS",
		"desc": "The dealer's tie, vest and cuff. Earned by completing Dealer Favours in the Casebook."},
	"perk_set": {"name": "VIP Card Chips", "cols": ["#faf3dd", "#c8d5b9", "#8fc0a9", "#4a7c59"], "family": "DEALER PERKS",
		"desc": "A members-only card, mint green. Earned by completing Dealer Perks in the Casebook."},
}
## Ball trails: the plain ball's trail as it rolls (special balls keep their own).
const TRAILS := {
	"comet_blue": {"name": "Comet Trail", "col": "#7fb8ff", "unlock": 1, "desc": "A cold blue streak behind the ball."},
	"ember": {"name": "Ember Trail", "col": "#ff7a3d", "sparkle": true, "unlock": 2, "desc": "Sparks and embers behind the ball."},
	"rainbow": {"name": "Rainbow Trail", "col": "rainbow", "unlock": 3, "desc": "Every colour of the strip, one after another."},
	"gold_dust": {"name": "Gold Dust Trail", "col": "#f2c14e", "sparkle": true, "unlock": 4, "desc": "The ball sheds gold glitter as it rolls."},
	"ghost_wisp": {"name": "Ghost Wisp Trail", "col": "#d8e4ff", "unlock": 2, "desc": "A pale wisp that lingers."},
	"emerald_trail": {"name": "Emerald Trail", "col": "#3ad07a", "unlock": 1, "desc": "A lucky green streak."},
	"bubblegum": {"name": "Bubblegum Trail", "col": "#ff8fc8", "unlock": 1, "desc": "Pink and sweet, all the way round."},
}
## Lamps: the shade and light of the lamp over the home table.
const LAMPS := {
	"ruby": {"name": "Ruby Lamp", "shade": "#7a1a24", "light": "#ff9a8a", "unlock": 1, "desc": "Red glass, a rosy glow."},
	"amber": {"name": "Amber Lamp", "shade": "#8a5a12", "light": "#ffc46a", "unlock": 1, "desc": "Honey glass, a deep warm glow."},
	"tiffany": {"name": "Tiffany Lamp", "shade": "#2a7a8a", "light": "#bff0ff", "unlock": 2, "desc": "Turquoise leaded glass, a cool glow."},
	"neon_lamp": {"name": "Neon Lamp", "shade": "#3a1a5a", "light": "#ff6bd8", "unlock": 3, "desc": "A bar-sign pink hum."},
	"bankers": {"name": "Banker's Lamp", "shade": "#1e6a3a", "light": "#fff0b0", "unlock": 1, "desc": "Green glass and brass, like a counting house."},
	"ice": {"name": "Ice Lamp", "shade": "#a8d8f0", "light": "#e8f8ff", "unlock": 2, "desc": "Frosted glass, a cold white light."},
	"sunset": {"name": "Sunset Lamp", "shade": "#c84a2a", "light": "#ffb070", "unlock": 3, "desc": "Orange glass, golden-hour glow."},
}
## Table decor: little things to set on the home screen's table. Unlike the other styles you
## can have several out at once (DECOR_MAX), each on its own spot on the rail.
const DECOR := {
	"fern": {"name": "Potted Fern", "unlock": 2, "desc": "A little green in the corner. It sways when nobody's looking."},
	"cactus": {"name": "Cactus", "unlock": 2, "desc": "Prickly, patient, and in a lucky red pot."},
	"duck": {"name": "Rubber Duck", "unlock": 2, "desc": "Bobs along the rail. Nobody knows whose it is."},
	"cocktail": {"name": "Cocktail", "unlock": 2, "desc": "On the house. A cherry and a little umbrella."},
	"dice": {"name": "Lucky Dice", "unlock": 2, "desc": "A pair of red dice, always showing seven."},
	"lucky_cat": {"name": "Lucky Cat", "unlock": 3, "desc": "Waves you in. Good fortune, in gold and white."},
	"teddy": {"name": "Teddy Bear", "unlock": 3, "desc": "A brown bear with a bow, keeping your seat warm."},
	"panda": {"name": "Panda Plush", "unlock": 4, "desc": "A round, soft panda. It's seen a lot of spins."},
	"fishbowl": {"name": "Goldfish Bowl", "unlock": 4, "desc": "One goldfish, doing laps. Its name is Marker."},
	"trophy": {"name": "Gold Trophy", "unlock": 5, "desc": "For the high roller. Polished every night."},
	"horseshoe": {"name": "Lucky Horseshoe", "unlock": 1, "desc": "Hung the right way up, so the luck can't fall out."},
	"potted_clover": {"name": "Potted Clover", "unlock": 1, "desc": "In a little pot. Someone counted the leaves twice."},
	"money_plant": {"name": "Money Plant", "unlock": 3, "desc": "Coins for leaves. Water it with tips."},
	"crystal_ball": {"name": "Crystal Ball", "unlock": 3, "desc": "It knows where the ball will land. It isn't telling."},
	"champagne": {"name": "Champagne Bucket", "unlock": 4, "desc": "On ice, for the big night."},
	"slot_machine": {"name": "Tiny Slot Machine", "unlock": 6, "desc": "Three sevens, forever. Wrong game, right spirit."},
}
const DECOR_MAX := 3   ## decorations out on the table at once
## The lounge: the room around the home screen's table, furnished piece by piece. Like decor, any
## number can be out at once (they each have their own place in the room).
const LOUNGE := {
	"chandelier": {"name": "Crystal Chandelier", "short": "LIGHTS", "unlock": 3, "desc": "Hung over the room, its drops catching the light."},
	"bar": {"name": "Back Bar", "unlock": 3, "desc": "A long bar with a mirror and a shelf of bottles, lit from below."},
	"piano": {"name": "Lounge Pianist", "unlock": 5, "desc": "A grand piano in the corner and someone playing it, softly, all night."},
	"palms": {"name": "Potted Palms", "unlock": 2, "desc": "A pair of tall palms, for a touch of the tropics indoors."},
	"neon_sign": {"name": "Neon Sign", "unlock": 4, "desc": "LUCKY, in pink neon. One letter flickers. It's meant to."},
}
## Styles where several can be out at once: kind -> how many.
const MULTI_STYLES := {"decor": DECOR_MAX, "lounge": 5}
## Ball skins: how the plain (Ivory) ball looks. Special balls keep their own look.
## mark: "" plain, "stripe" a band, "eight" a pool-ball spot, "veins" marbling, "glow" a halo.
const BALL_SKINS := {
	"pearl": {"name": "Pearl Ball", "base": "#f4f0f8", "rim": "#a8a0b8", "mark": "", "sheen": "#ffd8f0", "unlock": 1,
		"desc": "A pearl with a pink sheen."},
	"marble": {"name": "Marble Ball", "base": "#e8e4dc", "rim": "#8a8478", "mark": "veins", "line": "#6a7080", "unlock": 2,
		"desc": "Polished marble, grey veins and all."},
	"eight_ball": {"name": "Eight Ball", "base": "#1a1a1e", "rim": "#000000", "mark": "eight", "line": "#f4f4f4", "unlock": 3,
		"desc": "The pool hall's favourite. Bad luck elsewhere; fine here."},
	"gold_plated": {"name": "Gold-Plated Ball", "base": "#f2c14e", "rim": "#8a6414", "mark": "stripe", "line": "#fff1a8", "unlock": 4,
		"desc": "Gold plate with a bright band. Looks only: it pays like Ivory."},
	"glow": {"name": "Glow Ball", "base": "#d8ffe8", "rim": "#3ad07a", "mark": "glow", "line": "#7affb0", "unlock": 5,
		"desc": "Glows in the dark, so you never lose it on the wheel."},
}

## Every kind of style the Pawn Shop sells: [settings key, row title, table].
const STYLE_KINDS := [["cloth", "TABLE CLOTH"], ["finish", "WHEEL FINISH"], ["chip_skin", "BETTING CHIPS"], ["ball_skin", "BALL"], ["trail", "BALL TRAIL"], ["lamp", "TABLE LAMP"], ["decor", "TABLE DECOR"], ["lounge", "LOUNGE"]]


static func style_table(kind: String) -> Dictionary:
	match kind:
		"cloth":
			return CLOTHS
		"finish":
			return FINISHES
		"chip_skin":
			return CHIP_SKINS.merged(COLLECTION_SKINS)
		"ball_skin":
			return BALL_SKINS
		"trail":
			return TRAILS
		"lamp":
			return LAMPS
		"decor":
			return DECOR
		"lounge":
			return LOUNGE
	return {}


# --- Felt upgrades -------------------------------------------------------------------
## target: "number" (any pocket) or "outside" (column/dozen)
const UPGRADES := {
	"gilded": {"name": "Gilded Number", "desc": "A straight bet on this number pays 40 to 1 (not 35).", "more": "Normally 35:1.", "target": "number",
		"price": 8, "tier": 0, "note": "Rewrites a printed payout on the felt."},
	"hot": {"name": "Hot Column/Dozen", "desc": "Bets on this column or dozen pay 3 to 1 (not 2).", "target": "outside",
		"price": 6, "tier": 0, "note": "Turns a 2:1 outside box into 3:1."},
	"link": {"name": "Neighbour Link", "desc": "Ball lands here: chips next to it pay 1/4 of their odds.", "target": "number",
		"price": 4, "tier": 0, "note": "A 'neighbours' call bet made physical on the layout."},
	"double_felt": {"name": "Double Felt", "desc": "Bets and chips on this number score x2.", "target": "number",
		"price": 12, "tier": 0, "note": "Thick felt for a favourite number."},
	"diamond": {"name": "Diamond Square", "desc": "Ball lands here: your chips on it gain a level.", "target": "number",
		"price": 10, "tier": 0, "note": "A square that polishes whatever sits on it."},
	"magnetized": {"name": "Magnetized Square", "desc": "Chips here also pay half when a number touching it wins.", "target": "number",
		"price": 6, "tier": 0, "note": "A Magnet built into the felt itself."},
	"twin_square": {"name": "Twin Square", "desc": "Chips here also pay when its mirror number wins.", "target": "number",
		"price": 8, "tier": 0, "note": "Stitches a square to its twin at the far end of the layout."},
	"spoke": {"name": "Spoke Square", "desc": "Ball lands here: chips on its wheel neighbours pay half.", "target": "number",
		"price": 7, "tier": 2, "note": "Ties a square of the felt to its neighbours on the wheel."},
	"gold_trim": {"name": "Gold Trim", "desc": "This box pays +0.5 to 1 more, and +$1 per winning bet/chip.", "target": "outside",
		"price": 6, "tier": 0, "note": "Gilt edging for one of the long boxes."},
	"fat_box": {"name": "Fat Box", "desc": "Winning bets and chips here: +2 Take per chip.", "target": "outside",
		"price": 3, "tier": 0, "note": "A bigger box pays bigger, chip by chip."},
	"repeat_box": {"name": "Repeat Box", "desc": "This box wins twice in a row: its bets and chips score x2.", "target": "outside",
		"price": 9, "tier": 2, "note": "Rewards the streaks gamblers swear by."},
	"lucky_colour": {"name": "Lucky Colour", "desc": "This colour box pays 2 to 1 (not 1 to 1).", "target": "even",
		"price": 8, "tier": 0, "note": "One 'safe' box that pays like a column."},
	"lamp": {"name": "Lucky Lamp", "desc": "Ball lands here: +$3.", "target": "number",
		"price": 3, "tier": 0, "note": "A lamp over one square of the felt that pays the player."},
	"silk": {"name": "Silk Box", "desc": "Losing bets on this box don't cost you Take.", "more": "Normally every losing bet comes off the spin's Take. Bets here are spared.", "target": "outside", "levels": false,
		"price": 5, "tier": 0, "note": "A safety net woven into one outside box."},
	"sweet_spot": {"name": "Sweet Spot", "desc": "Ball lands here: every bet covering it scores x1.5.", "target": "number",
		"price": 11, "tier": 2, "note": "One square where every kind of bet pays better."},
	"cornerstone": {"name": "Cornerstone", "desc": "Ball lands here: line bets and chips over it score x2.", "target": "number",
		"price": 6, "tier": 0, "note": "Rewards building inside bets around one square of the grid."},
	"polish": {"name": "Chip Polish", "desc": "One of your chips on the felt gains a level.", "target": "chip", "levels": false,
		"price": 7, "tier": 0, "note": "A buff and a shine: one level, any chip, no twin needed."},
}

# --- House Rules (relics) ---------------------------------------------------------------
const HOUSE_RULES := {
	"la_partage": {"name": "La Partage", "desc": "Ball lands on 0: lost even-money bets cost half the Take.", "more": "Even-money bets: red, black, odd, even, 1-18 and 19-36.",
		"price": 5, "tier": 0, "note": "A real French-table rule."},
	"red_streak": {"name": "Red Streak", "desc": "Ball lands on red: Take +10% per red just before it.", "more": "The first red is x1, the second in a row x1.1, the third x1.2. Any other pocket resets it.",
		"price": 8, "tier": 0, "note": "Plays on the gambler's belief in streaks; the odds stay fair."},
	"rent_control": {"name": "Rent Control", "desc": "Every payment you owe is 10% smaller.",
		"price": 12, "tier": 0, "note": "Haggling with the Owner over the vig."},
	"thirteen": {"name": "Thirteen", "desc": "Straight bets on 13 pay nothing; ones next to 13 score x2.", "more": "Covers your number chips too. Next to = directly above, below, left or right on the felt.",
		"price": 7, "tier": 0, "note": "Superstition around a specific number on the layout."},
	"en_prison": {"name": "En Prison", "desc": "Ball lands on 0: losing even-money bets stay for next spin.", "more": "They ride again on the next spin. Even-money bets: red, black, odd, even, 1-18 and 19-36.",
		"price": 5, "tier": 2, "note": "A real French-table rule: the bet is 'imprisoned'."},
	"hot_hand": {"name": "Hot Hand", "desc": "Same number wins twice in a row: that spin's Take x4.",
		"price": 12, "tier": 3, "note": "Every roulette player has seen a number hit twice."},
	"dealer_signature": {"name": "Dealer's Signature", "desc": "Ball within 3 wheel pockets of the last ball: Take x1.5.",
		"price": 7, "tier": 3, "note": "The myth that a croupier's throw lands in the same sector."},
	"split_decision": {"name": "Split Decision", "desc": "Split, street, corner and six-line bets pay +1 to 1 more.",
		"price": 6, "tier": 0, "note": "Rewrites the printed odds of the inside bets."},
	"sevens": {"name": "Lucky Sevens", "desc": "Bets and chips on 7, 17 and 27 score double.",
		"price": 6, "tier": 0, "note": "The oldest superstition on the floor, printed onto the felt."},
	"satin_gloves": {"name": "Satin Gloves", "desc": "Even-money bets pay 1.5 to 1 (not 1 to 1).", "more": "Even-money bets: red, black, odd, even, 1-18 and 19-36.",
		"price": 9, "tier": 0, "note": "The high-limit room's courtesy: better odds on the 'safe' bets."},
	"last_call": {"name": "Last Call", "desc": "The last spin at every table scores double.",
		"price": 8, "tier": 0, "note": "The bar's closing: everyone bets bigger on the final ball."},
	"comped": {"name": "Comped Drinks", "desc": "+$3 every time you clear a table.",
		"price": 5, "tier": 0, "note": "The house keeps its regulars happy."},
	"insurance": {"name": "Insurance", "desc": "Your biggest losing bet each spin costs you nothing.", "more": "It doesn't count against your Take.",
		"price": 8, "tier": 0, "note": "Named for the real side bet that protects a hand."},
	"high_society": {"name": "High Society", "desc": "Column and dozen bets pay 3 to 1 (not 2 to 1).",
		"price": 8, "tier": 2, "note": "The high-limit room's better odds on the long boxes."},
	"black_tie": {"name": "Black Tie", "desc": "Bets and chips on black numbers score x1.5.",
		"price": 7, "tier": 0, "note": "A dress code for the felt: black is formal, and it pays."},
	"zero_tolerance": {"name": "Zero Tolerance", "desc": "Ball lands on 0: losing bets don't cost you Take.", "more": "Normally every losing bet comes off the spin's Take.",
		"price": 9, "tier": 2, "note": "A house that forgives the green pocket."},
	"bankroll": {"name": "Bankroll", "desc": "+1 wild chip in your next hand, every spin.",
		"price": 5, "tier": 0, "note": "The house tops up your rack."},
	"compound_interest": {"name": "Compound Interest", "desc": "Clear a table: +$1 for every $10 you hold.",
		"price": 5, "tier": 0, "note": "Your cash earns interest in the Cage."},
	"double_down": {"name": "Double Down", "desc": "The first spin at every table scores double.",
		"price": 7, "tier": 0, "note": "Come out swinging."},
	"corner_office": {"name": "Corner Office", "desc": "Corner bets (4 numbers) pay 10 to 1 (not 8 to 1).",
		"price": 5, "tier": 0, "note": "The best seat on the felt is a corner."},
	"big_spender": {"name": "Big Spender", "desc": "A spin scoring 50+ Take (after losses) also pays +$3.",
		"price": 7, "tier": 0, "note": "Big nights get comped."},
	"patron": {"name": "Patron", "desc": "Enforcer tables give you 1 extra ball.",
		"price": 6, "tier": 2, "note": "Someone upstairs likes you."},
	"late_bloomer": {"name": "Late Bloomer", "desc": "From each table's 4th spin on, Take x1.5.",
		"price": 8, "tier": 2, "note": "The longer you sit, the better it gets."},
	"veterans": {"name": "Old Timers", "desc": "Your chips at level 3 or more score x1.5.",
		"price": 10, "tier": 2, "note": "Respect for the chips that have been around."},
	# Nudge rules: moving the ball, or being the kind of player who doesn't need to.
	"soft_touch": {"name": "Soft Touch", "desc": "+1 nudge at every table.",
		"price": 5, "tier": 0, "note": "A fingertip on the rail, and nobody saw a thing."},
	"thumb_on_the_rail": {"name": "Thumb on the Rail", "desc": "Each pocket you nudge the ball: that spin's Take +25%.", "more": "Three pockets in one spin is x1.75.",
		"price": 8, "tier": 0, "note": "The harder you lean, the better it pays."},
	"cool_head": {"name": "Cool Head", "desc": "Every scoring spin: Take +15% per nudge you still have.", "more": "Counts the nudges left after this spin's.",
		"price": 8, "tier": 0, "note": "The best move is the one you never had to make."},
	"momentum": {"name": "Momentum", "desc": "Take +25% for each scoring spin in a row before this one.", "more": "A spin that scores no more than it loses resets it.",
		"price": 13, "tier": 2, "note": "The gambler's 'hot table', paid out as a growing multiplier."},
	# Bridges: one way of betting feeds another.
	"outside_connection": {"name": "Outside Connection", "desc": "Dozen or column wins: +1 Take per chip level inside it.",
		"price": 6, "tier": 0, "note": "Bridges outside bets and number chips."},
	"inside_track": {"name": "Inside Track", "desc": "A line bet wins: your chip on that number gains a level.", "more": "Line bets: split, street, corner and six-line. One chip, up to level 5.",
		"price": 6, "tier": 0, "note": "Bridges inside bets and number chips."},
	"colour_coded": {"name": "Colour Coded", "desc": "Red/black bet wins: +1 Take per level of your chips on it.", "more": "Counts the levels of your chips on numbers of that colour.",
		"price": 5, "tier": 0, "note": "Bridges even-money bets and number chips."},
	# Trophies: only from an Enforcer's stash, never sold in the Cage.
	"sals_whistle": {"name": "Sal's Whistle", "desc": "Every 3rd spin at a table scores x1.5.", "price": 12, "tier": 0, "trophy": true,
		"note": "Big Sal called his spins; now you call yours."},
	"oros_coin": {"name": "Oro's Coin", "desc": "Ball lands on 0: +10 Take, then that spin's Take x2.", "price": 12, "tier": 0, "trophy": true,
		"note": "Madame Oro's lucky green coin."},
	"accountants_book": {"name": "Accountant's Book", "desc": "+$1 each spin an outside bet wins.", "price": 12, "tier": 0, "trophy": true,
		"note": "Balanced books, in your favour for once."},
	"velvet_rope": {"name": "Velvet Rope", "desc": "+1 wild chip in your next hand, every spin.", "price": 12, "tier": 0, "trophy": true,
		"note": "The VIP line moves fast."},
	"klines_watch": {"name": "Kline's Watch", "desc": "+1 ball at every table.", "price": 12, "tier": 0, "trophy": true,
		"note": "He was always early. Now you are too."},
	# Scaling rules: they grow with the build.
	"crowd_pleaser": {"name": "Crowd Pleaser", "desc": "Spin scores: Take +10% per chip on the ball's colour.", "more": "Counts your permanent chips on numbers of the colour that hit.",
		"price": 13, "tier": 0, "note": "The more you've built, the louder the room gets."},
	"purist": {"name": "Purist", "desc": "Take x2 on a spin where only straight bets won.",
		"price": 9, "tier": 0, "note": "No hedging, no splits: just numbers."},
	"high_rise": {"name": "High Rise", "desc": "Your chips at level 4 or more score x2.", "more": "Stacks with Old Timers.",
		"price": 9, "tier": 0, "note": "The penthouse stacks: chips piled high enough get the top-floor rate."},
	"encore": {"name": "Encore", "desc": "Extra balls (past the table's usual count) score x2.", "more": "An extra ball is any past the table's usual count: respins, Second Wind...",
		"price": 8, "tier": 0, "note": "The crowd wants one more spin, and pays to see it."},
	"second_wind": {"name": "Second Wind", "desc": "First straight-bet win at each table: +1 ball.", "more": "Once per table. Number chips count as straight bets.",
		"price": 6, "tier": 0, "note": "A number hit buys you another go at the wheel."},
	"standing_ovation": {"name": "Standing Ovation", "desc": "Your first extra ball at a table earns one more.",
		"price": 12, "tier": 0, "note": "The crowd won't let the wheel stop."},
	"house_odds": {"name": "House Odds", "desc": "Own 3+ box chips: outside bets pay +1 to 1 more.", "more": "Box chips: chips that go on outside boxes, wherever you own them. Outside boxes: red/black, odd/even, 1-18/19-36, dozens, columns.",
		"price": 13, "tier": 0, "note": "Own enough of the outside and the house starts paying like it's yours."},
	"high_stakes": {"name": "High Stakes", "desc": "Every chip of your hand down (6+): Take x1.5.",
		"price": 8, "tier": 0, "note": "Push the pile in and the house pays attention."},
	"rainy_day": {"name": "Rainy Day Fund", "desc": "A spin that scores no Take pays +$2.",
		"price": 5, "tier": 0, "note": "Bridges a cautious layout and a cash build: even bad spins pay."},
}

# --- Unlockable table features --------------------------------------------------------------
const FEATURES := {
}

# --- Enforcers (boss tables) -----------------------------------------------------------------
const ENFORCERS := {
	# Each novel wheel has its own Enforcer, met only on that wheel (always, in place of one of Act I's).
	"twins": {"name": "The Twins", "rule": "one_ball", "wheel": "twin", "trophy": "sals_whistle",
		"desc": "Two balls drop, but only the better one counts for you.",
		"intro": "One of us always wins, darling. The other one just watches.",
		"defeat": "...We'll call it a draw. Separately."},
	"mechanic": {"name": "The Mechanic", "rule": "shifty", "wheel": "crooked", "trophy": "klines_watch",
		"desc": "The fat pockets move every 2 spins, not just every table.",
		"intro": "I keep this wheel honest. Honestly crooked. And I keep it moving.",
		"defeat": "Huh. You read the wheel better than I set it."},
	"ringmaster": {"name": "The Ringmaster", "rule": "reverse_arc", "wheel": "carousel", "trophy": "velvet_rope",
		"desc": "The hot arc runs backwards, 2 pockets a spin.",
		"intro": "Ladies and gentlemen, the carousel runs the other way tonight!",
		"defeat": "...And the crowd goes home. Well done."},
	"bookie": {"name": "The Bookie", "rule": "short_odds", "wheel": "mini", "trophy": "sals_whistle",
		"desc": "Every winning bet pays one less (never below evens).",
		"intro": "Small wheel, small odds, sweetheart. I set the prices round here.",
		"defeat": "...I'll have to rewrite my book. In pencil."},
	"sweeper": {"name": "The Sweeper", "rule": "zero_sweep", "wheel": "american", "trophy": "oros_coin",
		"desc": "Any zero sweeps a fifth of this table's Take away.",
		"intro": "Three zeros on this wheel, friend. Every one of them is my broom.",
		"defeat": "Clean table. Not the way I like it, but clean."},
	"cardsharp": {"name": "The Cardsharp", "rule": "marked", "wheel": "no_zero", "trophy": "klines_watch",
		"desc": "The last number that hit is marked: chips on it can't score.",
		"intro": "No zero on my wheel, so I keep my own edge. Watch the marked card.",
		"defeat": "You read the deck better than I dealt it."},
	"accountant": {"name": "The Accountant", "rule": "no_outside", "trophy": "accountants_book",
		"desc": "Outside bets are off the books: they can't be placed and don't pay.",
		"intro": "Mr. Vance doesn't like round numbers. Inside bets only tonight.",
		"defeat": "...The ledger balances. For now."},
	"oro": {"name": "Madame Oro", "rule": "zero_tax", "trophy": "oros_coin",
		"desc": "Every zero costs you 10% of the Take you've built.",
		"intro": "Green is my favourite colour, darling. Every time it comes up, I take a cut.",
		"defeat": "Lucky. Luck doesn't last in this building."},
	"vic": {"name": "Vic \"The Rake\"", "rule": "frozen", "trophy": "sals_whistle",
		"desc": "Your biggest permanent chip is frozen and pays nothing this table.",
		"intro": "Nice stack. Be a shame if it couldn't move.",
		"defeat": "Vance is gonna hear about this."},
	"sal": {"name": "Big Sal", "rule": "called", "trophy": "sals_whistle",
		"desc": "Every 3rd spin is called: you can't place new bets on it.",
		"intro": "I call the spins at my table. You just watch.",
		"defeat": "Huh. Didn't call that one."},
	"duchess": {"name": "The Duchess", "rule": "crowd", "trophy": "oros_coin",
		"desc": "Piles are vulgar: any bet of 3 or more chips on one spot pays half.",
		"intro": "Darling, nobody needs that many chips in one place. Spread them out or pay for it.",
		"defeat": "How very... democratic of you."},
	"tempo": {"name": "Miss Tempo", "rule": "tempo", "trophy": "sals_whistle",
		"desc": "Keep the beat: every spin that scores nothing costs 10% of the Take you've built.",
		"intro": "One, two, one, two. Miss a beat and the band stops playing for you.",
		"defeat": "You kept time. Barely."},
	"timekeeper": {"name": "The Timekeeper", "rule": "clock", "trophy": "klines_watch",
		"desc": "The clock is running: the payment grows by 5% every spin.",
		"intro": "Every tick costs you. I'd hurry.",
		"defeat": "...Time's up. For me, apparently."},
	"ilsa": {"name": "Countess Ilsa", "rule": "no_repeat", "trophy": "velvet_rope",
		"desc": "No encores: you can't bet on a spot you bet on last spin.",
		"intro": "The same bet twice? How dreadfully dull. I won't allow it.",
		"defeat": "At least you were never boring."},
	"juggler": {"name": "The Juggler", "rule": "juggle", "trophy": "klines_watch",
		"desc": "Scrambles your bag: the order is hidden and reshuffled every throw; extra pockets score half.",
		"intro": "Watch the balls, friend. No, the other ones. Keep watching.",
		"defeat": "You kept your eye on them. Nobody does that."},
	"collector": {"name": "The Collector", "rule": "deposit", "trophy": "oros_coin",
		"desc": "Holds your two best balls as a deposit: they're Ivory at this table.",
		"intro": "Such lovely balls. I'll mind them for you. You'll get them back. Probably.",
		"defeat": "A deal's a deal. Here. Polish them, they're filthy."},
	# Act II: the Floor Above (nights 5-7), then the Owner on night 8.
	"inspector": {"name": "The Inspector", "rule": "no_inside", "trophy": "accountants_book", "act": 2, "bag": "check",
		"desc": "Inside bets are under review, and so is your fanciest ball: it throws as Ivory.",
		"intro": "Gaming commission. Routine check. Keep your chips in the middle of the squares, please.",
		"defeat": "Everything appears to be... in order. How irritating."},
	"velvet": {"name": "Velvet", "rule": "drain", "trophy": "velvet_rope", "act": 2,
		"desc": "The room has a minimum: every hand is 1 inside and 1 outside chip short.",
		"intro": "Upstairs, darling, we don't count chips. We just watch them leave.",
		"defeat": "You kept some. How quaint."},
	"kline": {"name": "Mr. Kline", "rule": "short", "trophy": "klines_watch", "act": 2,
		"desc": "A short table: only 4 spins to make the payment.",
		"intro": "I'm a busy man. Four spins. Make them count or make them your last.",
		"defeat": "...Fine. Next."},
	"auditor": {"name": "The Auditor", "rule": "no_rules", "act": 2, "trophy": "accountants_book",
		"desc": "Your House Rules are suspended at this table. Only the wheel's own rules apply.",
		"intro": "I'll be reviewing those little arrangements of yours. Until then, they don't exist.",
		"defeat": "Everything checks out. Somehow."},
	"montague": {"name": "Silk Montague", "rule": "skim", "act": 2, "trophy": "oros_coin",
		"desc": "The house skims 15% off every spin's Take.",
		"intro": "A little off the top, dear. It's how the lights stay on.",
		"defeat": "You'd make a fine skimmer yourself."},
	"winter": {"name": "Mr. Winter", "rule": "cold_red", "act": 2, "trophy": "velvet_rope",
		"desc": "A cold table: permanent chips on red numbers score half.",
		"intro": "Red's a warm colour. I don't care for warm.",
		"defeat": "...Thawed. How irritating."},
	"owner": {"name": "Mr. Vance", "rule": "owner", "act": 2, "final": true,
		"desc": "The Owner's table: every zero costs 10% of your Take, and every 3rd spin is called.",
		"intro": "My wheel. My felt. My rules. Sit down. You've earned the chair, if not the room.",
		"defeat": "...Well played. The house will remember your name. Don't spend it all downstairs."},
}
## The Owner's table combines these Enforcer rules.
const OWNER_RULES := ["zero_tax", "called"]
const DRAIN_PER_SPIN := 2
const ZERO_SWEEP := 0.2                  ## The Sweeper: a zero takes this share of the table's Take
const SHORT_SPINS := 4


static func targets_for(night: int) -> Array:
	var first: float = night_first(night)
	var next: float = night_first(night + 1)
	var step: float = pow(next / first, 1.0 / 3.0)   # the night's three tables climb evenly towards the next night
	var out := []
	for i in range(3):
		out.append(big_round(first * pow(step, i)))
	return out


## The first table's payment on night `night` (0-based).
static func night_first(night: int) -> float:
	if night < NIGHT_TARGETS.size():
		return NIGHT_TARGETS[maxi(0, night)]
	# Past the table: each night asks WALL_GROWTH more, and that step itself grows by WALL_ACCEL
	# every night (x3, x3.6, x4.3...), so a build adding the same multiplier each Cage falls
	# behind in the end, as Balatro's antes do past 8.
	var k: int = night - NIGHT_TARGETS.size() + 1
	var lg: float = log(NIGHT_TARGETS[-1]) + k * log(WALL_GROWTH) + k * (k - 1) / 2.0 * log(WALL_ACCEL)
	return minf(exp(lg), 1e300)


## Round a Take-sized number to a whole one while it's small enough to matter; past 1e15 the
## float is left as it is (whole-number precision runs out there anyway). Never overflows.
static func big_round(x: float) -> float:
	return minf(round(x), 1e300) if absf(x) < 1e15 else minf(x, 1e300)


static func big_ceil(x: float) -> float:
	return ceil(x) if absf(x) < 1e15 else minf(x, 1e300)


## Pattern chips (odd/even/low/high/set triggers) only go on numbers they watch, so the square
## they sit on is one their bonus can also pay on. [] = no restriction (any number). On a board
## without any of its numbers (the Mini Wheel and Teen Idol) a pattern chip may go anywhere.
static func target_numbers(kind: String, board) -> Array:
	var t: Dictionary = CHIPS.get(kind, {}).get("trigger", {})
	if t.is_empty():
		return []
	var n: int = board.numbers
	var out := []
	match t.on:
		"odd":
			out = range(1, n + 1).filter(func(x): return x % 2 == 1)
		"even":
			out = range(1, n + 1).filter(func(x): return x % 2 == 0)
		"low":
			out = range(1, n / 2 + 1)
		"high":
			out = range(n / 2 + 1, n + 1)
		"set":
			out = t.arg.filter(func(x): return x >= 1 and x <= n)
		_:
			return []
	return out


## Pattern chips: the words for where they go ("" for other chips).
static func _target_hint(kind: String) -> String:
	var t: Dictionary = CHIPS.get(kind, {}).get("trigger", {})
	match t.get("on", ""):
		"odd":
			return "Goes on an odd number."
		"even":
			return "Goes on an even number."
		"low":
			return "Goes on a low-half number."
		"high":
			return "Goes on a high-half number."
		"set":
			var nums: Array = t.arg.map(func(x): return str(x))
			return "Goes on a number it watches: %s or %s." % [", ".join(nums.slice(0, nums.size() - 1)), nums[-1]]
	return ""


## Where an item goes on the felt, in plain words (info cards, the status line while holding it).
## Works for chip kinds and felt upgrades; "" for anything that isn't placed.
static func place_hint(kind: String) -> String:
	if CHIPS.has(kind):
		var spec: Dictionary = CHIPS[kind]
		if _target_hint(kind) != "":
			return _target_hint(kind)
		if spec.get("zero_only", false):
			return "Goes on a zero."
		if spec.get("even_only", false):
			return "Goes on a colour box, odd, even, high or low."
		if spec.get("black_only", false):
			return "Goes on a black number."
		if spec.get("column_only", false):
			return "Goes on a column bet."
		if spec.get("coldoz_only", false):
			return "Goes on a column or a dozen."
		if spec.get("box_only", false):
			return "Goes on an outside box: a column, dozen, colour, odd, even, high or low."
		if spec.get("line_only", false):
			return "Goes on a line: a split, street, corner or six-line."
		for lf in LINE_FLAGS:
			if spec.get(lf, false):
				return "Goes on a %s." % {"split": "split (two numbers)", "street": "street (three numbers)", "corner": "corner (four numbers)", "line": "six-line (six numbers)"}[LINE_FLAGS[lf]]
		if spec.get("any_bet", false):
			return "Goes on any number or bet."
		return "Goes on any number."
	if UPGRADES.has(kind):
		match UPGRADES[kind].target:
			"outside":
				return "Goes on a column or dozen."
			"even":
				return "Goes on an even-money box."
			"chip":
				return "Goes on one of your chips on the felt."
		return "Goes on a number."
	return ""


## How an item's effect grows, from its "per" field ("" when it doesn't scale).
static func scale_hint(kind: String) -> String:
	var spec: Dictionary = CHIPS.get(kind, {})
	match spec.get("per", ""):
		"level":
			return "Each level adds it again: level 3 pays 3 times as much."
		"stack":
			return "Levels don't raise it."
	return ""
