# Changelog

The version is shown bottom-right on the title screen (`core/version.gd`). Every update bumps
the last number; a bigger change of direction bumps the middle one.

## 1.0.0-rc28
The same chips, made again properly.
- **All 93 chips are repainted at your screen's own sharpness:** up to four times the detail on a big window.
- **174 new pictures: every chip, felt upgrade, House Rule, perk and trick.** The old ones were tiny drawings blown up. Now the Piggy Bank has a snout and a coin going in, the Four-Leaf Clover has four leaves, Cool Head is an ice cube in sunglasses, and High Stakes is a steak. They're drawn again at every size the game shows them, so nothing is stretched (`tools/item_pictures.py`).
- **The picture is much bigger,** on a slimmer rim, so you can tell chips apart on a crowded felt. Rim patterns, rarity rings and level pips mean what they always did, only crisper.
- **Eight chips changed colour,** so gold pictures no longer sit on gold chips: Kingmaker is red, Column Crown blue, Jackpot Bell magenta, Lightning Rod indigo, and so on.
- **Fixed:** the NEXT button on a tip card covered the end of its text, and tips no longer open on top of a free pick. Auntie Mei's line about your best earner showed Take as dollars; the STILL TO PAY sign ran off its edges on huge payments. Leaving for the menu in the middle of a count no longer leaves its words floating over the home screen. "PLACE CHIPS" no longer runs under the AUTO button.
- **A new trailer** (`tools/trailer.sh`): bigger spins, and four items shown up close.

## 1.0.0-rc27
A new tutorial: you learn it by playing it.
- **Nothing stops the game any more.** Uncle Wei and Auntie Mei used to dim the screen and talk, about thirty lines of it. Now they sit in a small card in the corner that says why, then what to do. Do it and it moves on.
- **Nine lessons, ticked off as you go:** first bet, felt chips, the nudge, the Cage, lines, loading up, sets, the Enforcer and the big one.
- **Your nudge pays the first table.** The ball stops one pocket short of your number, and you move it.
- **Lines between numbers** and **the reroll** are taught too, each by doing it. The reroll is on the house, and brings what you need to make your first set.
- **Wrong moves** get a short reason on the card, where you're already looking.
- It ends on a card of everything you learned, then the run is yours.
- **Later lessons and tips use the same card,** so they never interrupt a table. SKIP and TIPS OFF are always on it.

## 1.0.0-rc26
The count tells you, not the top bar.
- **The payment up top waits for the count.** It used to fill line by line while the spin was still being added up, so it read PAID before the total had landed. Now everything gathers in the TAKE box, the multipliers slam in, and then the payment rises with the total, number for number. PAID comes up as the total passes it.
- **Nothing else gives it away either:** your cash, the goal and the table's name stay put until the count gets there.

## 1.0.0-rc25
A whole new look.
- **SHOWTIME is the new theme:** deep violet with slow light swirling behind everything in the colour of the room you're in, brighter reds and greens, and solid chunky buttons that sink when you press them. NOIR and the other themes are still in Options; a game set to NOIR moves to the new look once, and picking NOIR again sticks.
- **A new logo:** every letter sits on its own roulette pocket. It's on the home screen, the loading card and all the store art.
- **A clearer table.** Bigger numbers and chips on the felt, House Rules as big cards with their names on, a large gold SPIN, and the pay-off chance, Take per spin and goal in one panel beside it.
- **One gold button on each screen** is always the way forward: SPIN, NEXT TABLE, DEAL ME IN, CONTINUE.
- **Smoother with 70 chips down.** The felt's lines and numbers are only redrawn when they change, chips in the air have their own layer, and the odds wait a moment after a click so the chip lands first.
- The Mini Wheel's payments are higher: with nudges it had become much the easiest wheel.
- PAID no longer lands on top of the LEGENDARY sign, and long totals no longer run into the line count beside them.
- The pause menu's last line no longer touches its buttons.

## 1.0.0-rc24
Less luck, more you.
- **Nudge the ball.** You get 3 nudges at every table. When the ball lands and there's a better pocket within reach, you're shown what each one would score, and each nudge moves the ball one pocket along the wheel. Spend them early to stay alive or save them for the ball that pays the table off. AUTO uses them sensibly for you.
- **Chips that hardly ever did anything now work often.** Nineteen chips (Croupier, Penny, Snowball, Landslide, Ledger, Landlord, Kingmaker, Keystone, Echo, Fractal and more) used to need the ball on their exact number. Now a ball on a number touching them works too. Far Side takes the pockets either side of the opposite one, and Wind-Up gains a level for every nudge.
- **Three House Rules to build around nudges:** Soft Touch (one more a table), Thumb on the Rail (nudged spins score more) and Cool Head (nudges you keep raise every spin).
- **Payments ask for a build, not a lucky ball.** They're higher, because most spins now score.
- **PAY-OFF CHANCE counts your nudges.**
- **Fixed: The Tell was usually wrong.** The ball it showed you wasn't the ball that was thrown. The same fault meant a puzzle night's balls didn't land where the dealer called them. Both now do what they say.
- How to Play has a page on nudging.

## 1.0.0-rc23
A crowded felt no longer drags the game down.
- **Smooth with 40 chips and more down.** Holding a chip over a full felt was the worst of it: the search for its BEST spot could stall the game for up to a fifth of a second at a time. It now works in small slices, and all the sums done in the background share one time limit per frame.
- **Betting, hovering and REBET are quicker:** a spin's sums take less time to work out, with exactly the same scores, and laying several bets at once refreshes the table once instead of once per bet.
- **Less work for the graphics card:** a felt with 40 chips takes about half the drawing it did.
- On a felt with more than 12 permanent chips, the BEST tag now tries every spot quickly and only the 12 most promising in full. It nearly always lands on the same spot, or one almost as good.

## 1.0.0-rc22
The Cage comes to life.
- **The Cage opens up.** Each vendor's shutter rolls up and they push their goods out across the counter, one at a time; a vendor standing full height reaches out to do it. The shutters come down again when you leave.
- **A reroll turns the counter over like cards:** the old goods, a crimson back, then the new ones.
- **What you buy is handed to you.** It's held up, then flies to where it belongs (the rack, a House Rule slot, the felt) while your coins go the other way and your cash counts down. A red SOLD stamp comes down on the empty space.
- **Vendors pay attention.** They glance at what you point at, nod at a sale or a reroll, cheer a spree, and shake their head when you can't afford something.
- None of it makes you wait: everything can be clicked or dragged from the first moment. Options > Room motion OFF, and the FASTEST speed, lay the counter out at once.

## 1.0.0-rc21
Everything moves better: the people, the chips, the endings and the way screens change.
- **People move.** Heads ride on their shoulders, nod along as they talk and turn to look, and a change of mood shows: a start, a shake of the head, a nod. That goes for the guides, the Dealer and every Enforcer.
- **The spin has a camera and an audience.** The room drifts and creeps closer through the throw, the Dealer's head follows the ball, and the house lights go down as it drops. A front row watches from the bottom of the screen: hands up when you win, heads down when you miss.
- **Tables end properly.** PAID: spotlights cross, towers of chips climb both sides (taller for a bigger spin) and the word lands a letter at a time. Beat an Enforcer and they're there to shake their head and sink out of the light. BUSTED: the lamps go out one by one, and the last letter hangs by a nail, then drops.
- **Win words no longer pile up.** The newest is big; the ones it beat drop into small lines underneath.
- **Chips fall onto the felt,** bounce once and settle, with their shadow catching up.
- **Screens change like a wheel:** twelve pockets sweep shut over the old screen and open on the new one.
- Options > Room motion OFF keeps people still, chips flat and screens fading as before; Big moments REDUCED keeps the plain PAID and BUSTED stamps.

## 1.0.0-rc20
The Gilded Ace becomes a place. Until now the casino was a dark blur behind the boxes.
- **Eight painted rooms,** one for each night: the Ground Floor's slot machines, a singer on stage in the Velvet Lounge, the Sapphire Room's aquarium, the open vault of the Gold Room, the Mezzanine over the great hall, the Penthouse Bar above the city, the Smoke Room's fire, and the Owner's Office under his own portrait. Things move in all of them. A new night opens on its room; it stays behind the table, the Cage and the night map, dimmed so the game reads over it.
- **The spin fills the screen.** Throw the ball and the felt gives way to tonight's room, with a big wheel sunk in its table and the Dealer (or the Enforcer, in red light) standing behind it. Your scoring numbers are ticked in gold round the wheel, the brightest being the ones that pay the table off. One plaque shows what's still to pay; the other slams in with the number. Then it's back to the felt for the count. It adds about a second to a throw: Options > Spin view > TABLE keeps the wheel where it was, and the FASTEST speed and INSTANT counts always do.
- **The Cage's vendors stand at their counters,** as many of them full height as fit, blinking, breathing and pleased when you buy.
- **Enforcers arrive in person,** standing in the room under a hard light instead of in a small frame.

## 1.0.0-rc19
A new choice at the table, and the menus get the same treatment the table had.
- **Press your luck.** Meet a payment with balls left and the table no longer ends by itself. **CASH OUT** leaves with everything, as before. **PRESS** throws one more ball, which has to score what the button says: a quarter of the payment, then a half, then three quarters, and up. Make it and the Take is yours, and you choose again. Miss, and you lose everything over the payment, and your balls. The payment itself is always safe, so a press can never end a run.
  - SPIN becomes CASH OUT, so the easy button is the safe one. PRESS is beside it (E, or R3 on a controller; both can be remapped). PRESS WINS shows the chance with the bets you have down, the gold bar shows what's at risk, and the felt rings the bets that would make it.
  - Side jobs, Lou's bets and "last ball" Feats are settled by the ball that paid the table, so pressing can't spoil or fake them.
  - A new Feat, Pressed Luck (win three presses at one table, then clear), and a How to Play page. Wei and Mei explain it the first time. The guided first night, demos and puzzles don't offer it. AUTO stops at a paid table and leaves the choice to you.
- **The Pawn Shop** gives each chain of unlocks its own band, with bigger pictures and a count of what you own. Style tiles are as big as their shelf allows, and their names are no longer cut off.
- **The Casebook** opens on something: Faces on Uncle Wei with a big portrait, Runs on your best run with a larger picture of its felt. How to Play gives the page most of the screen instead of the list.
- **Your run** (Tab) shows each House Rule, chip and ball as a card with a picture twice the size.
- **The pause menu** fits its text, and RESUME is the gold button.

## 1.0.0-rc18
The interface revamp: the same game, easier to read and with nothing covering anything else.
- **The table's tray** shares itself out by what's in it. House Rules are big cards with their names under them instead of small icons in a corner; an empty rack no longer takes a third of the tray; a chip waiting to be placed is drawn large.
- **The payment bar** is bigger and so are its numbers. Late-night room names stay inside their plaque.
- **The felt** moves up when there's no Enforcer or side-job strip, and the hint line shows in the space under it.
- **The strip over the felt** shows an Enforcer's whole twist. A table with both a condition and a side job names the two; the card has the details.
- **The Cage** has whoever's on duty standing in the corner. What characters say sits along the hint line, clear of PLACE, MOVE and SELL (and, at the table, clear of the betting buttons). The next payment is never cut off.
- **The spin's TAKE and MULT boxes** have room for their labels. SPIN reads PLACE when SKIP and AUTO share its row, instead of being cut short.
- **The title screen** has one gold button: CONTINUE when a run is waiting, NEW RUN otherwise.
- **The results screen** and the wheel screen's difficulty card fit all their lines.

## 1.0.0-rc17
- **Hot Square replaces Safety Pin.** Winners already stay on the felt and every spin deals a fresh hand, so keeping losing bets did little. Hot Square ($4) is aimed instead: play the card, click any spot (a number, a split, an outside box) and everything on it pays x3 this spin, your betting chips and felt chips alike. The spot glows orange with an x3 tag. Right-click or Esc cancels before you pick. A save holding a Safety Pin gets a Hot Square instead.
- **Remap your controls.** Options > Gameplay > Remap controls lists every action (spin, rebet, undo, clear, odds view, the spin log, game speed, run info, the menu, the shortcuts card, pinning a card, saving a picture, the CRT filter) with its key and its controller button. Click a box and press the new key or button; one that was already in use swaps over. Esc or B cancels; RESET TO DEFAULTS puts everything back. Changes are saved with your options and apply at once.
  - On a controller, A (click) and B (back), the sticks and the D-pad stay as they are; every other button and both triggers can be rebound.
  - On the keyboard, Esc always opens the menu (a new key for it works as well), and 1-3, Enter and F11 stay fixed.
  - The shortcuts card (? or F1) and the keys line in Options show your bindings, not the defaults.
- **Readable font.** Options > Display > Readable font swaps the pixel lettering of menus, labels, buttons and card text for Atkinson Hyperlegible, a typeface from the Braille Institute drawn so letters that look alike (b d p q, I l 1, O 0) stay distinct. It helps with dyslexia and low vision. Titles, scores and the wheel's numbers keep their pixel style. Its licence (SIL Open Font Licence) is in Credits > Licences.
- **Bigger Tricks.** The Tricks holder moves out of the House Rules bay into the rack's bay. At the table every chip has to be placed, so the rack is usually empty: the RACK heading steps aside and the two cards fill the bay at more than twice their old size. Chips still waiting to be placed keep their row at the top, with the cards under it.

## 1.0.0-rc16
- **The band builds.** At the table the lounge band plays in layers: just the chords to start, then the drums come in at a fifth of the payment, the bass at half and the tune at 80%. A spin that misses everything drops the band back to the chords until your next win. Each layer fades in and out over a second or so. Off the table the whole band plays. Options > Music builds turns it off.
- **Wheel sounds by material.** The ball's clicks over the frets and its drop into a pocket now sound like the wheel it's on: the house and walnut, rosewood and cherry wheels are wood, ebony is harder and brighter, bone is dull and dry, jade rings like stone, and the gilded and chrome wheels ring like metal.
- **The lamp.** A pool of lamplight sits behind the wheel, with a sheen across it. A spin worth half the payment sets the lamp swinging, harder the bigger the win. A busted table dims the lamp and the wheel, with a flicker, until the next table. Options > Room motion OFF keeps it still.
- **The crowd.** A handful of onlookers stand behind the wheel (six on a wide screen, four on a phone). They lean in while a big spin is counted, jump when one spin pays the whole table, and sag at a bust. Options > Crowd turns them off.
- **Chips that grow.** A levelled chip on the felt shows its level on its rim: a pip per level from level 2 (a full ring at 8), and from level 6 an engraved edge, in gold from level 10. Each look is painted once and cached, so a late, levelled felt costs nothing extra to draw.
- Several collection rewards earned at once (an older save's first load) now arrive as one toast instead of a pile.

## 1.0.0-rc15
- **Run graph.** The run recap gains a third page (BUILD > MONEY > GRAPH): a bar for every table you played, showing its Take against a tick for its payment, on a log scale, split by night. A table you lost shows in red.
- **Polaroid.** Your final felt now sits in the recap as a tilted photo, captioned with the wheel, WON or LOST and the Take. Click it to save it as a picture (a download on the web).
- **Hall of fame.** The Casebook's RUNS page opens with your five best runs by Take, kept for good, even after they drop out of the last 30. Each shows its build, date and grade, with PLAY AGAIN. Practice and puzzle runs stay out. A run that makes it says so: HALL OF FAME #n. Older saves fill the hall from their history.
- **Collection rewards.** See every item in a Casebook family and you earn that family's own set of betting chips (26 sets, not for sale; wear them from Pawn Shop > STYLES > BETTING CHIPS). Complete every family and a new Mythic chip, the **Grand Collection**, joins your Cage: on a scoring spin, Take +10% for each different kind of chip on the felt, per level.
- **The lounge.** A new Pawn Shop shelf furnishes the title screen's room for Markers: a crystal chandelier, a back bar, a lounge pianist (who plays), potted palms and a LUCKY neon sign (one letter flickers). Put out as many as you own; click again to take one away.
- **Casebook search and filters.** The collection has a search box (it only finds things you've seen), plus RARITY, FAMILY and MY BUILD buttons. MY BUILD shows what works with the chips of your run in progress, or your last run.

## 1.0.0-rc14
- **Lore by meetings.** Everyone at the Gilded Ace keeps count of how often you've met: Uncle Wei and Auntie Mei every run, the Cage's vendors every visit, each Enforcer at their table. Each of them has four pieces of lore, unlocked on the 1st, 5th, 15th and 30th meeting. A toast says when a new piece is in; the Casebook's FACES page shows four pips on each face and, on hover, everything you've learned and when the next piece comes. Saves from before this count everyone you'd already met as met once.
- **Vendors remember you.** From your 5th visit, a vendor sometimes greets you with your history instead of their usual line: how many times you've been in, your best Take, the wheel you play most, your best night. No discounts, just recognition.
- **Enforcer intros.** The first time you sit at each Enforcer's table, a three-panel comic introduces them: their opening line, THE TWIST (what their table does), and a word of advice from Wei or Mei. Click or press a key to turn each panel, or SKIP. Options > Enforcer intros turns it off.
- **Endings.** A won run closes with two lines from Wei and Mei: one about how you won (your build: Column Tower, All Reds, Green Zero and the rest, or "a bit of everything") and one about where (each wheel has its own).

## 1.0.0-rc13
- **Tricks.** A new kind of item: single-use cards, not chips. From Night 3 the Cashier deals one Trick a visit; you hold two at most, in the TRICKS holder at the bottom of the table's House Rules bay, and play one by clicking it (tap twice on a phone) before a spin.
  - **The Tell** ($4): the nine numbers around where the next ball will land light up on the felt.
  - **Ace Up the Sleeve** ($3): +2 wild chips in your hand, this spin.
  - **Hot Square** ($4): play it, then click a spot on the felt; everything on that spot pays x3 this spin.
  - **Double Down** ($5): this spin's Take x2.
  - **Second Chance** ($4): if this spin's ball would miss every bet, it's thrown again.
- Tricks are saved with the run, listed in the Cage beside your perks, and on the shortcuts card. The guides explain them the first time one turns up.
- **Balance check.** The sim bot buys Tricks with spare cash and plays them on a table's last ball. Over 200 runs a wheel, the average win rate went from 14.0% to 13.5%, within noise: Tricks are a choice, not a power jump.

## 1.0.0-rc12
- **Hot and cold numbers.** The LAST NUMBERS strip names the two hottest numbers (seen most in the last 37 spins) and, after 12 spins, the two coldest. Its tooltip says what's true: every spin is independent and it's only for show. Options > Hot & cold turns it off.
- **Odds view.** The new % button by the cash (or O) shows each bet's chance of hitting this spin and what it pays, in a tag on the felt. With no bets down, every outside box shows its odds.
- **Auto-spin from night 1.** AUTO is there from the first night once the guided night is done (it was night 8). It still stops for anything that needs you.
- **Saved layouts.** The 1 2 3 buttons on the BET heading save the bets on the felt (right-click, hold, or Ctrl+1-3) and lay them again on any spin of that wheel (click, or 1-3). Bets your hand can't cover are laid as far as they go, with a note.
- **Shortcuts card.** ? or F1 (L3 on a controller) lists every key for the screen you're on, and the controller's buttons when you're playing with one.
- **Wheel mastery.** The wheel screen shows a star for each grade you've won on that wheel, and the wheel dots ring the wheels you've beaten.

## 1.0.0-rc11
- **The Cage, lined up.** The top bar's plaque, cash, Spare Take, night track and NEXT line share one centre line; UNDO, speed and MENU are one height, evenly spaced and inside the margin. The NEXT line is one line (your hand and the table's extras are in its tooltip). Counter chips and prices sit inside the counter, the reroll/IN/OUT buttons, bag and rack share the counter's edges, and the rack's chips and label are centred in it. SWAP BOSS sits under NEXT TABLE instead of over the House Rules.
- **The table's top bar, lined up.** The i, speed and MENU buttons match the plaque's height and sit on the right margin, the cash sits just before them, and the Take meter fills the rest. Rack chips no longer cover the RACK heading.
- **Other screens.** The wheel screen's seed field no longer overlaps the mode button, and the grade name no longer runs under the grade arrows. The Pawn Shop's and Casebook's tabs end on the panels' right edge. Casebook tiles show rarity by their frame, without tags overlapping their neighbours. The pause menu's version has its own line. On phones, the Cage's plaque is snug so the cash and Spare Take fit before the buttons.
- **Layout check.** A new `-- layout` smoke takes shots of every screen and checks the Cage's edges, insets and button row.

## 1.0.0-rc10
- **American wheel, fixed.** The Zero Wheel's payments are lower (target 0.65 → 0.40), and its bot win rate goes from 7% to 22%, in line with the other wheels (20-33%). rc9 was wrong about the cause: a smaller run goal changed nothing, because American runs were losing tables on nights 1 to 3. The goal factor stays in `core/wheels.gd` but no wheel uses it.
- **Balance report rewritten** (`docs/balance_report.md`): current win rates for all eight wheels, the American retune, and what to watch in playtests.
- **Controller check fixed.** The gamepad smoke's free-chip drag check now waits for the A release to be processed (it had failed on slow renderers since rc4; the game itself was fine).

## 1.0.0-rc9
- **Puzzle nights.** A new mode on the wheel screen (MODE: PUZZLES), five handcrafted one-table problems. You get a fixed rack, no hand chips, and the dealer tells you where every ball will land; the payment is set so only a clever layout clears it (Two Calls, Overlap, Nine Lives, Corner Office, In the Spotlight). Every puzzle ships with a known solution, checked by the tests; `tools/make_puzzles.gd` searches layouts to set fair payments. Puzzles earn no Markers or records; the wheel screen counts how many you've solved.
- **American wheel, take two.** rc8's cheaper American payments are undone: they didn't move its win rate, because American runs survive their tables but fall short of the run's Take goal. Wheels can now ask a smaller goal instead ("goal" in `core/wheels.gd`), shown on the wheel screen.
- **Steadier checks.** The screenshot smoke's main run uses a fixed seed, so a random Enforcer can no longer block its scripted throw, and the count check waits for a big spin to finish counting.

## 1.0.0-rc8
- **Race your ghost.** In the Daily and the Weekly, your best run of the day (or week) becomes a ghost: the night map says how far ahead of it, or behind, you are after each table you clear.
- **Save slots.** Options > Save slot (at the home screen): three separate saves, each with its own Markers, unlocks, Feats, Casebook and run in progress. Slot 1 is your existing save.
- **Pictures.** F9 saves what's on screen as a PNG in the save folder's `pictures/` (not in the web build: use your browser's screenshot).
- **American wheel eased.** Its payments drop from 65% to 55% of the European wheel's; the smart bot won 7% of American runs against about 21% elsewhere.

## 1.0.0-rc7
- **Builds found.** The Casebook's TITLES page now lists the game's builds below the win titles. End a run holding three of a build's signature chips (two for the colour builds) and it's found for good, with your best Take alongside; the rest show as silhouettes, and their card names the signature chips you've already seen.
- **Dealer voice, ready for recordings.** The dealer calls "No more bets" and the winning number when the recorded lines are installed (`audio/voice/`, listed in `docs/voice_lines.md`). Without them the game stays silent, as before. Options > Dealer voice turns them off.
- **Nightly balance check.** A scheduled GitHub workflow sims every wheel with the smart bot and fails if a wheel's win rate leaves the band in `tools/balance_band.txt`.

## 1.0.0-rc6
- **Faces that move.** Portraits blink, and their mouths move while they talk, in the dialogue box and on the Enforcer cards.
- **Chip shadows.** Chips on the felt cast a soft shadow, so they sit on the cloth instead of floating over it.
- **Ball close-up.** A new big moment: the camera leans in and follows the ball round the wheel as it slows.
- **Seasons.** The casino dresses for the time of year: festive lights and snow in December, autumn colours and falling leaves around Halloween, pink lights in Valentine's week. Options > Seasonal turns it off.

## 1.0.0-rc5
- **Cage undo.** An UNDO button beside the speed and MENU buttons (or Ctrl+Z) takes back your last buy, sale, move or placement in this Cage visit, a step at a time. A reroll, or anything left to chance, can't be taken back: it clears the undo history, so undo never lets you peek at luck.
- **Best spot.** While you place a chip, the spot where it would add the most Take a spin (with your last layout) gets a cream rim and a star. It's worked out a slice at a time, so the game never stalls.
- **The next Enforcer, a night ahead.** On the night map the Enforcer's booth says who runs tomorrow night's Enforcer table.
- **Leaving with idle cash.** Leaving the Cage holding cash above the comps cap while something on the counter is affordable now gets one gentle warning a visit (press NEXT TABLE again to go). Options > Cash warning turns it off; it never shows with Compound Interest or in the tutorial.
- **Instant count.** Options > Count: INSTANT shows a spin's whole count at once and moves straight on.
- **Pin a card.** Press P (or middle-click) while an info card is showing to pin it in place while you look elsewhere; P again unpins it.
- **The band follows the ball.** On ordinary throws the music drops back and holds a chord as the ball slows, then hits a bright chord when it lands on a winner (or falls away on a miss). Big moments keep their own staging.
- **Daily twists.** Every Daily now has a twist, the same for everyone: Payday, Fat Hand, Bargain Bin, Lucky Strike, Lights Out, High Interest, Marathon or Short Fuse. Like run modes, each help raises the payments. The wheel screen names today's twist.
- **Casebook runs.** The last 30 runs are kept (up from 10). SHOW filters them (all, won, lost, or one wheel), and a standard run's details have PLAY AGAIN, which opens the wheel screen with that run's code typed in.
- **Fix:** long tips on the loading cards wrap onto two lines instead of running past the card.

## 1.0.0-rc4
- **Sets.** Copies of a chip on separate spots now help each other: two copies each play a level higher, three or more play two levels higher. The bonus lasts for each spin and comes off afterwards, so it never piles up; chips that grow still grow exactly as far as they would alone. Flawed copies count; betting chips don't.
- **You can see a set.** Chips in a set get a row of little green pips under their rim, one per copy, and their card says "SET x2" and how many levels it adds. A chip in your rack says copies make a set.
- **The coach likes copies again.** A copy that starts or grows a set is a top pick in the Cage; once a set is full it drops back. The night-1 tutorial and the Levels guide mention sets.
- **Balance.** The sim bot values copies for their sets; fresh win rates for every wheel are in `docs/balance_report.md`.
- **More music.** The lounge tune gets a second chorus and a bridge (about 80 seconds before it repeats, up from 21). Upstairs (nights 5 to 8) has its own tune: the band in A minor, slower, with a muted trumpet. The menus have a quiet title tune. Music is now synthesised a few milliseconds a frame in the background, so a long tune never stalls the game; the band comes in as soon as its tune is ready.
- **Steam leaderboards for the Daily and Weekly** (Steam build only). Each Daily and Weekly has its own board; your best result goes up when a run ends, and the end screen shows your rank and who's on top. Off Steam nothing changes. See `tools/steam/README.md`.
- **Steam Rich Presence.** Friends see "Night 3 - European - needs 1.20K Take", "shopping in the Cage" or "In the lobby". Needs `tools/steam/rich_presence.vdf` uploaded in Steamworks.
- **Run codes.** Every standard run has a code like `EU-G2-48213` (wheel, grade, seed, plus length and kit when they aren't the default). It's on the pause menu (click to copy), the end screen and in the copied summary; paste it into the SEED box and the wheel, grade, length and kit switch to match, so a friend can play the very same run.
- **Cage juice.** Each thing you buy on a visit rings the till a little higher, with a SOLD! pop and an x2, x3 SPREE count; from the third buy, a burst of coins (not with Big moments set to REDUCED). Vendors have a word now and then when you buy from them.
- **Language groundwork.** The menus, buttons and Options are translated into French, German, Spanish and Italian (drafts), with an Options > Language row that stays hidden until the chips, rules and story are translated too. See `docs/localisation.md`.

## 1.0.0-rc3
- **Twins no longer stack.** A second copy of a chip can't go on the square its twin is on; it goes on a square of its own, so both copies pay on their own numbers. Dropping a copy on its twin used to merge them into one chip a level higher. Levels now come from Chip Polish and the chips that grow (Snowball, Ledger, Echo, Seedling and others). Felt upgrades and House Rules still level up when you buy them again.
- **Magnets** don't slide onto a square another Magnet is already on.
- **Text follows the rule.** Chip cards no longer mention stacking, and stack-only chips (Keystone, Respin and others) say levels don't raise them. The guides, the night-1 tutorial, the coach's Cage advice and the BUILD checklist teach Polish and spreading copies out, and a copy of a chip you own is no longer the coach's top pick.
- **Old saves keep working.** A stack already on the felt from an earlier version still counts every chip in it, and still moves and sells as one.

## 1.0.0-rc2
- **Win titles build to a crescendo.** When a spin's total lands, the count climbs at a quickening beat, and every title it passes stacks into a tower: NICE!, GOOD!, GREAT!, HOT!, ON FIRE!, HUGE!, MASSIVE!, JACKPOT!!, MONSTER!!, INSANE!!, OBSCENE!!!, GODLIKE!!!, LEGENDARY!!!!. Each rung is bigger, hotter in colour (cream to red to magenta to blue to white-hot, then gold) and pitched higher than the last. The big-win, paid-the-table and personal-best moments land after the top rung.
- **Titles are measured against the table's payment, not a fixed number.** GOOD! at 5% of what the table wants, HUGE! at half, JACKPOT!! when one spin pays the whole table, LEGENDARY!!!! at five times it. The same share earns the same title on any night.
- **Casebook titles match the new ladder.** Each row says what share it needs. Titles from the old ladder that no longer exist (WHALE, MYTHIC and others) are no longer listed.
- **Launch plan:** premium on Steam at £2.99, no demo (`docs/launch.md`). Store screenshots retaken with the new titles.

## 1.0.0-rc1
Launch preparation for Steam (see `docs/launch.md`). The first release candidate.
- **Saves can't be torn.** The profile and the run save are written to a temporary file, then swapped in, keeping the last good save as a backup; if a save is ever unreadable, the game loads the backup. The game also saves when you close the window, switch away, or press Quit.
- **Full screen is an option.** Options > Display > Full screen (ON / OFF) on desktop, remembered between launches; F11 and Alt+Enter flip the same setting. Screen fit now shows only in browsers and on phones, where it helps.
- **Your copyright, stated.** Credits shows "Rouletter (c) 2026 ... All rights reserved.", and the repo has a LICENSE saying the same: the open-source licences in the game cover Godot and the fonts only, never Rouletter itself.
- **Licences.** Credits > Third-party licences opens with that copyright line, then lists Godot's licence and every component inside it, both fonts' SIL Open Font Licence, and GodotSteam's in the Steam build. Release builds pack the font licence texts.
- **Steam ready, switched off until there's an App ID.** The 47 Feats become Steam achievements (`FEAT_<ID>`), already-earned ones sync at launch, and the Steam build workflow uploads Windows and Linux builds to a `staging` branch. Steam Cloud and Deck notes are in `tools/steam/README.md`; the game checks fine at the Deck's 1280x800, mouse and pad.
- **Store kit.** `docs/store/`: capsules and library art baked from the home-screen table (`-- capsules`), 1080p screenshots (`tools/store_shots.sh`), raw trailer clips (`tools/trailer.sh`), store copy, tags, requirements and content-survey answers. `docs/privacy.md` goes up with the web build as `privacy.html`.
- **Text audit.** Every chip's text checked against what it actually does (`tools/chip_audit.gd`); the tutorial and guides' lines checked for real-casino advice (there was none).
- **Release builds skip developer tools.** Command-line smoke and screenshot modes need `tools/`, which isn't exported, so a stray argument can't crash a release build.
- **Feedback link.** Options gets a Feedback button once a support URL is set.
- **Version numbering.** Pre-releases are `-rcN`; GitHub Releases for them are marked as pre-releases.

## 0.3.65
- **The spin score reads TAKE x MULT = TOTAL.** While a spin is counted, a blue TAKE box adds up what your bets and chips paid (losses come off it), and a red MULT box climbs with every multiplier. When the count is done, "= TOTAL" lands, rolling up from 0. This replaces the old "x10 HITS" badge, which counted payouts but looked like a multiplier.
- **Less screen shake while counting.** The big multiplier and total moments shake the screen about 40% less; the numbers and words in the score shake instead.
- **The Pit Boss takes spare Take.** His House Rules cost spare Take (what you scored past a table's payment) instead of chips off your next hand: 6 + 3 for each rule you own, scaled by the night.
- **The Pit Boss's back room.** He keeps his best rule (legendary, else rare) out back, with a BACK ROOM ribbon. It costs one ball from your bag, for good: your bag opens up, you pick the ball (a fancy ball asks twice), and every later table throws one fewer. He won't take you below 4 throws.
- **Take has its own sign.** A little violet jar marks Take wherever it shows, as $ marks cash: the Cage's spare Take (now big, next to your cash), Pit Boss prices, the table's payment meter, the TABLE CLEARED tally and the score's TAKE box.
- **House Rule slots, always on show.** The Cage shows your House Rules as a row of slots, filled and empty (like your ball bag). Drag a Pit Boss rule into an empty slot to buy it; with every slot full, drop it on the rule it should replace (that one sells for its value). RUN > opens the full list. The table's tray shows the same slots, so you can see how many are left.
- **Your bag grows with your throws.** When Extra Ball favours or a late night give you more throws than balls, plain balls join your bag, so every throw is a ball you can see, move, replace and enchant (the bag opens wide enough for eight or more).
- **The Cage's DROP HERE TO BUY box** no longer lets the rack's own words show through, and fits its text to the box, with the price on its own line (Take prices carry the Take sign).
- **Balance check.** With the bot fixed (below), the smart sim bot wins 15% of 60 European runs (17% before these changes), with rule prices left at 6 + 3 per rule.
- **Sim bot and checks.** The bot could buy a back-room rule with its slots full and never choose a rule to swap out, which left it stuck in the Cage; it now swaps its weakest rule, and the sim reports any run stuck in the Cage. The gamepad screen check waits for the spin count to end before pressing Y.

## 0.3.64
- **Reorder your balls in the Cage, easily.** Your bag is thrown in order (slot 1 first), and you can now rearrange it for free between tables:
  - **Drag** a ball in the bag: the bag opens up over the felt with six big slots, and shows the new order before you let go.
  - **Or tap** a ball, then tap the slot it should be thrown from (tap it again, tap elsewhere or press Esc to leave it).
  - A ball's card says how, and the Ballmaker reminds you that order matters.

## 0.3.63
- **A new table starts clean.** The last table's numbers (LAST NUMBERS) and its spin result could stay on screen at the start of the next night, until your first spin. They're cleared now, every time a table starts.
- **A much bigger bag to drop balls into.** While you drag a ball or an engraving from the Ballmaker, your bag opens up over the felt: six big slots (1st to 6th), the one under your finger lit up, "DROP ON THE BALL IT REPLACES" across the top. Let go and it folds back beside the rack.

## 0.3.62
- **Late nights get steeper.** Past night 10 the payment used to grow x3 a night, which a strong build could outrun by night 20. Now each night's step grows by 20% on the last (x3, x3.6, x4.3 ... x18.6 by night 21), so night 21 asks about 8e14 instead of 3.5e10 and night 25 about 6e20. Nights 1-10 are unchanged.
- **Packed House no longer runs away.** It used to pay x1.1 per chip on or next to the ball's number, with its level multiplying the count (a high-level Packed House could reach x10^16). Now it counts at most 12 chips (x3.1 at level 1), and each level adds 0.05 per chip instead (level 2 is x1.15 a chip, level 3 x1.2).

## 0.3.61
- **The Cage's +1 IN / +1 OUT buttons say what they do.** The button shows your hand now and after buying ("IN 4>5"), the description says it adds one chip to every hand for the rest of the run (it isn't a chip for your rack), and buying one pops up "5 INSIDE CHIPS EVERY SPIN". The label sits above the price at every text size (it used to overlap it on phones at large text).
- **Spare Take gets a proper moment.** When a table is paid with Take to spare, a violet card slides in ("+25 SPARE TAKE SAVED", with a jar filling up) showing the total banked for the Dealer, sparks burst from the meter, and the table tally lists SPARE TAKE SAVED and the DEALER'S BANK.

## 0.3.60
- **A CONTINUE button at the end of a table.** When a table is paid (or you bust), the game no longer moves on by itself: SPIN turns into CONTINUE, and you go on when you've finished looking (click it, or press Space).
- **Starting hand: 4 inside and 4 outside chips** (was 4 and 6).
- **Felt upgrades have their own window: the Tailor.** He stands beside the Cashier every visit and sells 2 felt upgrades, which belong to a square or box rather than a chip. The Cashier now sells chips only (on One Window, the Cashier still sells one felt upgrade).
- **Skipping the Floor costs the night's free chip.** It used to wait for the next Cage, so a skip gave its reward on top. The skip reward is now instead of the free chip, and the night map, SKIP button and Casebook say so.
- **Dark sprites read on dark panels.** Black and near-black parts of item pictures (Black Tie, Black Cat, Thirteen, the top hats and others) are now shaded charcoal with highlights instead of melting into the background, and La Partage has a cleaner picture: half a chip with its missing half dotted in.
- **The line under the felt no longer runs under the tray.** It now sits below the felt's wooden rail; on desktop layouts where there's no room for it, it's hidden, and messages that had nowhere else to go pop up over SPIN.
- The Pit Boss's line about "your next stack" now talks about your hands at the next table.

## 0.3.59
- **Text stays inside its boxes on the wheel select screen.** The wheel info panel stacks its lines at their real height and shrinks the description and stats together until they fit. The difficulty panel shrinks its notes the same way.
- **Item cards wrap the way they draw.** At large text, lines no longer run past the card's right edge.
- **No more control cheat line between the felt and the tray.** The "CLICK: BET A CHIP, RIGHT: TAKE BACK..." line is gone (the controls are still in the Casebook). The status line under the felt stays above the tray's edge and shrinks long hover lines to fit.
- **Clearer item names and texts:**
  - **"Number Chip" is now "Keeper".** Its card used to read "Number Chip chip".
  - **Silk Box, Zero Tolerance, Wildcard Zero and La Partage** no longer talk about chips going "back to your stack". Every losing bet comes off the spin's Take; these say plainly that the losing bets they cover cost you no Take (or half, for La Partage).
  - **The Pit Boss** is paid in betting chips at your next table (they come off every hand there), not "chips off your next stack".
  - **Grade 2 is now "Short Hand": 1 fewer outside chip in every hand.** It used to claim 5 fewer betting chips, which hadn't been true since hands replaced the stack.
- **The smoke tours report any label that overflows its panel.**

## 0.3.58
- **Skip rewards say what they do.** Each tag now names the thing you get, and the line under PLAY/SKIP spells it out, naming the table it helps:
  - **"WILD HAND" is now "+2 WILD CHIPS":** two extra chips in your hand every spin at the next table you play. A wild chip goes on any bet, inside or outside.
  - **The other tags:** "+$4 CASH", "+1 BALL", "20% PAID" (the next table starts with a fifth of its payment made), "2 REROLLS" (in your next Cage) and "+N SPARE" (spare Take, which the Dealer accepts as payment).
  - **The cost:** the same line says what skipping gives up: that table's Take and pay, and you go straight on without a Cage.
  - **Elsewhere:** the table's SKIP button and the Cage's next-table panel use the same words.
- **The night map's sign fits its title.** The NIGHT title is measured from the font and sits inside the marquee at every text size.
- **The night's order is spelled out under the sign:** Floor, then High Roller (pays more), then the Enforcer. The booth ribbons now read TABLE 1, TABLE 2 and TABLE 3: BOSS.
- **Booths on short screens scale their dealer and table** to the room they have, so the words keep theirs.

## 0.3.57
- **The PAY-OFF CHANCE gauge now agrees with TAKE/SPIN.**
  - **Special balls count.** The chance used to read only the pocket the ball lands in, while TAKE/SPIN also counted a ball's extra pockets (Bouncing, Comet, Ripple, Chain and the rest). With a multi-pocket ball, TAKE/SPIN could say you'd clear easily while the chance showed single digits. Both numbers now come from the same per-pocket values (`Balls.pocket_values`), so the chance's average throw is exactly TAKE/SPIN.
  - **Each remaining throw uses its own ball.** The table's balls come in a known order, so later throws now use the ball that will actually be thrown, instead of the next ball repeated. Later throws count their ball's extra pockets; their payout effects are left out, so no extra wheel work is needed.
  - **No more rounding down on big targets.** Late targets are counted in 256 steps. Each spin's Take used to be rounded down to a step, so lots of small hits could count as nothing. It's now split between its two nearest steps, which keeps the average true.
  - **Checked against simulated tables.** On 3,000 simulated tables (plain balls, Bouncing balls, and a mixed bag), the gauge lands within 4 points of how often the table was actually paid off.
  - **Hovering the gauge says what it assumes:** you bet like this every spin left, with your bag's balls in order.
- **Night map text stays inside its boxes at every text size.** The table ribbons, booth names, notes, SKIP tags, PLAY/SKIP buttons, room sign and the "what skipping gives" line all size their boxes from the text, and shrink the text when it won't fit:
  - Long Enforcer names split onto two lines.
  - Notes rise into spare room first, then shrink.
  - The skip explanation wraps to two lines.
- **The "pick a bonus" box's title and hint fit the box** at large text on a phone.
- **The nights smoke takes `small`, `medium` or `large`** and checks that no word on the map ends up outside its box. This includes the wordiest Enforcer in the game, and was checked on desktop, an upright phone and a sideways phone.

## 0.3.56
- **Late runs no longer bog down.** By night 14 a felt holds 70+ chips, and the game was repainting all of them whenever anything glowed: the gold "could clear" rings, freshly placed chips, the winning square, legal spots while dragging, felt upgrades. Each of those repaints took about 10 ms on a desktop and much longer on a phone.
  - **The felt is now drawn in layers.** The cloth and chips are painted once per change. Only a thin top layer of glows, rings and pulses animates, and felt upgrades animate on their own layer.
  - **Slow ambient shimmer repaints 30 times a second** instead of every frame: rare chips, lamps, the room's drifting motes, the Cage's booths, the HUD and the marquee buttons. Anything counting, dragged or moving still runs every frame.
  - **The odds, Take-per-spin and "could clear" analysis runs in small steps after each change.** First the pockets, then the odds, then the rings, each in its own frame, with a smaller slice per frame on phones. A frame no longer stalls for it.
- **A likely cause of the random restarts.** Coming back to the loading screen and then the main menu is what a phone browser does when it closes a page that's working too hard. The lighter late game above should make this much rarer. Memory and object counts now stay flat over many Cage and table round trips (checked over a night-14 run).
- **Text size: every step now changes the text.**
  - **Before,** SMALL and MEDIUM were identical (8 px on a desktop, 12 px on a phone).
  - **Now** they are 8 / 10 / 12 px on a desktop, 10 / 12 / 16 px on an upright phone and 10 / 12 / 14 px on a sideways phone.
  - **Text that ignored the setting now follows it:** toasts, quips, the corner bubble, floating numbers on the felt, the Table Cleared tally, dialogue name tags, the coach's DO THIS note, info-card rarity badges and the build reel's name tag. Their boxes grow to fit.
  - **Still fixed at 8 px:** tiny marks inside graphics, such as wheel numerals, rarity ribbons and price tags.
- **Tests:** every size steps up on every device, and no new fixed-size reading text can creep in.
- **A new `-- late` smoke** plays a crowded night-14 run, through spins, the Cage and five round trips. It logs frame times, memory and cache sizes for each phase.

## 0.3.55
- **Swap the boss.** In the Cage right before a night's Enforcer, a SWAP BOSS button pays cash to face a different one tonight. It sits beside NEXT TABLE (under it on an upright phone).
  - **Price:** $4 on night 1, plus $2 a night. Each further swap in the same visit costs double. House Credit and the Golden Cage take their usual dollar off.
  - **Who you get:** the stand-in is drawn from Enforcers not already booked this run, from the same act where possible, and never another wheel's own boss.
  - **Limits:** Mr. Vance can't be swapped, and there's no swapping in the Gauntlet or on the guided night.
  - **What updates:** the next-table line, the night map and the boss table itself all show the new Enforcer. Any Enforcer event in that Cage is re-rolled.
- The Casebook's "Nights and skipping" page explains it.

## 0.3.54
- **Skip a table for a small reward.** Before the first ball at the Floor or High Roller table you can SKIP it, from the night map or the SKIP button beside SPIN. Each table's reward is rolled ahead and shown on its tag. It is one of:
  - Pocket Money (+$3, plus $1 a night after the first);
  - an Extra Spin;
  - a Wild Hand;
  - a Head Start;
  - 2 free rerolls in the next Cage;
  - spare Take for the Dealer.

  A skip gives up that table's Take, its pay and the Cage after it. Favours you bought, and the Pit Boss's docked chips, wait for the table you do play. Skipping the Floor moves the night's free chip to the next Cage, so you don't lose it. The boss can't be skipped. New players get skipping from night 2; it's off on the guided night and in the Gauntlet.
- **A new night map.** A marquee with chasing bulbs names the night and its room, above a goal bar. A carpet runner links three booths. Each is a table seen from above with whoever runs it standing behind: the Dealer at the Floor and High Roller, the boss in a red glow. Paid tables are stamped PAID, skipped ones get a SKIPPED stamp, and your token waits by the next table. PLAY and SKIP sit underneath (S skips on a keyboard). It opens at the start of every night and before any table you could skip, even with transition cards off.
- **Every night is its own room.** In order: The Ground Floor, the Velvet Lounge, the Sapphire Room, the Gold Room, then upstairs the Mezzanine, the Penthouse Bar, the Smoke Room and the Owner's Office. Endless runs cycle through them. Each room tints the casino behind play with its own light, and its name opens the night's first table card.
- The Cage's next-table preview names the skip reward. The Casebook GUIDE has a new "Nights and skipping" page.

## 0.3.53
- **Every character now has a full-body sprite, painted like Uncle Wei and Auntie Mei.** That covers all 31 of the cast: the Cage sellers, the Dealer, the table bosses and the event visitors. Each sprite has its own suit, hair, hat, face and extras (glasses, a monocle, a cigar, pearls, a visor, a juggler's balls, a mechanic's wrench). They blink, breathe and move their mouths as they talk.
- **Anyone who speaks stands in like the guides.** A line from the Dealer or a boss now slides their sprite in with a floating speech bubble and their own talking pitch, in place of the old boxed portrait. The guides still come as a pair; everyone else stands alone, and the Twins stand together.
- **Corner quips use the sprite too.** A seller's one-liner in the Cage, or a boss's taunt at the table, now has the speaker leaning in from the bottom-left corner, mouthing the words.
- **Framed portraits** (boss faces, the Casebook, events, night cards) are head-and-shoulders crops of the same sprites, so a character looks the same everywhere. The old 48x48 painter is gone.

## 0.3.52
- **Cleaner lettering on betting chips.** The count on a felt bet, the tray's IN / OUT / ANY and the Cage's +1 now sit centred on the chip's cream centre. Each uses the biggest size that fits, with no shadow ghost. Before, the count was measured at one size and drawn at another, so it sat off-centre, and "OUT" ran over the rim. The chip's shine no longer lands on the digits.
- **The Cage is the same chip everywhere.** The +1 IN / +1 OUT buttons now use the same red and blue betting chip as the tray and the felt.
- **The first night now explains the money:**
  - Every table's Take adds up to the run's GOAL (1,000,000).
  - Each losing chip takes 1 off that spin's Take, but a spin never goes below 0.
  - Clearing a table pays cash: base pay, +$1 for each ball left, and interest of +$1 per $5 held, up to +$5. With 3 or more balls left you pick a bonus instead.
  - SPARE is Take past the target, which the Dealer trades favours for.
- **A better first Cage:**
  - The guides now show the seller's window and prices, and the green PICK.
  - They point out REROLL, and that you can drag a buy straight onto a lit felt spot or keep it in the RACK.
  - They say interest rewards saving.
  - The second Cage adds +1 IN / +1 OUT and SPARE Take.
- **GUIDE:** a new "Cash" page lists the exact clear pay and interest. "Take, cash and levels" now covers lost chips and the GOAL.

## 0.3.51
- **Betting chips on the felt look like the hand's chips.** Inside bets are red, outside bets blue, and a bet made only of wild (ANY) chips is gold, matching the IN / OUT / ANY chips in the tray. Before, a bet's colour came from its size.
- **Real casino-chip look.**
  - A dark outline keeps a red chip clear on a red number.
  - The rim has thick cream edge stripes, and the count sits on a cream centre in the chip's colour.
  - Bigger bets show a small stack of chips underneath.
  - The tray's IN / OUT / ANY chips use the same drawing.

## 0.3.50
- **The wheel comes out big on a phone while it spins.** In portrait, the wheel lifts out of its corner on every throw and fills the screen over the dimmed felt, about 2.3 times its size. It holds a beat after the ball lands, then goes back.
- **REBET is now a switch, and it starts ON.**
  - With it on, your last bets go back down by themselves after every spin, using the fresh hand.
  - Tap it (or R, or Y on a controller) to turn it off for a clean felt each spin. Turning it back on lays your last bets again straight away.
  - On a phone, UNDO and CLEAR share a row and REBET ON/OFF gets the full row under them.
- **A bigger hand: 4 inside and 6 outside chips every spin** (was 3 and 3). The Cage still sells more of each, up to 8. In a quick smart-bot check on the French wheel (25 runs each), wins went from 36% to 48%.

## 0.3.49
- **Every Take is shown in full: 1,000,000, not 1.00M.** The run goal, payments, the meter, the spin tally, spare Take, the end screen and the records all count every digit, up to 999,999,999,999,999. Only past a quadrillion do numbers switch to the short form (1.00Q ... Dc), where exact digits stop meaning anything.
- **Long numbers fit.**
  - The big spin tally steps its lettering down rather than shorten.
  - The Take meter drops "NEED" before it ever falls back to the short form.
  - Small slots (the goal line, spare Take, night cards) use the short form only when the full number won't fit.

## 0.3.48
- **Every chip text now says exactly what the chip does.** We checked each one against the game's code, and rewrote the ones that were vague or wrong. Each text now starts with when it fires ("Every spin", "Ball lands on it", "Its box wins"), then what it gives:
  - **+ Take** is score;
  - **+$** is cash;
  - **x** multiplies the whole spin, before lost bets come off.
- **Each text says how the chip grows.** "Per level" is in the sentence itself. The card adds what a level or a stacked twin does: "Each level adds it again", or the exact steps for multipliers (Kingmaker: x1.5, x2, x2.5, then x1.33 more per level). Chips that grow say that their levels last the rest of the run, or when they reset.
- **Fixes to texts that didn't match the game:**
  - Kingmaker level 4 is x3.33, not x3.
  - Ace of Spades and Sentinel multiply x1.5 more per level from level 4.
  - Sentinel's +18 is per level.
  - Tip Jar pays +$1 per lost chip per level (counting up to 5 chips).
  - Jackpot Jar pays its odds x its level, then drops back to level 1.
  - Fractal's extra level lasts that spin only.
  - Gravity Well pays odds only, not on-hit effects.
  - Hall of Mirrors also doubles Sentinel.
  - Packed House counts chips around the ball's number.
  - Skyline, Dozen Watch and Pillar now say "per level".
  - Last Digit, Street Light, Wheel Spoke and Clover say their own number doesn't fire them.
- **Chip cards:**
  - A chip that isn't a bet (Hedge, Shopaholic, the mythics) no longer claims "35 to 1".
  - Chips on boxes and lines say they also pay that bet's odds x their level.
- **House Rules, felt upgrades, balls and perks get the same pass.**
  - Thirteen, Red Streak, Momentum, Colour Coded, Inside Track, House Odds and others now say exactly when they fire.
  - A House Rule card says what buying it again does.
  - Ball enchantments with a flat bonus say that the bonus grows with the night.
  - Perks and favours say "ball", not "spin".
- **Tutorial and How to Play fixes:**
  - "Winning bets stay on the felt" is gone: every spin clears your bets.
  - The free chip comes in the Cage after the first table.
  - Odds are written "35 to 1".
  - Lost bets come off your Take.
  - Interest is capped at $5.
  - Stacking a twin is explained.
  - Two new How to Play pages: **How a spin scores** (pays, then + bonuses, then x multipliers, then losses) and **Take, cash and levels**.
- New tests tie the texts to the code:
  - every number in a chip text matches the game's own value;
  - every "per level" chip really pays twice as much at level 2;
  - about twenty behaviour checks on the trickiest chips.

## 0.3.47
- **SPIN and NEXT TABLE are now big gold buttons, and the loudest things on screen.**
  - **SPIN** is half as tall again, with big title lettering.
  - **NEXT TABLE** has moved out of the cramped top bar. It's now a big button in the bottom-right corner (landscape) or a big thumb button in the bottom bar (phones).
  - Both have a ring of marquee bulbs, a soft glow and a shine that sweeps across. When you're ready (bets down, or nothing left to do in the Cage), the bulbs chase and the button hops now and then.
- **Pressing them feels great:**
  - The button squashes and springs back with a white flash.
  - Sparks and coins burst out of it, rings go out and the screen jolts. This follows the Screen shake option.
  - Your phone gives a strong buzz.
  - SPIN also whooshes, clicks up a quick chip run, and every bet on the felt sparkles.
  - NEXT TABLE rings a bell and holds a beat before the next table loads. There's no beat at the fastest speed.
  - A press that can't go yet (chips still in your rack, and so on) makes the button shake its head, and the status line says why.

## 0.3.46
- **LARGE text now makes everything bigger, not just the reading text.** Options > Text size now also scales:
  - every small label: the HUD, the gauges, the balls row, prices, the felt's box labels, tray headings and the Cage;
  - the hands-on pieces: rack chips, House Rules, betting chips, the Cage's stock, its service buttons, the bag and the rack box.
  - The layouts make room: the tray and the Cage grow, and the felt shrinks to fit. Labels that won't fit are shortened ("CHANCE", "GOAL", "DRAG HERE").
- **Phones never show tiny text.** On touch screens, labels are at least 12px at every text size, and 16px in portrait at LARGE. Menus (home, wheel pick, Pawn Shop, Casebook, run summary) stop at 12px so they still fit.
- Small button text grows as far as each button allows.
- Desktop SMALL and MEDIUM look exactly as before.

## 0.3.45
- **You set the throw order.** Your bag is thrown **left to right, slot 1 first**, at every table. There's no more shuffle.
  - **In the Cage, drag a ball along your bag** to change when it's thrown. The others shift along to make room. It's free and as often as you like.
  - Timing now matters: put **Kissed for Luck** first, **Avalanche** last, and **Fever** and **On Fire** where they'll build.
  - **Short tables** (Mr. Kline, Fast Tables) never reach the last slots. The bag marks those balls **OUT**.
  - **The Juggler** now really bites: he hides your order and reshuffles it after every throw.
- **Clearer bag on screen:**
  - **Table:** the balls row shows every throw in order. Thrown balls get a **tick** (scored) or a **cross** (missed). The next ball is bigger and ringed, with a **NEXT** line underneath giving its name and what it does. Tap or hover any ball for its own card.
  - **Cage:** the bag has numbered slots, and each ball's card says when it's thrown at the next table.
  - A one-time tip from Auntie Mei the first time you hold a ball whose timing matters. The Casebook's Ball Bag page is updated.
- Fixed: three default-smoke checks (bet after a House Rule, undo the first bet, stale state) were betting from an inside hand that was already spent.

## 0.3.44
- **Betting chips are now a hand, dealt fresh every spin.** Each spin you get **3 inside chips** (numbers, splits, streets, corners, lines) and **3 outside chips** (columns, dozens, red/black, odd/even, high/low). Every chip is a 1-chip stake, and you can still pile several on one spot.
  - **Use them or lose them:** chips you don't place are gone when the ball drops.
  - **The felt clears after every spin**, winners too. **REBET** lays your last layout again from the new hand.
  - **Wild chips** go on anything, and fill in when one kind runs out. If an Enforcer closes inside or outside bets, those chips come as wild.
  - There's no more going bust on chips: only running out of balls loses a table.
  - The 1/5/10 chip sizes are gone. On a controller, **LB** undoes and **RB** clears your bets.
- **Grow your hand in the Cage:** **+1 INSIDE** and **+1 OUTSIDE**, $4 each plus $2 per earlier buy of that kind, up to 8 of each. Clearing a table no longer adds chips.
- **New perk: Wild Card** (rare): +1 wild chip every spin, all run. The Dealer's Fat Stack is now **Wild Hand**: +2 wild chips every spin of the next table.
- **Chip effects moved onto the hand:**
  - The **Pit Boss** charges 1 chip off every hand at the next table per House Rule (outside chips first), +1 per 3 rules you own, and never leaves you fewer than 2.
  - **Bankroll** adds outside chips to the next hand; **Velvet Rope** and Zero Tolerance's extras add wild chips.
  - **Velvet** takes an inside and an outside chip off every hand. **Thin Stack** means -1 of each. **Short Stack** (grade 2) means -1 outside.
  - **Shoestring** plays with a 2+2 hand. **Big Stack** and **Sandbox** give +1/+1 and +3/+3.
  - **Chip Leader** and **Whale** read your hand size (and count each chip three times). **High Stakes** fires when the whole hand is down. **The Duchess** halves piles of 3 or more.
- Old saves carry over: each 5 chips of stack you bought becomes one hand chip.
- **No more empty bars on long phones.** The play area now stretches to the screen's shape, up to 800 wide (sideways) or 800 tall (upright), instead of a fixed 640x360 with dead space round it. The table and the Cage spread into the room:
  - sideways: a wider, bigger felt, a longer payment bar, and more room in the rack and House Rules;
  - upright: a taller felt, with the tray pinned to the bottom.

  Other menus keep their layout, centred.
- The upright Cage fits all three service buttons (reroll, +1 IN, +1 OUT) beside the bag and rack.

## 0.3.43
- **Every item picture is now drawn to the gold coin's standard.** All 163 item pictures went from flat 12x12 sprites to detailed 24x24 ones:
  - each colour shaded on its own ramp, lit from the top left;
  - smooth curves and one-pixel outlines;
  - inside lines engraved, metals and glass glinting.

  They show everywhere items do: the Cage, cards, the rack, the run info and the felt.
- **New felt chips.** Every special chip is redrawn so it reads as its own thing:
  - a shaded body with a bevelled rim;
  - its item's detailed picture in a recessed dish;
  - a rim pattern that says what kind of chip it is: studs for numbers, stripes for outside bets, a split rim for even money, chevrons for inside bets, a milled edge for cash, star inserts for multipliers, growing ticks for growers, links for neighbours, sweeps for spins. The pattern uses colours from the chip's own picture.
- **Rarity shows on the chip itself:** a silver ring round the dish (rare), a gold outer rim (legendary), and a gold rim with a colour-cycling edge (mythic).
- **Felt upgrades** show their detailed picture in a bigger badge, moved clear of the number.
- **Speech bubbles float.** The guides' bubbles no longer have a tail, which often pointed at the wrong thing. The spotlight still marks what they're talking about.
- `tools/sprite_sheet.gd` renders a contact sheet of every picture (old beside new) and every chip.

## 0.3.42
- **Controller support.** Plug in a gamepad (Xbox, PlayStation, Switch Pro, Steam Deck) and a gold cursor appears:
  - **left stick or D-pad** moves it (a light touch aims, full tilt crosses the screen);
  - **A** clicks, and holding **A** while moving drags, so buying in the Cage and taking free chips work too;
  - **B** takes a bet back, or closes the menu and run info;
  - **X** spins (and moves the guides' lines on), **Y** rebets;
  - **LB / RB** change chip size, **LT** undoes, **RT** changes game speed;
  - **right stick** scrolls, **START** opens the menu, **SELECT / BACK** opens run info.
- The cursor hides as soon as you touch the mouse or the screen, and comes back with the pad. A note pops up when a controller connects.
- The controls are listed in Options and in the Casebook.
- The upright-phone guided night was checked: every bubble and pointer fits.
- **SKIP TUTORIAL now skips all of it:** the first-time tips go quiet too (no odds lecture the moment you skip). Turn them back on in Options.

## 0.3.41
- **A new guided first night, one thing at a time.** Uncle Wei and Auntie Mei no longer open with three big demo tables and six lines in a row. Now:
  - **Spin 1:** bet one chip on RED or BLACK and spin. It wins, and they explain the Take (your score) once you've seen it.
  - **The top bar:** one line on the target and balls (one ball is one spin), one on your 18 betting chips.
  - **Spin 2:** put your two felt chips on your colour; it hits and everything pays together.
  - **Spin 3:** bet on four or more spots, then a fair spin. Losers go, winners stay, and REBET is pointed out. One line explains cash (for the shop; the Take resets each table, cash you keep).
  - **The Cage, table 2, the Cage and the Enforcer:** two lines or fewer each.
  - **The end of the night:** one rigged late-game felt to show where it's heading, then four short rules.
- **Never stuck:**
  - Every step that waits for you says **DO THIS: ...** in the bubble and beside the pointer, and repeats it (with a bigger bounce) if nothing happens for 8 seconds.
  - The dots under the bubble are gone; it now shows "2/3 TAP" in plain text.
  - A Cage step that wants a buy moves on by itself if you can't afford anything (even after a reroll), so NEXT TABLE never locks.
- **Skip the tutorial at any point:** SKIP TUTORIAL sits on every guide bubble (tap twice to be sure) and in the pause menu, and turning Tutorial off in Options ends it too. The run carries on as a normal one.
- **The guided night can't be lost.** If a guided table runs out of balls short, Uncle Wei spots you the rest, once. Table 1's payment is a little higher so the third spin always happens.
- **After a spin, winning bets stay where they were and losing bets are gone.** Nothing is bought back from your stack any more, and a winning chip is never taken off. The new **REBET** button (or R) lays your whole last layout again.
- **Chip piles:** the 1, 5 and 10 bet chips show how many bets of that size you have left (x18, x3, x1), and the stack reads "18 CHIPS".
- The version on the home screen no longer shows the build code. Tap it five times quickly for the build and screen measurements (the Credits screen still shows the build).

## 0.3.40
- **iPhone Home Screen app: the game is centred again.** Played from the Home Screen icon, the game thought Safari's bars were hiding the bottom of the screen (there are none there), so it squeezed everything into the top and left an empty band underneath. It now uses the whole screen, centres the game, and keeps it clear of the status bar at the top and the home indicator at the bottom.
- In a Safari tab, the game now measures what's visible against its own canvas rather than the window, and is centred in that space instead of pinned to the top (unless you've turned Screen fit down).
- Tap the version number on the home screen (five times from 0.3.41) to see the screen measurements, handy if a phone still doesn't fit right.

## 0.3.39
- **One loading screen on every platform.** The upright-phone loading card (ROULETTER on its plaque, the little wheel, the dark room) is now what you see everywhere:
  - on the web page while the game downloads, in any window shape (laptops and phones held sideways no longer get the separate wheel-and-felt picture);
  - on Godot's own start-up screen on Windows, macOS, Linux and the web;
  - and the game's opening card then takes over in exactly the same place and size, saying the same "Shuffling the deck...", so there's no jump between them.
- The web loader keeps its gold progress bar and rotating lines, now sitting just under the card's wheel.

## 0.3.38
- **Amounts stand out in item text.** On every item card, in the Casebook and in the Pawn Shop, the numbers that matter are coloured:
  - **money** ($5, $2 off) in gold;
  - **multipliers** (x1.5, x2 Mult) in pink (plum on the Ivory theme);
  - **Take** (+6 Take, 20 Take) in green.
- **No more 1974.** The game is simply set at the Gilded Ace now: the year is gone from the title screen sign, the opening card, the loading cards, the boot splash, the README and the design notes, and the Vaporwave chips' "straight out of 1986" line is gone too.

## 0.3.37
- **A new look: Noir.** The menus, panels and buttons are now black and charcoal with ivory text, and gold kept for what matters: headings, prices, the lit choice and NEW RUN. Item cards, Cage windows and offers carry a fine card-back hatch.
- **Pick your colour theme in Options** (DISPLAY > Theme):
  - **Noir** (the new default): black, ivory and a touch of gold.
  - **Green Baize**: club green with brass lines and suit pips.
  - **Velvet**: oxblood with antique gold, art-deco corner fans and emerald buttons.
  - **Classic**: the old mahogany look.
  - **Ivory**: a light theme, with dark text on cream panels and a pale room.
  - Picked at home, it changes straight away. Picked mid-run, it switches once you're back at the home screen, so a table in play is never disturbed.
  - The felt, wheel, chips, balls, portraits and the loading cards keep their own colours on every theme.
- **A note on the home screen** points out the new themes the first time you open the game. Tap it (or open Options) and it goes away for good.
- **New fonts.** Titles, scores, payments and multipliers use **Jersey 10**, a condensed pixel face that's crisp at every size. Reading text stays Silkscreen, a pixel tighter so it looks less airy. Press Start 2P is retired.

## 0.3.36
- **Run modes replace the starter kits.** Buy them at the Pawn Shop (UNLOCKS, a new RUN MODES lane) and pick one on the wheel screen with the RUN MODE button. You always get the wheel's own kit; a mode adds a rule for the whole run. Every mode that helps also raises every table's payment, so the Take still bites:
  - **Rich Mode** (3 Markers): +$8 to start, and interest pays up to $2 more. Payments +15%.
  - **Big Stack** (4): +5 betting chips at every table. Payments +15%.
  - **Golden Cage** (5): everything in the Cage costs $1 less (never below $1). Payments +20%.
  - **Long Nights** (5): +1 ball at every table. Payments +30%.
  - **Lucky Bag** (6): your bag starts with two random rare balls. Payments +20%.
  - **Sandbox** (2): $50 to start, +20 chips, +2 balls a table and no Enforcer twists, with payments unchanged. It's practice: it earns no Markers, Feats, win titles or records, and doesn't count towards unlocking wheels.
  - Run modes are for standard runs only (not challenges, the Daily or the Weekly).
- **Old kits:** if you owned the Banker's Kit, you now own Rich Mode. The Collector's Kit and High Roller's Kit (they handed out chips) are refunded: 5 and 6 Markers.
- **About twice as many styles:** 6 new cloths, 4 wheel finishes, 4 chip sets, 4 ball trails (Gold Dust and Ember now throw sparks), 3 lamps and 6 table decorations (horseshoe, potted clover, money plant, crystal ball, champagne bucket, tiny slot machine).
- **New: ball skins.** Pearl, Marble, Eight Ball, Gold-Plated and Glow restyle your plain ball on every wheel and on the home table. Special balls keep their own look.
- **A tidier STYLES tab:** one shelf per kind, each showing how many you own. A tile you can afford now has a gold dot, and the one you wear is tagged. Run modes and wheels you can afford bob in the UNLOCKS tab.
- **No more colour band at the bottom on iPhone.** Safari could report the screen as shorter than it is, so the game stopped short and a strip of bare page showed underneath. The game now fills the whole screen. The page behind it is also the room's own colour, so if any gap ever shows, it blends in.

## 0.3.35
- **Cleaner wheel numbers.** The numbers on the wheel keep the game's pixel lettering and the same size, but are now drawn so their edges stay sharp and even at any angle as the wheel turns, instead of breaking up when rotated. The chunky pixel wheel itself is unchanged.

## 0.3.34
- **New demo boards at the start of the tutorial.** You spin three late-game tables, each mixing many kinds of special chip and thrown with a special ball:
  - **A colour build:** Number Chips plus Kingmaker, Spotlight, Keystone, Red Herring, True Colours, Crescendo, Even Stevens, Streak Rider and more, with a Gold ball.
  - **A column build:** Crown, Box Office, Pillar, Tall Stack, Collector, Echo, Landlord and more, with a Comet ball.
  - **An area build:** one block of numbers stacked with legendary and mythic chips (Lightning Rod, Ace, Conductor, Hall of Mirrors, Packed House, Corner Post, Street Sign...). It lands a LEGENDARY!!! hit with a Glass ball.
- **Hands off the demo boards:** betting, taking back, Undo and Clear do nothing there. Just press SPIN.
- **Wei and Mei say these are rigged:** "They're the only rigged spins you'll ever get. Well, those and your first ball." They remind you again after the last one.

## 0.3.33
- **Quicker dialogue.** One tap shows the whole line at once. After 0.8 seconds the next tap moves on, the same for every line. The longer reading pauses are gone.
- **The tutorial spells out the chip rule:** you never win more chips. Whatever a bet wins goes straight into your Take. A winning bet comes back to your stack, and a losing bet is kept by the house. Wei and Mei say it before your first bets, and again after your first spin.

## 0.3.32
- **The score counter goes wild on big spins.** The spin's running Take now climbs the same ladder as the win titles:
  - NICE ONE!: it glows and jitters.
  - ON FIRE!: the digits wave and burn gold to orange.
  - JACKPOT!: it grows, and every extra digit slams in with a white flash, a clack, a shake and a burst.
  - HIGH ROLLER!: rainbow digits with afterimages trailing the wave.
  - MONSTER! and beyond: sparks pour off the number as it counts, and everything shakes harder.

## 0.3.31
- **The classic chunky pixel wheel is back**, on every screen (the table and the wheel picker) and every wheel. Its numbers are the white text with a crisp shadow, as before. The ball physics, hop lights and landing punch from 0.3.29–0.3.30 stay.

## 0.3.30
- **Every spin builds now, not just the big ones.**
  - As the ball skitters across the pockets, each pocket it bounces over that would pay you lights up on the wheel and the felt, with a bright, rising tick and a tap on phones. It's on your number!
  - A pocket that would pay off the whole table gets a crowd "ooh" too.
  - The ball leaving the track gets a soft whoosh.
- **The landing punches by what it pays.** A winning pocket bursts gold and glints, and the wheel kicks a little, all before the count starts. A bigger win gets a bigger burst, a stronger kick and a heavier buzz. A blank lands with just the thud.
- **Slow motion is kept for moments that matter:** a spin worth half the table's target slows as the ball comes down, a spin worth all of it gets the full moment (heartbeat, lean-in, spotlight and the rest), and the count slows for record-breaking spins. Ordinary spins stay brisk.

## 0.3.29
- **The ball moves like a real one.** Every throw now plays out in four phases:
  - The ball races round the track against the turning wheel, slowing as friction bites, with a faint chatter.
  - Too slow to hold the track, it drops and spirals down the cone, often clipping a diamond deflector with a hop and a jink.
  - It skitters across the frets in a few shrinking hops. Sometimes a fret kicks it back a pocket and it rolls in.
  - It settles in its pocket and rides round with the wheel as the wheel slows to a stop.
  
  It's worked out backwards from the result, so it always ends in the right pocket.
- **All the suspense stays:** the teeter on the fret, the rattle between neighbours, the overshoot and roll-back, the lean-in, spotlight, freeze, wobble and slow-mo moments, the fret ticks and bounce clacks. Twin Ball's second ball comes down just after the first.

## 0.3.28
- **Wheel numbers sized evenly on phones.** Every ordinary number on a wheel now uses one size, the biggest the tightest pocket allows. A longer label like the Zero wheel's "000" shrinks on its own, instead of making every number tiny. The Zero and Crooked wheels now read as clearly as the rest.

## 0.3.27
- **Sharper wheels on phones.** The wheel is still pixel art, but on a high-resolution screen it's now painted on a 2–3x finer pixel grid, matched to the screen. Frets, the ball track, the shine and the turret come out crisp instead of turning to mush.
- **Readable wheel numbers.** The numbers are painted onto the wheel in pixel digits on that finer grid, so they stay clear even when the wheel stops at an angle.
- **No slowdown.** The fine wheel is painted a few milliseconds per frame. The classic wheel shows straight away and the sharp one replaces it moments later, once per wheel per session. Small screens and menu previews keep the classic wheel.

## 0.3.26
- **The call bets are gone.** Voisins, Tiers and Orphelins have been removed: the Pawn Shop unlock, the extra strip on the felt, their lesson, and the Pinned Pocket upgrade, which only boosted them.
  - Anyone who bought the Call Bets unlock gets their 2 Markers back.
  - In a saved run, any chips or upgrades on the call bets are removed; the rest of the felt is untouched.

## 0.3.25
- **A shop item turns into what you're placing.** Drag a chip out of its window and the card fades into the chip itself, popping in with a round glow, so you see exactly what's going on the felt. A felt upgrade turns into a swatch of the cloth it will lay. Chips dragged off your rack are chips straight away.
- **Felt upgrades re-cloth their box.** Every upgrade now weaves its own pattern into the box it sits on, with an edge and a little life, instead of a thin stripe:
  - Hot: flames with rising embers.
  - Gold Trim: a gold inlay with filigree corners and a running shine.
  - Fat Box: quilted and padded.
  - Repeat Box: marching chevrons.
  - Lucky Colour: twinkling clovers.
  - Silk: a satin sheen that sweeps across.
  - Gilded: shimmering gold leaf.
  - Double Felt: double stitching.
  - Neighbour Link: a chain.
  - Pinned: pinstripes and a pin.
  - Diamond: a sparkling argyle lattice.
  - Magnetized: poles and a pulsing field.
  - Twin Square: a mirror line.
  - Spoke: turning spokes.
  - Lucky Lamp: a flickering pool of light.
  - Sweet Spot: a target.
  - Cornerstone: dressed stone corners.
  
  Higher levels weave richer, with a gold pip per level. The small badge stays in the corner.

## 0.3.24
- **Dragging feels physical.**
  - You now drag the whole item, frame, price and all. It lifts off its slot with a pop and a shadow, and tips as you swing it.
  - An empty outline marks the spot it came from.
  - Let go somewhere it can't go and it flies back to its slot and settles with a bounce. Nothing is bought.
- **Pulling an item out builds up.** Drag something out of a Cage window, or out of the free-pick box:
  - The border brightens and thickens, its pulse quickens, and sparks race round it faster the closer you get to the edge.
  - The item itself grows and glows, and ticks climb in pitch.
  - The moment it's out there's a burst, a whoosh and a buzz, the border flashes, and the free-pick box says **LET GO TO TAKE IT!**

## 0.3.23
- **The guided first night is rebuilt around doing, not watching.**
  - **You spin three late-game felts yourself first.** A felt covered in red chips, a column tower and a stack of a few numbers, each counted exactly like a real spin, with the callouts and the climbing score. One spin each, then your own run starts. (These demo spins are never saved and set no records, titles or Feats.)
  - **Your first chips:** Even Stevens is already in your hand and goes on RED or BLACK. Then your Number Chip stacks on the same colour, so that box pays twice.
  - **Your first bets are outside bets, with a hedge:** your colour, plus the column holding the most numbers of the other colour. Between them most numbers win, which keeps you alive while your felt grows. Single numbers are refused until table 2.
  - **Table 2 brings in inside bets:** a few single numbers of your colour, now that you've got chips that stay.
  - The guided first spin pays, but no longer pays off the whole table in one go.
- **The Cage lesson lights up what it's talking about**: the shop, your money, interest, a seller's window, a price, the PICK/BEST item, your rack and the reroll, one short line each.
- **Plain English throughout.** Each line is short. Game words (Take, felt chip, Cage, interest, reroll) are only said where they're first explained.
- **Beginners start on the French wheel** (Even Stevens and a Number Chip x2, with La Partage). The European wheel unlocks after your second game. Profiles that already have two games played keep it.

## 0.3.22
- **Free things come up in a centred box.** The Enforcer's stash, the "balls to spare" bonus and the night's free chip each open one at a time in a box in the middle of the screen. Tap one to read it; drag one **out of the box** and let go to take it. Dropping it back inside does nothing. The side TAKE boxes are gone.
- **Free chips are only given in the Cage, never mid-round.** The night's free chip (one of three) now comes in the Cage after the night's first table, not at the start of the table. During the guided first night, the starter kit stands in for it.
- The Cage's normal buying is unchanged: drag into your rack or onto the felt.

## 0.3.21
- **Buying is drag-only, so no more accidental purchases.**
  - Tapping or clicking an item in the Cage only shows its card.
  - To buy, drag it into your RACK, or straight onto a lit spot on the felt. The BUY button is gone.
  - Reroll and Buy Stack are still buttons.
- **Your rack and your bag sit right beside the shop counter**, framed and labelled, so every purchase is a short drag. The House Rules summary moved under the felt, and the Cage's felt is bigger.
- **The Ball Bag, simplified: one ball per throw.**
  - Your bag is six balls, all plain Ivory to start.
  - Drag a new ball (or an enchantment) from the Ballmaker onto the ball it should replace, and it's bought and in place in one go. There's no "add or swap" step any more.
  - The bag is always on show in the Cage, and on the table's balls row. Older saves with more than six balls keep them.
- **Free things are dragged too.** The table's free chip, the Cage's "balls to spare" bonus, the Enforcer's stash and on-the-house offers now show a green TAKE box: drag one in to take it. A tap only reads it.
- **New sprites** for the gold coin, the reroll arrow, the chip stack and the Extra Spin and Head Start perks: detailed 24×24 pixel art where they show big, with proper 12×12 versions for small sizes.
- **The wheel leans in on every throw:** it grows a little above the felt while the ball spins, holds a beat after the landing, then settles back. It's off with Screen shake OFF.

## 0.3.20
- **The highlight reel comes first.** Uncle Wei's late-game reel now opens the tutorial, right after one welcome line, before any explaining.
  - Taps can no longer skip a build before its score has counted up, so the habit of tapping through dialogue can't blow past it. The first build can't be skipped at all.
  - Each build is described in plain words, and the bubble fits on a phone.
- **Roulette from zero.** For anyone who's never played, Wei and Mei now start with the basics:
  - what the wheel is (37 pockets, 1 to 36 in red or black, a green 0);
  - that the ball picks one number;
  - that the felt has the same numbers;
  - how bets pay (one number 35 for 1, outside bets like RED 1 for 1, dozens and columns 2 for 1);
  - what the Take is, and how many balls and chips you get.

  Then they introduce felt chips as "what real roulette doesn't have". Every word is explained before it's used, and the pointer frames the wheel, the felt or the number being talked about.
- **Skippable, but not past what matters.**
  - Lines that teach the essentials carry a gold KEY tag: the basics, outside bets, felt chips, building on one area, levels and multipliers, and the four rules.
  - A tap first finishes the typing. The next tap moves on only after a short reading pause, longer on KEY lines, shown as a small filling bar.
  - The skip button in the guided night is now SKIP AHEAD: it skips the chatter but stops at every KEY line. The tutorial can still be turned off in Options.
- How to Play's first page is now "Roulette in a minute".

## 0.3.19
- **Wheel numbers in the game's pixel face.** The numbers use Silkscreen, the same face as the felt, drawn sharp at your screen's resolution as the wheel turns. They're pure white with a crisp shadow for contrast, and no heavy outline.

## 0.3.18
- **Back to the smooth wheel numbers.** The wheel's numbers are the bold, smooth, high-definition face from 0.3.16 again, with its faint shadow (0.3.17's pixel digits are gone).

## 0.3.16
- **High-definition wheel numbers.** The pocket numbers are no longer baked into the pixel-art wheel. They're drawn as sharp text at your screen's own resolution, turning with the wheel, in a bold clean face with a faint shadow. On a phone they're crisp instead of a smudge of pixels. The wheel itself stays pixel art.

## 0.3.15
- **Everyone starts over.** The first launch of this version resets every profile so everyone plays the new guided first night with Uncle Wei and Auntie Mei. A "Fresh start" note shows on the title screen.
  - **Wiped:** Markers, unlocks, styles, Feats, the collection, stats, run history, challenge levels, Daily and Weekly results, and any run in progress.
  - **Kept:** your Options.
- **New item: Chip Polish** (Cashier, rare, $7). Buy it, then drop it on any of your chips on the felt: that chip gains one level. One level per purchase, no twin needed. On a crowded spot it polishes your best chip. Wei and Mei's Cage coach recommends it, and the Cage-2 lesson and How to Play mention it.
- **Wheel numbers you can read on a phone.**
  - The wheel uses a bigger, bolder 4x6 pixel font with a dark outline on a wider number ring, wherever the pockets have room.
  - The portrait wheel is bigger: 142 px, up from 122. The SPIN column and the strip above the felt shift to make room, and the felt stays as it was, just a touch shorter.

## 0.3.14
- **The tutorial, rebuilt: a guided first night.** Uncle Wei and Auntie Mei now walk you through all three tables of night 1, and the Cage after each, teaching the four things that win runs:
  - **Table 1:** betting chips (a small handful per table, gone when it ends) vs felt chips (they stay all run, they're the engine). You make box bets on a rigged first spin, then put your Box Office on your build's own column or dozen.
  - **Cage 1, the economy:** cash, interest (+$1 per $5 held at a clear), PICK and BEST tags, rerolls.
  - **Table 2, focus:** bet on your build's area (it's lit; bets elsewhere are refused with a reason).
  - **Cage 2:** levels (stack twins) and multipliers, the late-game key.
  - **Table 3:** the Enforcer and how to play around them.
  - **Graduation:** the four rules in four lines.

  Every line follows the build you pick in Wei's highlight reel.
- **A build coach in the Cage.** Each visit (and after a reroll), Wei or Mei name the one buy that most helps your build and why. In order, that's:
  - a twin that levels up a chip you own;
  - a multiplier or upgrade;
  - a core piece;
  - or "save it".

  They also warn when you're spread thin or have chips sitting on the rack. The top buy gets a gold **BEST** tag.
- **A debrief after every table:** what scored most (and how much of the Take), a felt chip that never paid, and the one thing to fix, from your own numbers. Examples: bets that missed your area, no multiplier yet, a chip ready to level.
- **The BUILD checklist:** a new tab in the run info, and a BUILD line in the Cage you can tap. It covers:
  - core pieces owned;
  - focus (how many felt chips are on your area);
  - a level 3 chip;
  - a multiplier;
  - a House Rule;
  - an interest cushion.
- **Replaying the tutorial now replays everything:** the whole guided night, every lesson and every first-time tip, with the Cage and table features unlocking night by night as on your first run.
- The later lessons were rewritten to repeat the same four rules, and How to Play has a new page, "Building for the late game".

## 0.3.13
- **Back to the felt and wheel on their own.** The casino table added in 0.3.12 is gone: the wheel and the felt float in the room again, with the felt's own wood rail, cloth and lamp light from 0.3.11. SPIN and the balls row are back where they were, and the portrait felt is back to full size.

## 0.3.11
- **The wheels, redrawn as crisp pixel art.** Every wheel is now painted pixel by pixel at its real size and drawn with sharp pixels, in place of the smooth, slightly soft drawing. Wood, brass and steel are shaded in hand-picked tones lit from the top left, with checker-dithered highlights instead of blurry glows.
  - The numbers are a little 3x5 pixel font mapped round the plates, with a drop shadow. The Mini wheel's wide plates get them at double size.
  - Each finish has its own pixel details:
    - House mahogany: radial grain and a brass inlay ring.
    - Walnut: brass studs.
    - Ebony: mother-of-pearl dots and a pearl ring.
    - Rosewood: marquetry sectors.
    - Chrome: turned steel bands.
    - Gilded: engraved scrollwork on the rim and track, a laurel ring, ruby and sapphire diamonds, and a ruby on the turret.
  - Painted wheels are shared between screens, so each look is drawn only once.
- **A felt to match.**
  - A wooden rail now frames the felt's cut-out shape, in the equipped wheel finish's own wood and brass, with a lit and a shaded bevel like the wheel's rim.
  - The cloth has a fine pixel nap, and a lamp's pool of light falls over the middle of the table.
  - Every square is engraved: brighter printed gold lines, a groove and bevel inside each square, and numbers in the wheel's own pixel numerals.

## 0.3.10
- **Fix: replaying the tutorial.** Casebook > How to Play > PLAY THE GUIDED FIRST RUN AGAIN now starts the guided run straight away on the European wheel, with Wei and Mei. Before, it only cleared a flag, so it did nothing if you'd ever pressed SKIP TUTORIAL (which turns lessons off), started on another wheel, or continued a saved run. It switches lessons back on, and if a run is in progress it asks before replacing it.

## 0.3.9
- **One clean reading font.** All reading text (the Casebook, How to Play, Options, item cards, Wei and Mei's bubbles, hints) now uses Silkscreen, the thin, clean face of the small labels: 8px at Small, 12px at Medium (the default) and 16px at Large. Big titles keep the chunky Press Start 2P.

## 0.3.8
- **Casebook, Options and Credits go monochrome.** A near-black background in place of the warm room, grey panels and lines, white text and gold headings, with no brown anywhere. The Collection grid keeps its layout; its tiles and the detail panel beside it are grey now, and the detail panel's title gets a thin gold rule. Options cards and toggles match, with the lit choice in gold.
- **How to Play, rewritten in full.** Fourteen up-to-date pages:
  - The table
  - Betting chips (18 a table, +2 per table, up to 50, and they don't carry over)
  - Boxes first (Wei and Mei's trick)
  - Felt chips and levels
  - Builds that win (with Wei's reel)
  - The Cage and rarity
  - Felt upgrades and House Rules
  - The Ball Bag and elemental enchantments
  - Free chips, jobs and twists
  - Enforcers
  - Perks
  - The goal and playing on
  - Reading a hit
  - Speed, controls and saving

  The chip numbers come from the game's own settings, so they stay right.

## 0.3.7
- **Fix: late-game drops to the Home Screen.** On a crowded late-game felt, the felt-preview cache (odds, "pays on" hovers, could-clear rings) could hold about 60 MB of full felt snapshots. It emptied and refilled in a saw-tooth, and on the web memory once grown is never handed back, so a long run kept ratcheting the page's memory up until iOS closed the Home Screen app.
  - The cache is now keyed by short hashes, capped at 192 entries (oldest first out), drops hover jobs once they're done, and is cleared at every Cage visit and new run.
  - Memory soak (`tools/soak.gd`, a 63-chip felt through 300 layout changes): before, +60 MB peaks; now a flat +6 MB.
- **Never lose a spin.** The run saves as soon as a spin's result is decided, before the count plays, and on the web whenever the page is hidden (switching apps, locking the phone).
- **Straight back in.** If the app is closed mid-run, the next launch skips the title and resumes your run ("Picked up where you left off"). A normal quit to the title still opens on the title.

## 0.3.6
- **Uncle Wei is the black side:** a black dinner jacket with black satin lapels over a crisp white polo (soft collar, button placket), a white pocket square and a gold watch.
- **Auntie Mei's scarf is a fluffy white stole** draped round her shoulders, open at the throat, in place of the trailing scarf.

## 0.3.5
- **Uncle Wei's new look:** an emerald velvet dinner jacket with black satin shawl lapels, a black shirt open at the collar, a gold chain, a gold silk pocket square and a gold watch.
- **Auntie Mei's scarf is fluffy now:** soft white puffs wrapped round her neck, one end tumbling down her front, with wisps at the edges.

## 0.3.4
- **Uncle Wei looks his age.** He has a slick black side part in place of the tall quiff, and his face now shows the years: forehead lines, crow's feet, creases under the eyes, smile lines from nose to mouth, and a softer jaw.
- His hair can be one of four styles (side part, slicked back, textured crop or silver fox), each a single setting in `scenes/ui/guides.gd`.

## 0.3.3
- **Uncle Wei and Auntie Mei, round three.** Both faces are rebuilt as human heads: a cranium, cheekbones, a jaw angle and a rounded chin (his squarer, hers a softer V). They have almond eyes with an iris, pupil and catch-light, a lit nose bridge and nostrils, and real lips.
  - Wei: a black jacket with satin lapels over a grey V-neck knit and a white open-collared shirt, a white pocket square, broad shoulders, and a side-parted, swept-back quiff with a glossy sheen and a forelock. Sharper jaw, confident half-smile.
  - Mei: a red satin dress, a white silk scarf knotted at the throat, a gold and ruby brooch, pearl drop earrings and a gold bracelet. Long glossy hair with curtain bangs and a lock over one shoulder, full red lips with a Cupid's bow, a liner wing and a soft blush.

## 0.3.2
- **Uncle Wei and Auntie Mei redrawn.** New, more detailed pixel sprites, shaded pixel by pixel with rounded forms, proper eyes, lips and hands, and a clean outline.
  - Wei: a navy suit with red piping, a burgundy waistcoat, a tie, a red pocket square and a styled black quiff.
  - Mei: long dark hair, a black shirt under a cream waistcoat, red lips, gold earrings and a bracelet.
  - Both stand a little larger in the tutorial bubbles, and their Casebook portraits are cropped head and shoulders.
- **Sharper wheel numbers.** Wheel numbers are drawn at full resolution in a smooth bold face, sized to fit their plates, instead of the small pixel font scaled up.

## 0.3.1
- **New guides: Uncle Wei and Auntie Mei.** A married pair of high rollers replace Rosa everywhere: the tutorial, lessons, tips, quips, the Casebook and the Cage events. He always bets black, she always bets red, they never stop arguing about it, and between them one of them wins every spin. That's how they stay ahead.
  - They're big animated pixel sprites (breathing, blinking, talking, pointing, a raised palm for "not yet"). They talk in comic speech bubbles whose tails point at what they're explaining, sometimes both at once.
- **A new first run.**
  - Wei and Mei introduce themselves, then show **Uncle Wei's highlight reel**: five late-game builds (All Reds, All Blacks, Column Tower, Dozen Block, Number Stack), each spinning a real score into the millions.
  - Then the betting-chip lesson: you get a small, fixed stack each table (18 to start, 2 more per table cleared). It's for this table only.
  - Your first bets have to go on the boxes: pick a side (red or black), then a dozen or column. Single numbers are refused until later.
  - The first spin pays both boxes. Then come felt chips, playing out the table, and the Cage.
- **Build aims.** After the reel you pick a style to aim for. Items in the Cage that fit it get a green PICK tag for the first nights. The reel is also in the Casebook under How to Play, "Builds that win".
- **Hit callouts reworked.** The words on a hit (STRAIGHT UP!, STREAK, multipliers, NOT BAD, JACKPOT and the rest) now land one at a time on a steady beat. Each new word slams in on top, with the earlier ones stacked beneath it, and the whole stack leaves together once the count is done. They're always drawn above the wheel and the table, and duplicate words (NICE or BIG WIN under a title) are gone.
- **The wheels, rebuilt.**
  - Every wheel is now much more detailed:
    - a bevelled rim and a polished ball track with eight diamond deflectors;
    - number plates that turn with the wheel, and shaded pockets;
    - raised metal frets, a grained cone with bevels, and a proper turret with knobbed arms and a domed cap.
  - Each finish looks different:
    - the default is a revamped mahogany and brass;
    - Walnut has brass studs;
    - Ebony has mother-of-pearl inlays;
    - Rosewood has marquetry;
    - Chrome is brushed steel;
    - **Gilded** has engraved gold scrollwork, a laurel band, ruby and sapphire studs and an ornate turret.
  - The wheel is drawn once into a cached image and turned, so it costs no more per frame than before.

## 0.3.0
- **Elemental enchantments.** Every ball enchantment now belongs to one of eight elements, and an enchanted ball wears its element as a live pixel animation:
  - **Fire** (On Fire, Fever, Red Lacquer): flickering flames and rising embers.
  - **Frost** (Chalk Mark, Weighted, Horseshoe): orbiting ice shards, falling snow, a frosted rim.
  - **Storm** (Engraved Number, Straight Shooter, Jackpot Charm, Split Seam): crackling lightning bolts and flashes.
  - **Shadow** (Black Lacquer, Hex): dark wisps spiralling in, rising smoke, a blinking violet glint.
  - **Gold** (Midas, Golden Touch, Gilded Ball, Royal, House Crest): turning golden rays and glitter.
  - **Nature** (Rabbit's Foot, Kissed for Luck, Lucky Zero, Sevens Charm): leaves and a petal circling the ball.
  - **Water** (Oiled, Reverb): bubbles rising and a rippling ring.
  - **Arcane** (Infinity, Veteran, Crowd Favourite): a turning rune ring and stars on a tilted orbit.
- The animation plays everywhere the ball shows: on the wheel as it spins (with a trail and sparks in the element's colour), in the table's ball row, on the Cage counter, on item cards and in the MENU bag list (which now names the element, e.g. "FROST ENCHANT").

## 0.2.9
- **Every item has a detailed picture.** 61 items that were still simple shapes now have full pixel-art sprites in the chip style (outlined and shaded): the remaining chips, every felt upgrade and the House Rules. Patron, Wind-Up and High Rise were redrawn too (Patron was nearly invisible).
- **New enchantment: On Fire** (rare, $7). Take x2, +0.5 for every hit this ball scores at the table; a miss puts it out until the next table. The ball burns with animated flames wherever it's drawn: in the bag, in the Cage and on the wheel.

## 0.2.8
- **Balance pass from simulation.** The aim: a good player wins about 1 run in 4, and every night has some risk.
  - **Payments retuned night by night.** Nights 2–5 ask for a bit more (no more free early nights); night 7 asks for less, so the jump upstairs isn't a wall. A smart test bot now wins about 28% of runs, up from 7% in 0.2.7.
  - **Smaller betting stack that grows.** Runs start with 18 betting chips (was 25 at every table) and gain 2 at each table cleared, up to 50. The Pit Boss can now leave you as few as 6 (was 10).
  - **Chips on columns, dozens, colours and other boxes now build up** with level and stacking, like number chips, so spread-out builds can scale.
  - **New chips that scale with what you hold:** Deep Pockets, Chip Leader, Whale, Full Felt, Gallery and Shopaholic.
- **Wheels evened out.** Each wheel's payments were adjusted so none is much harsher than the European wheel: the Zero Wheel, French, Carousel and No Zero ask for less; Mini and Crooked for more.
- **Narrow builds pay more when they land.**
  - **Sentinel** (now rare, $6): a 0 with it pays +18 Take, then the whole spin x2 (+1 per level).
  - **Wheel Spoke** pays +8 (was +4). **Far Side** pays +20 (was +10).

## 0.2.7
- **Mythic chips.** A new rank above legendary, with prismatic frames, a deeper chime, rainbow glints on the felt and a burst when one turns up in the Cage. Mythic chips turn up from night 3, at most one a visit, and arrive at level 4:
  - **Lightning Rod:** 3 numbers are struck before every spin (they crackle on the felt). Land on one: Take x5.
  - **Gravity Well:** a ball that stops within 2 pockets of it on the wheel pays its number as a hit.
  - **Philosopher's Stone:** every spin, your lowest-level chip gains a level.
  - **Hall of Mirrors:** Kingmaker, Ace of Spades and Column Crown count their bonus twice.
  - **Doppelganger:** copies the effect of your highest-level other chip.
  - **Open House:** when it hits, every bet touching its number wins too.
- **Swap and stack felt upgrades and House Rules.**
  - Lay a felt upgrade on a square that has another: it replaces it, and the old one comes back as cash. Lay it on the same upgrade (lit green): it levels up, with bigger bonuses each level.
  - Every House Rule now levels when you buy it again.
  - With your rule slots full, a new rule can still be bought: pick one of yours to swap out (refunded).
  - In SELL mode, tap HOUSE RULES to sell one.
- **One rarity ladder, and prices that make sense.**
  - Every item is common, rare, legendary or mythic (balls lost "uncommon"). Several items moved rank (see `docs/rarity_ranking.md`).
  - Prices follow one scale across chips, upgrades, rules, balls and enchantments. The plain Number Chip is the cheapest chip, and any enchanted ball costs more than any common chip.
  - Enchantments have their own prices. Enforcer trophies show a value.
  - The hidden rarity surcharge is gone: the price on the card is what you pay.
- **Clearer names, no clashes.**
  - Chips: Permanent is the **Number Chip**; Tower is **Tall Stack**; Nickel is **Nickel & Dime**; Doorbell is **Next Door**; Night Owl is **The Regular**; Spare Key is **Zero Stash**; Fuse is **Cheerleader**; the Compound Interest chip is **Nest Egg** (the House Rule keeps its name).
  - Enchantments: Echo is **Reverb**, Compound is **Veteran**, Lucky Seven is **Sevens Charm**.
  - Mythic "The House" ships as **Open House**.
- **Vouchers are now Perks**, with four new ones from the Dealer: **Loyalty Card** (+1 free reroll every Cage), **High Roller Pass** (High Roller tables ask 10% less), **Night Cap** (balls left at a clear pay double cash) and **Back Room** (the Cashier sells 1 more chip).
- **New and redrawn art.** 13 chips that showed a blank circle now have pictures (Nest Egg, Landslide, Jackpot Bell, War Chest, Fractal, Hinge, Street Sign, Corner Post, Six Shooter, Tall Stack, Block Captain, Landlord, Packed House). Renamed chips are redrawn to match. The Perks get their own cards, the Mythics their own art, and Veteran a star medal.
- **Weaker chips buffed:** Hedge +6 (was +4), Bridge +3 a number (was +2), Signpost +$3 a level (was +$2), Streak Rider up to level 10 (was 8).
- The Cage says ENCHANTMENT, not ENGRAVING.
- (Testing tools) An `items` smoke run checks the Mythics, the upgrade swap and level, the rule swap, and renders every item's icon on one sheet. The sim's bots swap and level sensibly. Fixed a sim crash on runs that go past the Act's last night.

## 0.2.6
- **The glimmer is the star now.** The band of light on the cloth is a faint haze that fades in and out. What you see is the rare and legendary chips lighting up one after another along the diagonal as it passes:
  - a streak of light crossing each chip's face;
  - a four-point star that grows with the light and leaves a short afterglow behind the band;
  - a bright rim on the lit side.
  - Rare chips glint silver-white; legendary chips glint gold, bigger, with a warm halo and a second twinkle.
- **Big wins flare the felt.** A paying spin that reaches NICE ONE! or BIG WIN (or the last ball) sends a sweep straight away, with glints bigger and brighter than usual.
- **Legendary chips breathe.** Between sweeps they keep a slow gold ring and the odd twinkle.
- **No lag from any of it.** The shine is drawn on its own light layer, so the felt is no longer redrawn while it sweeps. On a crowded 70-chip felt, frames while sweeping now match frames with the shine off; before, the sweep added about 5 ms a frame. The old legendary halo, which redrew the whole felt ten times a second, is gone too.
- Fixed a rare crash in the particle batch when more than 1,500 particles were alive at once.
- (Testing tool) The `perf` smoke run measures the felt mid-sweep and with the shine off, and runs with vsync off so frame times show the real work.

## 0.2.5
- **The felt catches the light.** Every few seconds a soft band of light sweeps across the felt from the top left to the bottom right. Rare and legendary chips glint as it passes over them: a little four-point sparkle and a bright rim. Legendary chips glint gold, bigger, with a second twinkle. Options > Room motion OFF holds it still.

## 0.2.4
- **A cosier look everywhere, not just the home screen.** The UI moves from green to the warm tones of the home screen. The felt and the wheel's zero stay green; everything around them is warm.
  - Panels and cards (Options, the pause menu, Rosa's dialogue, run info, the night cards, the Pawn Shop goals, the side-job strip) are now dark mahogany leather with brass trim.
  - The table's tray bays and the Cage counter are lined with oxblood baize.
  - Quiet text is a warm taupe instead of a grey-green, on the loading page too.

## 0.2.3
- **A landscape loading screen.** Laptops and phones held sideways no longer get a tall phone-shaped card while the game downloads. They get a wide card: ROULETTER in neon on the left, a big pixel roulette wheel on the right with the ball in a pocket, and the felt running along the bottom. The progress bar sits on the felt. Upright phones keep the tall card.
- **Options > Orientation (phones):**
  - AUTO turns with your phone, as before.
  - LANDSCAPE or PORTRAIT keeps that layout however you hold the phone: the whole game turns a quarter so it stays upright in your hand.
  - Android browsers in full screen or installed apps also hold the screen still; iPhones rely on the in-game turn.
- **A tidier Options screen.**
  - Settings are grouped into cards: Display, Gameplay, Effects and Sound.
  - Every choice is on show side by side, with the current one lit in gold, instead of tapping to cycle.
  - Volumes have a level bar.
  - Landscape has two columns with the explanation along the bottom; portrait has one scrolling column.
  - At Large text each setting's choices sit under its name.
  - Particles is in the Effects card (AUTO, LOW, MED, HIGH).
- **Win titles start at NOT BAD!, not HAHA!.** The ladder now climbs NOT BAD!, NICE ONE!, ON FIRE!, JACKPOT! ... LEGENDARY!!! (titles you had already reached are kept).
- **Big moments are saved for big spins.**
  - The heartbeat lean-in (the dim room, the spotlight and the rest) now plays only for a spin that alone covers the whole payment.
  - A spin worth half the payment gets the slow motion only.
  - Smaller spins play straight, even when they finish the table.
- (Testing tool) A `turn` smoke run locks the orientation against the window, screenshots the turned game and clicks through it. The moments run adds the new slow moment.

## 0.2.2
- **Table decor in the Pawn Shop.** Ten little things to set on the home screen's table for Markers: a Potted Fern, a Cactus, a Rubber Duck, a Cocktail, Lucky Dice, a Lucky Cat, a Teddy Bear, a Panda Plush, a Goldfish Bowl and a Gold Trophy (2-5 Markers). Up to three at once, on the rail around the wheel; click one to put it out or take it back. Some move: the cat waves, the goldfish does laps, the duck bobs, the fern sways.
- **No more smoke.** The rising wisps (the wiggly column of circles over the table) are gone, on the home screen and behind every other screen.
- **A livelier home screen:** a few more chips tumble down, and the floating lights drift and bob a little more.
- Fixed: Options > Particles on AUTO reset to LOW whenever the game was reloaded.

## 0.2.1
- **AUTO spin, from night 8.** An AUTO toggle joins the SPIN button once the nights get long. On, it throws again after every count with the bets that went back down, until you tap it off, your bets are gone or the table ends.
- **The version shows in more places:** the pause menu and the end screen now carry it next to the seed (the title screen and credits already did), so a screenshot or a bug report says which build it came from.

## 0.2.0
A change of direction: the run chases a **Take goal** instead of a debt, and builds can now scale for as long as they compound.

- **The goal is a million Take, not a million-dollar marker.** Every table's Take counts towards the run's goal: **1,000,000** (5,000,000 in Act II, +25% a grade). Reach it at any table and you've won; the run plays on until a table beats you. The HUD meter, the table cards, the cleared-table tally, the ceremony (a goal ticket stamped MADE IT), the end screen and the Casebook all speak in Take. Old saves' paid-off markers count as a reached goal.
- **A new payment curve.** Three tables a night (Floor, High Roller, Enforcer): 8 on night 1, 400 on night 4, 10,000 on night 7, 200,000 on night 10 (where the million usually lands), then x3 a night after it.
- **Builds that compound.** Small setups score exactly as before; committed ones grow:
  - number chips' levels compound past level 3 (x1.1 a level); Kingmaker, Ace and Crown multiply again past level 3;
  - **crowded squares:** 3+ of your chips on one number lift each other (x1.15 per other chip);
  - **neighbourhoods:** 4+ chips on the numbers right next to one lift it (x1.06 each);
  - four new **Crowd chips**: Tower, Block Captain, Landlord, Packed House.
- **House Rules level up.** Buy a rule you own and it levels instead of taking a slot: payout bonuses count once more per level, multipliers multiply again. With your slots full the Pit Boss offers only level-ups, and the Cage never shows anything you couldn't buy.
- **Enchanted balls replace engravings.** The Ballmaker sells three balls a visit; each may arrive enchanted (more often, and rarer, later on) and keeps it for good. 13 new enchants join the old 12, among them Infinity (x1.15 per win, forever), Royal, Fever, Echo, Straight Shooter and Jackpot Charm.
- **The Cage: the Cashier plus one rotating merchant.** Everyone gets a turn before anyone comes back; nobody works two visits in a row.
- **Every line of the count.** Each felt upgrade, House Rule, cluster line, Amplifier, level, stack and enchant gets its own line under the bet it changed, the score climbing with each one. The result scrolls; ALL > opens every line.
- **Win titles.** The banner climbs as the score is counted: HAHA!, NOT BAD!, ON FIRE!, JACKPOT! ... up to LEGENDARY!!! for a decillion-Take spin (rainbow letters, sparks, slow motion). Titles you reach are kept in a new Casebook TITLES tab.
- **Night view.** Each night opens on its three tables with the Enforcer marked BOSS; the Cage shows the night as three pips (tap for the card), and the run panel has a NIGHT tab.
- **Run info on every platform.** The "i" button (or Tab) opens NIGHT, RULES, FELT, BAG and LAST SPIN tabs. Rule tokens open on a tap; holding any square can Inspect every chip on it.
- **The table:** your bets stay on the felt while the spin is counted (winners fly home at the end), and the winning number glows.
- **More particles, for less.** Four times the particle budget in one batched draw; gold spills from winning spots, glints, sparkle trails and chip clatter. Options > Particles (AUTO is MEDIUM on phones and the web).
- **Big numbers everywhere.** Takes and payments are floats shown up to decillions (K, M, B, T, Q, Qi ... Dc, then 1.23e45). Fixed the lost-run end screen's message.

## 0.1.25
- **No more story scenes.** The intro, the between-run scenes and the night interludes are gone: like Balatro, the game's personality now lives in quick lines, not text boxes you have to click through.
  - **Quips:** a character's portrait slides into the corner with a speech bubble for a few seconds and slides out. Play never stops for it (tap it to dismiss).
  - **Enforcers** say their line as their table starts and when you beat them.
  - **Cage vendors** greet you the first time their window opens, and chat now and then after.
  - **Rosa** chimes in on big moments: paying off the marker, a million-Take spin. She still coaches you through the game.
  - The "END OF ACT I / II" cards still mark your first win of each act.
- **Casebook: the Story tab is now Faces**, a gallery of everyone at the Gilded Ace: Rosa, the Cage vendors and every Enforcer. Faces you've met show their portrait, who they are and their line; the rest stay in shadow until you meet them.
- **Fixed the dark bands along the edges on iPhone.** The room behind the game drew a stepped vignette along the window's edges that read as hard borders on a phone; it's now a soft radial shade on wide screens and gone on upright phones. The CRT filter's own vignette is gentler too.

## 0.1.24
- **Rosa coaches you through the game, Balatro-style.** When she explains something, the room dims except for the thing she's talking about, with a gold frame and an arrow pointing at it; tap to move on. While she's waiting for you to do something, a pulsing frame and a bobbing arrow sit on what to touch.
  - **The guided first table and Cage** now point at everything as she explains it: your Take and the payment, your balls, the felt and its odds, your rack, the bet sizes, RED, the pay-off chance, SPIN, the Cage counter and NEXT TABLE.
  - **Lessons the first time you meet each part:** free chips, Enforcers, side jobs and conditions, House Rules, levels and stacking, area and cluster chips, the Ball Bag, call bets, and paying off the marker. Each plays once and replaces the older one-line tip it covered.
  - **Options > Tutorial:** turn it off, or back on to replay every lesson. SKIP TUTORIAL in any lesson turns them all off.
- **Call bets explained.** Hover or hold Voisins, Tiers or Orphelins: their numbers light up on the felt and their slice lights up on the wheel, and the description says what they are ("Voisins du Zero: the 17 numbers around 0 on the wheel"; Tiers: the 12 opposite 0; Orphelins: the 8 left over). Rosa walks you through them the first time you have them.
- **Casebook > How to play** gains Call bets, Clusters and areas, and Paying off and playing on, and Chips and levels is updated for linear levels.
- (Testing tool) A `coach` smoke run screenshots the coach and the call-bet lesson.

## 0.1.23
- **Second balance pass from the sim** (full numbers in `docs/rarity_ranking.md`):
  - The v0.1.21 nerfs landed: Block Party now adds about +33% to a late build (was +473%), Crescendo +64% (was +185%), in line with the other legendaries.
  - Ivory Tower measured third-strongest: now **legendary**. True Colours and Sweet Spot measured mid-pack: now **rare**. Big Spender (+15% and about +$11 a table) is now **rare**.
  - **Hot Hand** is x4 (was x3). **High Rise** works from level 4 (was 5).
  - **The Zero Wheel asks 15% less**: its zero-chip kit measured among the weakest, and it was the hardest wheel to pay off.
- With v0.1.22's easier payments, the sim's bots now pay off Act I 7-53% of the time depending on the wheel (the synergy bot: European 53%, Mini 47%, French 43%, Twin/Crooked/Cheater's 40%).
- (Testing tool) The strength report measures House Rules by playing a real table of spins.

## 0.1.22
- **Payments ease off: about 20% lower to start, and a gentler climb.** Night 1's first table asks 8 (was 10), and each table asks 1.45x the one before (was 1.5x), about x3 a night:

| Night | Floor | High Roller | Enforcer |
|---|---|---|---|
| 1 | 8 | 12 | 17 |
| 2 | 24 | 35 | 51 |
| 3 | 74 | 108 | 156 |
| 4 | 227 | 329 | 477 |
| 5 | 691 | 1,002 | 1,453 |
| 8 | 19,580 | 28,391 | 41,167 |
| 12 | 1.7M | 2.5M | 3.6M |

  (So night 4's Enforcer asks 477, down from 865; night 8's from about 112,000 to 41,000.)

## 0.1.21
- **Balance pass from the sim's measurements** (each item's gain to late-game builds):
  - **Block Party toned down** (it measured +473%, five times anything else): +15% per number of yours near the ball (was +20% per chip), counting each number once and at most 5, so x1.75 a level at most.
  - **Crescendo toned down** (+185%): counts at most 8 kinds of chip, so x1.8 a level at most.
  - **The weakest chips buffed** (they measured under +3%): Seventh Heaven +6 per chip (was +3), Nickel +2 (was +1), Odds Maker +0.5x a level (was +0.25x: red pays 2 to 1 at level 2), Hedge +4 (was +2), Sentinel +18 (was +8), Bridge +2 per number covered (was +1), Wildcard Zero +15 (was +6).
- (Testing tool) The strength report now plays House Rules through a real table of spins (same seed, with and without the rule), so streaks, first and last spins, zeros, extra balls and cash all count; it samples builds from night 4 on.

## 0.1.20
- Added `docs/rarity_ranking.md`: the measured late-game strength of every item and its rarity change.

## 0.1.19
- **Rarity now follows late-game strength.** Every chip and felt upgrade was measured by how much it adds to late-game builds (see `docs/rarity_ranking.md` for the full table), then re-ranked: the strongest are legendary, the solid ones rare, the rest common. Multipliers are never common; a few favourites (Echo, Mirror, Landslide, Jackpot Bell, Fractal, Wildcard Zero, Magnet) and the cash/utility chips keep their rarity. Prices move $1 with each step.
  - Up to legendary: Block Party, Crescendo, True Colours, Street Sign, Corner Post; Double Felt, Sweet Spot (upgrades); Crowd Pleaser (House Rule).
  - Up to rare: Porch Light, Four-Leaf Clover, Seedling; Gilded Number (upgrade).
  - Down to rare: Compound Interest, Ivory Tower.
  - Down to common: Jackpot Jar, Far Side, Square Deal.

## 0.1.18
- (Testing tool) Fixed a typo in the screenshot tour script that stopped it running.

## 0.1.17
- **Fixed the freeze on big late-game tables.** The pay-off chance in the HUD tracked every distinct total your remaining spins could add up to; with lots of balls and late-game payments in the millions that number exploded, freezing the table (you couldn't spin or place chips). It now counts in 256 steps between zero and what you owe: exact for small payments, a close estimate for big ones, the same tiny cost however big the numbers get, and cached per layout. On a 70-chip night-12 felt the screen's per-frame work dropped from about 95 ms to about 2 ms.
- A crowded felt with legendary chips redraws its shimmer half as often.
- (Testing tool) A `perf` smoke run measures frame times on a crowded late-game table.


## 0.1.16
- (Testing tool) The sim's strength report measures 10 late-game builds instead of 24, so it finishes in reasonable time.

## 0.1.15
- **Payments ease off a little:** each table now asks 1.5x the one before (was 1.6x), about x3.4 a night. Night 1: 10 / 15 / 23. Night 2: 34 / 51 / 77. Night 3: 115 / 173 / 259. Night 4: 384 / 577 / 865. Night 8 reaches about 11,000, and the millions arrive around night 12.

## 0.1.14
- Night 1's first table asks 10 (was 15); every table after still asks 1.6x the one before (night 1: 10 / 16 / 26, night 2: 41 / 66 / 105, night 4: about 1,800 at the Enforcer). At 15, even the sim's bots failed the very first table a third of the time.

## 0.1.13
- **Every description rewritten for players new to roulette.** Chips, felt upgrades, House Rules, balls and engravings now say plainly when they trigger ("Ball lands on it", "Its column wins", "Ball stops next to it on the wheel") and what they do, still in one short line. Terms like even-money bets and call bets get a one-line explainer on the card.

## 0.1.12
- **Payments climb much faster.** Every table now asks 1.6x the one before, starting at 15 on night 1's Floor (about x4 a night): night 1 is 15 / 24 / 38, night 2 61 / 98 / 157, night 4 about 1,000 / 1,600 / 2,600, night 8 about 740,000. Builds have to keep multiplying to keep up.
- **Free picks on a phone show their card first.** The free chip at a table, the "On the house" pick, the Enforcer's stash and the bonus picks now take two taps on a touch screen: the first shows what it does, the second takes it (tap another to read that one instead). With a mouse, one click still takes it.

## 0.1.11
- (Testing tool) The balance sim has a `strength` report: it saves late-game builds from play-on runs and ranks every chip, House Rule and felt upgrade by how much it adds to them, so rarity can follow late-game power.

## 0.1.10
- **Multi-ball spins count up the exciting way round.** When a ball lights several pockets (Twin Balls, Triplets, Comet, Cue Ball, the Twin Ball wheel and the rest), every ball's Take is added first, then all the multipliers slam in together on the whole pile, ending on one big total. Before, the first ball's multipliers fired, then the other balls' amounts trickled in after the TOTAL.
  - Each multiplier counts once per spin, at its biggest (a Kingmaker hit on two balls is x1.5 once, applied to both balls' Take).
  - A split ball's share now scales its pocket's Take instead of being its own x0.6 slam.
  - Bets that miss come off once, against the whole spin.

## 0.1.9
- **No more lag on a crowded table.** The betting screen used to work out every pocket's result (for the pay-off chance, Take per spin and the gold "could clear" rings) in one go after every bet, and again for every square a held chip passed over: on a felt with 30+ chips that was a noticeable stall each click, worse on phones and in the browser. That work now runs a few milliseconds a frame, like the Cage already did; the HUD updates a moment later instead of freezing the screen. Holding a chip over the felt shows "working out where it pays..." for a beat on a busy felt.
- The felt draws faster too: it looks each square's chips up once per redraw instead of scanning the whole felt for every square.

## 0.1.8
- **Scaling you earn by placement, not by levelling.**
  - **Levels are linear again.** A level 5 chip pays 5x. Kingmaker is x1.5 +0.5 a level, Ace x2 +1 a level, Column Crown x1.25 +0.25 a level; Compound Interest, Crescendo, Block Party and True Colours add their bonus once per level instead of compounding.
  - **Four cluster chips** sit on inside line bets and multiply your permanent number chips inside them. Overlapping lines multiply each other, so a tight block of numbers with chips on the gaps between them is where the big numbers come from:
    - **Hinge** (legendary, a split): x2, +0.5 a level.
    - **Street Sign** (rare, a street): x1.75, +0.5 a level.
    - **Corner Post** (rare, a corner): x1.5, +0.25 a level.
    - **Six Shooter** (rare, a six-line): x1.25, +0.25 a level.
  - **Area chips pay for what you've built there.** Black Cat, Red Herring, Odd Fellow, Even Keel, Low Roller, Penthouse, Dozen Watch, Pillar, Box Office, Even Stevens and the pattern chips (Prime Time, Square Deal, Teen Idol, Fibonacci, Nickel, Seventh Heaven, Last Digit) now pay per permanent chip of yours in their area (each counts itself), so committing to a colour, column or set is what grows them.
  - **Echo** now levels only the chips in its column. **Tall Stack is now Skyline:** +1 Take per chip of yours in its column, every spin. **Crowd Pleaser:** +10% per chip of yours on the winning colour.
  - **Self-levelling chips slowed:** Compounding up to level 8, Snowball +1 a hit up to 12, Seedling up to 5, Streak Rider up to 8, Landslide up to 16, and Compound Interest gains a level per night (not per table).
  - **Every multiplier is rare or legendary.** Black Tie, Red Streak, High Stakes and Thirteen (House Rules) and Cornerstone, Hot and Gold Trim (felt upgrades) move up from common.

## 0.1.7
- **The sky's the limit again.** Levels compound with no ceiling (a level 20 chip pays x69, level 30 x650), and Landslide doubles up to level 64. The best late-game builds can reach the quadrillions.
- Huge numbers read cleanly: past billions they show as T (trillions) and Q (quadrillions).
- Kept from 0.1.6: rare and legendary chips cost $1 / $2 more, and nights 3 and 4 ask 70 / 200.

## 0.1.6
- **Rein in the runaway late game, and tighten Act I.**
  - Levels compound up to level 10 (x7.45); each level past that adds a flat +25% instead of multiplying again. Deep chips still snowball, without one chip reaching x1,000,000.
  - Landslide doubles up to level 32 (was 64).
  - Rare chips cost $1 more in the Cage and legendary chips $2 more, since they arrive levelled.
  - Nights 3 and 4 ask 70 / 200 (was 65 / 180).

## 0.1.5
- **Rare and legendary chips are stronger: they arrive already levelled.** A rare chip comes in at level 2 and a legendary at level 3, whether you buy it, are given it or pick it as a free chip. Since levels compound, that's x1.25 and x1.56 on top of whatever it does, and stacking one onto a chip you own adds 2 or 3 levels at once. Their cards say so ("Rare: arrives at level 2.").
- **Head Start is common again.** It borrows the Momentum House Rule's picture, and the Cage was taking its rarity from the picture too, so it showed a legendary frame. Favours and vouchers now never take on a rarity.
- **Payments climb a little faster**, to match builds that scale further:
  - Nights 2 to 4 ask 22 / 65 / 180 (was 20 / 55 / 150). Night 1 is unchanged.
  - Nights 5 to 8 ask 500 / 1,300 / 3,400 / 9,000 (was 400 / 1,000 / 2,500 / 6,000).
  - Each night after the eighth asks 3x the one before (was 2.5x).

## 0.1.4
- **Builds scale all run long, so the best ones reach the millions.**
  - **Pay keeps pace with prices.** Clearing a table now pays $1 more for each night after the first (Cage prices already rise $2 a night), so you can still afford to grow your build on the later nights. Night 1 is unchanged.
  - **Levels compound.** Each level past the first multiplies a chip's payout by 1.25 again (was +25% each, added up). Levels 2 and 3 feel the same as before; a level 10 chip now pays x7.5 its normal rate instead of x3.25, and a level 15 chip x28.
  - **Growing chips grow further.** Streak Rider now grows up to level 30 (was 8), Seedling up to 20 (was 5).
- **Five new scaling chips**, small when you buy them and big if you keep them all run (they're in the Almanac under SCALING CHIPS):
  - **Compound Interest** (legendary): any win multiplies the spin x1.1 per level, and it gains a level every table you clear.
  - **Landslide** (rare): every hit doubles its level, up to 64.
  - **Jackpot Bell** (legendary): grows a level every miss; when it hits, the spin is x(1 + level/4), then it resets.
  - **War Chest** (rare): any win multiplies the spin by 1 + (your cash / 30) per level. Saving pays.
  - **Fractal** (legendary): when it hits, your Kingmaker, Ace, Crown and Compound Interest count one level higher that spin.
- **New Feat: Millionaire.** Score 1,000,000 Take in a single spin.
- Big totals read as K / M / B everywhere: the end screen, losses in the count, and the spin preview.

## 0.1.3
- (Testing tool) The balance sim has a `playon` mode: runs keep going past the marker until a table is lost, and it reports how many nights builds last, their biggest spin and their biggest table Take.

## 0.1.2
- **Paying off the marker is a moment.** When the last payment clears, the room goes dark, your marker (the IOU to Mr. Vance) slides in and a red **PAID** stamp slams onto it, with a flash, a shake, a coin shower and fireworks over a gold sunburst, then "PAID IN FULL" and the victory music. Tap to skip; then you play on.
- **The winning end screen looks like a win**, not a recoloured loss:
  - a slow gold sunburst behind the title and marquee bulbs chasing round the edge;
  - the title drops in and lands with a coin shower and a jackpot sting, then a few seconds of fireworks;
  - your Total Take and Markers earned count up from zero;
  - your marker, stamped PAID, pinned up beside the title (on a wide screen).

## 0.1.1
- **Every run plays on.** Paying off the marker no longer ends the run, in Act I, Act II, the Daily, the Weekly and challenges alike. A "PAID IN FULL" card marks the moment (the wheel counts as beaten right then), and the nights carry on until a table's Take beats you. The run still counts as a win however it ends, and the end screen shows the night you paid off and how many nights you lasted after it. The HUD's marker reads "PAID +N" while you play on.
- **ENDLESS is gone from wheel select**, since every run is now endless once it's paid off.
- **The Take climbs faster later on.** Nights 5 to 8 now ask 400 / 1,000 / 2,500 / 6,000 (was 300 / 600 / 1,200 / 2,400), and each night after the eighth asks 2.5x the one before (was 2x). Nights 1 to 4 are unchanged.

## 0.1.0
- **Deep chips pay more.** A permanent chip at level 2 or higher now earns an extra 25% for every level past the first, on top of its normal scaling: a level 3 chip pays x1.5 more than before, a level 5 chip x2. A few well-levelled chips now outscore a wide spread of fresh ones. The spin breakdown shows it as its own line ("Level 3 chip on 17: x1.5").

## 0.0.99
- **A run recap on the end screen.**
  - **REPLAY** plays back your best spin: the pocket, each scoring chip lighting up in turn, then the multipliers slamming in. It plays once on its own when the screen opens.
  - A new **Star chip** line names the chip that earned you the most Take over the run.
  - Your final felt sits beside it, with your top chips.
  - **Copy summary** copies a short text recap (verdict, wheel, nights, Take, best spin, star chip, seed), ready to paste to a friend.

## 0.0.98
- **Events between tables.** About one Cage visit in four now opens with a quick choice:
  - **Lucky Lou's Side Bet:** stake $5 that you clear the next table in 3 balls or fewer, for $15.
  - **The Collector:** swap a random chip on your felt for a random rare or legendary one, same square and level.
  - **The Pit Boss's Rigged Table:** the next table asks 20% more Take but pays double cash.
  - **Tip the Dealer:** $4 for an extra ball at the next table.
- The scroll arrows in the Cage hide while a choice is on screen.
- (Testing tool) The sim's synergy bot now buys toward its build's pairs, levels the chips it owns and saves money when nothing fits.

## 0.0.97
- **Daily and Weekly results are kept apart.** Playing a Daily used to wipe your saved Weekly runs (and the other way round), because both shared one list. Each now keeps its own five best runs and its own best, and the Casebook's Runs tab shows a "TODAY'S DAILY" section beside "THIS WEEK'S CHALLENGE". Daily results saved by older versions move across on their own.

## 0.0.96
- **MEDIUM text is crisp.** Drawing the pixel font at 12px (off its 8px grid) made some strokes, like the "I", come out thin. MEDIUM now uses the game's title font, Press Start 2P, at 8px: every stroke a whole pixel, in upper and lower case, a clear step up in size from SMALL. SMALL and LARGE are unchanged.
- The story box gives MEDIUM lines a little more room between them.

## 0.0.95
- **No more seam on the felt.** Each square's colour now runs right up under its printed line, so the hairline gap that showed in browsers (at their in-between zoom levels) is gone.
- **Three text sizes: SMALL, MEDIUM and LARGE.** MEDIUM (12px) is the new default for everyone, between the old Normal (8px, now SMALL) and LARGE (16px). It sizes the story, Options, the Casebook, item cards and hints; the table's HUD and the felt stay compact. If you had LARGE on, it stays LARGE.
- **A cleaner Cage.** The description strip between the vendors and the felt is gone; an item's card already says what it is and does. The felt moves up into the space (and gets a little bigger), and BUY sits with the PLACE / MOVE / SELL buttons. On a phone, the hint under the felt wraps onto two lines instead of being cut off.
- **The Loan Shark is gone.** No more loans that made the next payment bigger. Older saves with his window or a loan on the counter load without them.

## 0.0.94
- **Three more kinds of Pawn Shop style**, beside cloths and wheel finishes (all looks only):
  - **Betting chips:** Monte Carlo (pearl, lilac, teal, gold), Neon, Noir and Gold Rush recolour your 1 / 5 / 10 / 25 chips.
  - **Ball trail:** Comet (blue), Ember and Rainbow trails behind the plain ball (special balls keep their own).
  - **Table lamp:** Ruby, Amber, Tiffany and Neon glass for the lamp over the home table.
  - The Styles tab now has five rows: stacked when the phone is upright, in two columns on a wide screen. Hover or tap a tile to preview it.
- **Runs remember their build.** In the Casebook's Runs tab, each run's details include a little picture of its final felt: a gold dot on every number that held a chip (bigger for higher levels), and a count of chips on the outside boxes.
- **Feats for how you won:**
  - **Travelling Light:** win with 3 or fewer kinds of permanent chip.
  - **Monochrome:** win with every number chip on one colour.
  - **Monster Spin:** score 10,000 or more Take in one spin.
  - **Five High:** score a spin with five or more multipliers.
  - **Tall Order:** raise one chip to level 10.
- Feats for beating the new Enforcers: **Odds On** (The Bookie), **Swept Up** (The Sweeper) and **Card Counter** (The Cardsharp).

## 0.0.93
- **A one-hand Cage on phones.** Held upright, PLACE / MOVE / SELL now sit in a bottom bar beside NEXT TABLE, right under your thumb, with your rack just under the felt.
- **A busy Cage scrolls.** When more vendors are working than fit across a phone, arrows at the counter's edges slide it along. The description panel no longer spills over the felt with a long vendor list.
- **Splits and corners without the fiddly lines.** On a phone, hold a number: a menu lists every split and corner it's part of ("Bet SPLIT 17/20", "Bet CORNER 16/17/19/20"), plus Inspect.
- **Large text reaches the hints.** With Text size on LARGE, the one-line hints at the table and in the Cage use the bigger text on a phone held upright.
- **Turn it upright.** A phone held sideways gets a one-time tip that the table fits better upright.
- **Help for the hardest wheels.** The Zero Wheel starts with $9 (was $6), the Twin Ball and Carousel with $7 (was $4), and the Carousel's payments ease from x1.2 to x1.05. In the sim, the simple bot now wins Act I 12-27% on every wheel (the Carousel was 12%).

## 0.0.92
- **"Works well with" on chip cards.** Each chip's card names one or two chips it pairs well with. It only names chips you've already come across, and never explains why: working out the synergy is still up to you.
- **Three new Enforcers**, one for each wheel that didn't have its own:
  - **The Bookie** (Mini Wheel): every winning bet pays one less, never below evens.
  - **The Sweeper** (Zero Wheel): any zero sweeps a fifth of the table's Take away.
  - **The Cardsharp** (Cheater's Wheel): the last number that hit is marked, and chips on it can't score.
- **Two new balls** that split into more balls:
  - **Splitter Ball** (rare): lands on a zero and splits into 2 fresh balls, each scoring in full.
  - **Relay Ball** (rare): a hit relaunches it once, and the fresh pocket scores in full.
- **Daily mode** beside the Weekly: a new wheel and seed every day, the same for everyone, on the House Marker. It shares results with the same codes.

## 0.0.91
- **Hold a number to see what it would pay.** On a phone, a long press on a number shows "LANDS HERE: +X" for your layout as it stands, and lights up every spot that would pay.
- **iPhones feel the hits.** Where the browser can't vibrate, wins add a tiny screen shake, and big wins also get a soft thunk you feel more than hear.

## 0.0.90
- **The slow-motion throws have variety.** A throw that would pay the table off now plays one of five staged moments, never the same one twice in a row:
  - **Lean:** the wheel grows towards you and the room dims under a heartbeat (the original).
  - **Spotlight:** the room goes dark except for a cone of light on the wheel, and the ball trails fire.
  - **Felt cut-in:** the felt lights up beside the wheel, and every square that would pay pulses.
  - **Freeze-frame:** everything stops dead for a breath before the drop, with a flash and a chime.
  - **Wobble:** the wheel sways as it slows, under a drumroll.
  - Enforcer tables always get a **red spotlight**.
- **How the ball settles varies** on those throws and on near misses: it teeters on the fret, rattles between neighbouring pockets, or rides one pocket past and rolls back.
- **The Take builds when multipliers stack.** Each multiplier slams the running total in ("x2.25", then "x4.5"...), bigger and hotter each time, with a beat between slams. Two or more land as a final "TOTAL xN".
- All of it respects Big moments, Screen shake and game speed.

## 0.0.89
- **Levelling is cheaper than spreading wide.** The Cage's chip markup now counts different *kinds* of chip you own (+$1 per 3 kinds). Stacking a chip on its twin never adds to it.
- **Night 4's Enforcer is the real wall.** On Act I's last night, the Floor and High Roller tables ask a little less (x0.85, x1.2) and the Enforcer a little more (x2.0).
- **Selling a levelled chip is worth more:** +$1 per level above the first, up to +$6, on top of half its price.
- **Interest:** what the game called "Comps" (+$1 per $5 you hold when a table clears, up to +$5) is now called **Interest** on the payout, so saving up is a visible choice.

## 0.0.88
- **No more "The Gilded Ace" splash while the game loads.** The web page now shows the ROULETTER loading card while the game downloads. It's drawn at a phone's upright shape and size, so when the game starts its own card takes over in the same spot, with no visible switch.
- The page behind it uses the loading card's dark gradient, so the edges blend on any screen shape.

## 0.0.87
- **Act I is harder again.** With no felt limit and nothing locked, a run that just bought everything was winning far too often. Two changes, tuned with the sim:
  - **Wide builds cost more.** Every chip costs +$1 for each 3 permanent chips you own (was 5), and the Cage adds +$2 a night (was $1). Levelling a few chips that work together is the cheap way to grow.
  - **Steeper payments.** Each night's first table now asks 8 / 20 / 55 / 150 (was 8 / 17 / 38 / 82), and Act II doubles from there to 2,400 (the Owner asks about 4,700). Night 1 is as gentle as before.
  - The Mini Wheel's payments go from x1.2 to x1.3; it was the easiest wheel.
- In the sim, the simple "buy and place whatever it can" bot now wins Act I 12-22% of the time per wheel (it was 28-58%).

## 0.0.86
- **A Difficulty panel on the wheel screen.** Picking your marker grade is no longer a small button at the bottom. It's a panel of its own under the wheel's details, always on show:
  - a ladder of all nine grades, coloured from green (House Marker) through gold to red (Vance's Own Marker). Your grade is framed; grades you haven't earned yet are dark with a lock;
  - click a grade or use the arrows to pick it;
  - the grade's name in its colour, the marker's size, what this grade adds and the twists from earlier grades, plus which win opens the next grade.
  - Challenges and the Weekly show the grade they fix.
- The wheel's stats take one line less, so they fit their panel.
- **Pawn Shop wheels look like their wheels.** Each locked wheel is a small copy of the real thing, with its own pocket count and colours (the Mini's 13, the Carousel's four-colour eighths, the Zero Wheel's three zeros), instead of a plain ball.
- Fixed: a rare item's sparkle could reach for a Cage token that had just been redrawn.

## 0.0.85
- **Nothing in the Cage is locked any more.** Every chip, felt upgrade, House Rule and ball can turn up from your very first run.
  - The early nights lean toward the plainer ones; the stranger chips turn up more as the run goes on (each item has a *tier*, and higher tiers are rarer on nights 1-2).
  - Markers you've already spent stay spent; everything you'd bought is simply joined by everything else.
- **A Pawn Shop that fits on one screen**, with three tabs:
  - **UNLOCKS:** two chains, Wheels and Extras (call bets, the Fence, the starting kits). In landscape they run left to right; in portrait, top to bottom. Names are no longer cut short.
  - **STYLES (new):** cosmetics bought with Markers.
    - *Table cloths* re-cover every felt: Midnight, Oxblood, Emerald Club, Smoke, Royal and Tan Suede, each with its own colour, printed lines and weave.
    - *Wheel finishes* re-wood every wheel: Walnut, Ebony, Rosewood, Gilded and Chrome.
    - Click a tile to buy it, click again to wear it; "House" puts each table's own look back. A preview shows the felt and wheel together. Pocket colours never change.
  - **GOALS:** as before.
- **Rare and legendary items look the part.**
  - Every rare and legendary token carries a **RARE** or **LEGENDARY** ribbon.
  - **Rare:** a double cyan frame with corner gems, a cyan glow and a shine that sweeps across.
  - **Legendary:** a breathing gold halo, slowly turning light rays behind the icon, filigree corners, a sparkle with a trail and twinkling stars.
  - A new rare or legendary item on the Cage counter arrives with a burst of sparkles, and a legendary one with a chime.
  - Their cards show a RARE or LEGENDARY badge in the header. A legendary card's frame shimmers.

## 0.0.84
- **Large text now covers the in-play cards.** With Text size on LARGE, the cards that pop up when you hover or tap something use 16px text on a wider card. That covers chips, stacked squares, House Rules, vouchers, upgrades, balls and Cage stock.
  - On a phone held upright, the card is centred and sits above or below your finger, whichever has room.
  - A crowded square still fits on screen. The fine print goes first, then the odds lines; every chip's name, level and summary always stay.
- The table HUD, felt labels and one-line hints keep their size.

## 0.0.83
- **Large text for reading.** A new first option, **Text size: NORMAL / LARGE**, doubles the reading text to 16px, the next size the pixel font stays crisp at. Phones start on LARGE; desktops on NORMAL. Either can switch it any time.
  - **Story:** the dialogue box grows taller, and a long line shows a page at a time ("more >").
  - **Options:** taller rows and a bigger explanation panel. The list scrolls when it runs out of room. Tapping an option also shows what it does, since phones can't hover.
  - **Casebook:** the Story and How to Play lists, and the page you're reading, use the large text. Long pages scroll.
  - The table, felt and Cage keep their sizes, so play layouts don't change.
- "Colour-blind marks" is now "Colour-blind aid".

## 0.0.82
- **No more felt limit.** Put as many different permanent chips on the felt as you like. The 6-chip cap (7 in Act II) is gone, along with the "felt is full" refusals and the FELT n/6 counter on the rack. Stacking a chip on its twin still levels it.
- The free pick offers any chip again, not just ones you own.
- **The Wide Felt voucher is retired**, since there are no slots left to widen. Older saves holding it load without it.
- Chips still cost more the more you own, and the Cage still gets dearer each night.

## 0.0.81
- **The novel wheels get their own colours.** European, French and American stay classic red and black. The others lay their colours round the wheel in their own patterns:

  | Wheel | Colours | Pattern |
  | --- | --- | --- |
  | Mini | red, black, gold | thirds (three arcs of 4) |
  | Twin Ball | red, black, blue | one after another round the wheel |
  | Crooked | red, black | quarters |
  | Carousel | red, black, blue, gold | eighths |
  | Cheater's Wheel | red, black | pairs |

- **A colour box for every colour**, paying fair odds. For example, the Carousel's RED covers 9 numbers and pays 3:1, and the Twin Ball's BLUE pays 2:1. Box chips (Hedge, Amplifier and the even-money chips) can go on any of them.
- **Colour chips mean their colour.** Black Cat, Black Tie, Ace of Spades and Black Lacquer only count black, so a blue or gold number isn't "black". True Colours counts any single colour. Colour Coded pays on any colour box.
- **The Mini is a true grid:** three 2:1 rows of 4, and four dozens of 3, one under each grid column (paying 3:1). Old saves load fine.
- **Every table has its own cloth and trim.** The printed lines are the wheel's trim (gold, silver, brass or copper). The zero and outside boxes carry a clean woven pattern: French pinstripe, American diamonds, Mini dots, Twin double pinstripe, Crooked checks, Carousel art-deco fans, Cheater's chevrons. European stays plain.
- Colour box labels read in their colour; the wheel, history and score discs show blue and gold pockets.

## 0.0.80
- **A clean, pristine felt.**
  - The dithered "nap" that made the cloth look grubby is gone, and so are the faint dots on every line crossing. Split and corner spots still light up when you hover or can place there.
  - Each square is one clean colour, with a faint sheen along its top edge and a soft shade along its bottom.
  - The felt's printed lines are crisp gold, matching the rest of the game's trim.
- **One house card style.** The loading card, the Cage's windows, the item cards and the pick-one panels now share the same look: a rounded dark plaque with a soft glow, a frame in its colour, a fine inner rule and a suit pip in each corner.
  - **Cage windows** drop the wooden frame, brass bars and striped velvet. Each is a card in its vendor's colour, with a lamp glow, the vendor's name and how they take payment, and a clean felt counter for the stock. The Ballmaker's window is cyan.
  - **Item cards** get a tinted header band behind the icon, name and facts, and a framed icon tile.
  - The Cage's description panel, the free-chip offer and the table's pick panels use the same card.

## 0.0.79
- **No more opening title card.** The game opens straight on the home screen's live table, behind a ROULETTER loading card that lifts away. (The old street-and-neon card now only draws the web build's boot splash.)
- **A new loading card**, shown between screens, in the same night room as the home screen:
  - the bar's out-of-focus lights drift behind it, with a soft vignette;
  - the card is a rounded, gold-framed plaque with a faint glow and a pip in each corner;
  - it shows the neon title, the subtitle, a gold rule and the rotating tip;
  - a little red-and-black wheel spins with a ball running round it while the screen swaps.
  - Enforcer cards still slide the portrait in under a spotlight, with the red sweep. On a narrow (portrait) screen the portrait sits above the card.

## 0.0.78
- **A chip's "Pays on N of 37" counts only the pockets where that chip itself pays.**
  - It used to count every pocket where the felt did better with the chip than without it, which included what other chips did because it was there. A level 2 Permanent on 25-36 read "24 of 37" because an Ivory Tower pays half your tallest chip's odds whenever any bet wins.
  - Now a pocket counts when the chip itself acts: its own win, bonus, cash or multiplier, or when it grows or moves.
  - Effects that go through other chips count for those chips: Ivory Tower counts its own pockets, and a Relay's half-pays count for the chips it pays through.
  - The Cage's "pays on" preview for a chip you haven't bought uses the same rule.
- **Faster hovers:** every chip on the felt now reads the same single pass over the wheel, instead of one extra pass per chip.

## 0.0.77
- **Scaling that keeps going.** Act I is unchanged (a good Act I still scores a couple of thousand in all). From there payments keep doubling every night through Act II: 165, 330, 660 and 1,320 for each night's first table, and the Owner asks about 2,600. Endless mode keeps doubling too.
- **Levels compound on the chips that multiply.**
  - Kingmaker is x1.5 per level (level 4 is x5.1). Ace of Spades is x2, then x1.75 per level. Column Crown is x1.25 per level.
  - Crescendo, Block Party and True Colours apply their bonus once per level.
  - A build that levels its multipliers snowballs; a pile of unrelated chips doesn't.
- **What that means** (`tools/team_check.gd`, six chips with a small bet, Take per spin):
  - random sets: 32 at level 3, 93 at level 5, 270 at level 7;
  - teams that play off each other: 50–67 at level 3, 200–770 at level 5, 570–3,800 at level 7;
  - everything piled on one number under a Spotlight: about 250,000 average at level 7, from rare million-size hits.
  - The Owner's table needs about 370 a spin, so late Act II is for builds that work together.
- **Big numbers read well.** Takes and payments show as 12,400, 45.3K, 1.25M and 2.1B on the meter, the spin counter, the pills, the felt and the tallies.
- **Balance sim:** the greedy bot is unchanged in Act I (2–13%) and no longer finishes Act II (it never builds anything that compounds).

## 0.0.76
- **No more named combos.** The x2 combo bonuses, their banners, the COMBOS list and the Cage's "completes a combo" hints are gone. Synergy now comes from what the chips themselves do to each other.
- **Five new chips that read the rest of your felt.**
  - **Spotlight:** when it hits, the other chips on its square pay half their odds again. Pile your best chips under it.
  - **Crescendo:** +10% Take for each kind of your chips that scored this spin (per level). Builds where many chips fire together swell.
  - **Block Party:** +20% Take for each of your chips within 2 wheel pockets of the ball. Cluster a sector of the wheel.
  - **True Colours:** x1.5 Take while all your number chips sit on one colour (needs two or more).
  - **Amplifier:** goes on an outside box; your other box chips pay their bonuses and cash double.
- **Synergy check** (new `tools/team_check.gd`). Six chips at level 3, with a small red-and-dozen bet:
  - random sets average 32 Take a spin;
  - a box band reaches 54, a wheel block 50, an all-red True Colours build 67;
  - piling chips on one number under a Spotlight averages 178, but only lands about 1 spin in 37.
- **Sim:** the smart bot now judges chips by the expected Take they'd add on their best square.

## 0.0.75
- **Trade and Refine are gone from the Cage.** The Cashier sells chips and felt work. Chips already refined in a saved run keep their path.
- **The spin breakdown now adds up, step by step.**
  - The count used to sort a spin's steps (all wins, then multipliers, then losses), so the running total didn't match how the spin was scored, and some steps never appeared at all: Insurance, the Bomb Ball's doubled losses, a split ball's share, and a Twin Ball's "charged once" refund.
  - It now replays the spin exactly as it was scored. Wins and bonuses add, each multiplier multiplies what's been built so far, losses come off at the end, refunds give some back, a Twin Ball's second ball builds on its own, and a split ball's share and extra pockets act on the finished Take.
  - Each pill now shows the chip that earned it, by its own icon, even when several chips share a square. Betting chips show as bets, and the ball as itself.
  - A new test replays over 5,000 random spins (every chip, rule, upgrade and ball, five wheels) and checks the breakdown always equals the Take.
- **Every chip's description is checked against what it does.** A new test spins each of the 62 chips and confirms its description: what triggers it, how much it pays, whom it grows. All 62 match.

## 0.0.74
- **Builds need synergy to reach the late nights.** Buying more chips no longer scales on its own; chips that work together do.
  - **Felt slots.** The felt holds 6 different permanent chips (7 from Act II, +1 with the Dealer's new **Wide Felt** voucher). Stacking a chip on its twin levels it up and never takes a slot.
    - A full felt only takes chips you already own. The Cage says so, and its rack shows FELT n/6.
    - A chip stuck in your rack can be sold in SELL mode.
    - The free pick only offers chips you own once your felt is full.
  - **Combos multiply the spin.** When every part of a combo acts on a spin, that spin's Take is **x2**.
    - +0.15 for every level the combo's chips have grown, up to x3.5.
    - Two combos firing together multiply together.
    - Cash Cow multiplies the spin's cash instead.
    - Odds, previews and the count all include combos.
    - The COMBOS card at the table shows each active combo's multiplier.
  - **21 combos, and every chip belongs to at least one.** New: Black Magic, Seeing Red, By the Numbers, Sector Play, The Block, Cash Cow, Inside Job, Outside Money, Silver Lining, Royal Flush, Looking Glass, Clockwork, Fuse Box, High Column and Ivory Keep.
  - Combos now detect what acted from the spin's own events, instead of by searching its log text, so they fire reliably.
- **No more choosing your table.** The Back Room / Long Table pick before the High Roller is gone. Every table has its fixed number of balls; only purchases (favours, vouchers, chips and rules) add more.
- **Payments rebalanced:** Act I 8, 17, 38, 82; Act II 105, 140, 185, 240.
- **Balance sim** (wins, Act I / Act II): a greedy bot that buys whatever it can afford 4–23% / 0–6%; a bot that builds for combos 9–40% / 2–26%. About half to two-thirds of runs reach night 3 with either bot. The European wheel is the friendliest; American and Twin Ball are the hardest.
- The sim has a new `bot=smart` mode for testing synergy builds.

## 0.0.73
- **Slower, steadier progression.** Every chip is permanent, so the old pace let you blanket the felt by the middle of a run. Now chips are scarcer, and a wide spread costs more than a tall one.
  - **One free pick a night.** The house slips you a chip (pick 1 of 3) only at each night's first table, not at every table.
  - **The Cage gets dearer.** Everything sold for cash costs +$1 a night after the first ($6 on night 1 is $9 on night 4).
  - **Spreading out costs more.** Chips cost +$1 for every 5 permanent chips you own. Levelling a chip you already have (stack it on its twin) is now the cheaper way to grow.
  - The Cage's description and the item card show the list price and the markup.
  - **Payments rebalanced to match.** The climb between nights is gentler, so the early nights last longer and late payments are lower. Act I: 9, 22, 56, 135 (was 9, 32, 112, 310). Act II: 170, 235, 310, 400 (was 380, 520, 690, 895).
  - **Balance sim (300 runs a wheel):** Act I wins 20–37% (was 25–47%); Act II wins 12–24%.

## 0.0.72
- **Every chip's description checked against what it really does.** No chip's behaviour changed; only the words.
  - **Last Digit:** "Another number ending in its digit hits: +4 Take." (On 17: 7 or 27 pays.)
  - **Collector:** counts your chips on numbers in its dozen *or* column.
  - **Porch Light:** "Ball lands next to it on the wheel: pays half its odds."
  - **Four-Leaf Clover:** "within 3 pockets of it on the wheel."
  - **Jackpot Jar:** grows a level each miss; a hit pays at that level, then resets.
  - **Ivory Tower:** any bet winning makes your highest-level chip pay half too.
  - **Tall Stack:** pays every spin.
  - **Tip Jar:** its $5 cap rises with its level.
  - **Croupier, Mint, Bridge and Fuse** now say they scale with their level (they always did).

## 0.0.71
- **Stacked squares show a short line per chip.**
  - Hovering a square with several of your chips opens a compact list: each chip's name, its level (with stacked copies, refine or flaw), and its one-line summary.
  - The odds and fine print are left out, so even a crowded square fits.
  - A single chip on a square still gets its full card.
  - A frozen chip, or chips placed this turn, get a note at the bottom.

## 0.0.70
- **A busy felt is smooth again.** Hovering a square on a felt full of chips used to stall the game for up to a third of a second each time.
  - Working out where a chip pays now happens a few pockets per frame, in the background. The card opens at once and its odds fill in a moment later ("Working out how often it pays...").
  - Every chip on the felt now compares against one shared spin of each pocket, which halves the work per chip.
  - Placing a bet used to spin the whole wheel three times over (odds, Take/spin, the "could clear" rings). It now does it once and shares the result.
  - The felt's shimmer (glowing spots, new chips, rings, legendary chips) redraws about 20 times a second instead of every frame.
  - With about 80 chips, a hover no longer stalls a frame, and a bet's refresh is about a third of what it was.
- **A stacked square's card shows every chip in full.** Each chip on the square gets the same section the top one does: its level and facts, what it does, its refine or flaw, how often it pays, where it goes, and its fine print. If a crowded square won't fit on screen, only the fine print is trimmed.
- **Fixed:** previews weren't counting the ball you're about to throw. A Gold Ball or an engraving now shows in the hover numbers.

## 0.0.69
- **The throw.** A flash of light runs round the rim when the ball is thrown. You hear it tick over every fret, fast and bright, then slower and lower as it runs out of pace (the old canned spin sound is gone). It clatters as it bounces into the pockets, with a tap on phones for each bounce. It leaves a trail in its own colours: gold sparkles, a comet's blue streak, glass glints, a ghost's wisps, embers off the Firework and the Bomb.
- **Edge of the pocket.** On a near miss, or on a throw that pays the table, the ball stops on the fret just short of its pocket, trembles, and tips in. The result is decided before the throw; this is only how it's shown.
- **The decisive throw leans in.** When a throw is about to pay the table off, for its last moments:
  - the wheel grows towards you and the room dims around it;
  - time slows and the band drops away under a heartbeat;
  - the screen's edge glows gold.
  - Everything comes back when it lands.
- **The landing.** Rays burst from the winning pocket, a spotlight sweeps from the wheel onto its square, and the table gives a small thump.
- **Chips that move.**
  - Each chip you add to a pile clinks a little higher.
  - Winning squares get the payout chips dropped onto them.
  - Losing bets are swept off by the magic rake, which glides across the felt and drags them back to the wheel.
  - Chips that grow get a ring of sparks.
- **The count.** The spin's Take rolls up like a casino counter, slowing for the last digits.
  - The payment meter pours like liquid gold, with light drifting through it and a lapping edge.
  - Past the payment, the spare Take spills into a little jar at the meter's end.
  - The cage bell rings when it's paid.
- **Streaks.**
  - Scoring throws in a row show STREAK x2, x3..., light a flame on the meter that grows with every hit, push the coins higher and warm the room's colours.
  - A cold run cools the room, and the hit that ends it gets BACK IN IT! and a bigger burst.
  - On the last ball, the screen's edge breathes and Rosa watches from the corner, fingers crossed.
- **Sound.** Coins are layered by the size of the win, from one tink to a cascade. A crowd of synthesised voices goes "ooh" at a near miss, cheers a big win and groans at a bust.
- **The Cage.** Bought items jump to where they're going (rack, felt, rules or bag) with the till drawer's slide. Stock you can afford bobs gently. A new ball rolls into your bag.
- **Comfort.** A new **Big moments: Full / Reduced** option. Reduced keeps the count and the sounds but drops the lean, the dimming, the slow motion, the streak tints and the last-ball edge. The lean also needs Screen shake on, and the Fastest speed skips it and the teeter.
- **Checks.** New tests for streaks and the decisive-throw check. The screenshot run now stages a decisive throw (LEAN), checks the rake swept the losers (RAKE SWEEP) and that the rolling counter ends on the spin's real Take (COUNT MATCH), and shows the streak flame and spare-Take jar.

## 0.0.68
- **The Ball Bag.** You now own the balls you throw: a bag of six, all plain Ivory at the start.
  - Each table the bag is shuffled, and one ball is thrown per spin.
  - The BALLS row under the wheel shows every ball still to come, in its own look; the next one has a breathing ring. Tap or hover the row for the next ball's card and what follows.
  - The wheel, the felt, the payouts and the odds of every pocket are untouched: every ball lands with a fair roll. Balls only change what a throw pays, or how many pockets it lights.
- **Multi balls light several pockets in one throw.**
  - Each extra pocket scores the whole felt again, at the share on the card, and the Take is the sum. Stakes are only charged once.
  - On the wheel, extra balls split off and roll into their pockets. On the felt, every pocket a ball lit gets a numbered ring (1 is where it landed).
  - The balls: Twin Balls, Triplets, Scatter, Bouncing, Rubber, Comet, Ripple, Cue, Mirror, Prism, Chain, Popcorn, Firework, Bomb and Ghost.
- **Payout balls:** Gold (x1.5); Glass (x3, shatters after 3 hits into Ivory and pays $5 for the shards, with a cracks counter on its card); Avalanche (+25% per throw already made at the table); Piggy (each miss saves $2 inside it, the next hit pays it out); Lucky (+$2 a throw); Thief (slips past the Enforcer's twist).
- **Engravings**, one per ball: Engraved Number, Lucky Seven, Red and Black Lacquer, Chalk Mark, Rabbit's Foot, Horseshoe, House Crest, Kissed for Luck, Oiled, Split Seam and Weighted. Each has its own mark on the ball.
- **The Ballmaker**, a new Cage window.
  - He works the Cage after every night's Floor table, from night 2.
  - He sells 1 ball and 2 engravings. Buy one and your bag opens: pick the ball it replaces, or JOIN to add it (up to 8).
  - His card shows what a throw of the ball averages with your last layout.
  - Rosa and the Ballmaker introduce the bag the first time.
- **Enforcers and your bag.**
  - **The Juggler** (new) hides your bag's order and reshuffles it every throw; extra pockets score half.
  - **The Collector** (new) holds your two fanciest balls as a deposit; they throw as Ivory at his table.
  - **The Inspector** now also checks your fanciest ball.
  - Weighted balls can't be touched.
- **Elsewhere.**
  - New portraits for the Ballmaker (with a jeweller's loupe), the Juggler and the Collector.
  - A BALLS section in the Casebook collection, and a BALLS lane in the Pawn Shop for the rarer balls.
  - The bag shows in the Cage's House Rules panel.
  - Balls appear in the run summary's top scorers.
- **Saves.** Saves are version 4. Older runs pick up with a bag of six Ivory balls.

## 0.0.67
- **A magic rake on the home table.** The croupier is gone. The rake works by itself, glowing faintly gold with a twinkle at the end of its handle, and leaves a trail of sparkles as it moves. It floats beside the wheel, drifts down to the losers' lane, sweeps them in and floats back. It still never touches the winning stack.
- **The number is back over the wheel.** The box floats over the centre of the wheel again, with no line, and the winning pocket still glows gold so you can see which one it means.

## 0.0.66
- **You can see the home table's number is right.** The pockets on that wheel are only a couple of pixels wide, so the ball's pocket was impossible to read.
  - The winning pocket now lights up gold on the wheel.
  - The number hangs on a thin gold line straight down to the ball, to one side, clear of the croupier.
  - The ball is a touch bigger, with a dark outline.
  - The screenshot run still checks 40 rounds and confirms the pocket under the ball is the number shown.
- **A real croupier holds the rake.** They stand just behind the far rail beside the wheel, facing you: green visor, white shirt, red bow tie, black jacket. Their arm reaches out and their hand holds the stick.
  - The rake rests by their side, reaches down the table and rakes the losing chips back towards them.
- **The rake never goes through the winner.** The losing stacks now sit together in one column the winner isn't in, and the rake sweeps only that lane. The winner is left alone and gets paid.

## 0.0.65
- **The felt is a cloth shape now.**
  - The brown wooden frame behind it is gone, including the brown that filled the empty corners under the zero and beside the 2:1 column. The room shows through, and a soft shadow sits under the cloth.
  - Its outside corners are smoothly rounded, with crisp pixel steps: the zero end, the 2:1 column, and the ends of the dozen and even-money strips. Inner corners stay square.
  - The corners are found automatically, so this works on every wheel (one, two or three zeros, the Mini wheel, call bets), held sideways or upright, at the table and in the Cage.

## 0.0.64
- **The felt can't be locked by leftover state any more.**
  - **Rosa's tutorial** now belongs to the run it started on. A guided run that was quit or abandoned can no longer gate another run's bets. It's put away when you continue, abandon, finish a run or start the flow again.
  - **A stale rack selection** (one pointing past the end of an empty rack) is dropped on your next click, and the click places your bet instead of doing nothing.
- **When the felt says no, it says why.** Every refused bet or placement floats its reason over the square you clicked ("Wait for the ball to land", "Rosa: tap RED", "Your stack is empty", "Tight Felt: 6 spots at most"...). The status line holds it for a moment, so hovering can't wipe it straight away.
- The screenshot run now plants both stale states on a live table and checks a real mouse click still places a bet ("STALE STATE").

## 0.0.63
- **The home table's number now matches the ball.**
  - **The cause:** the landing pocket was worked out with integer maths on an angle (`posmod` instead of `fposmod`), so the marker could name a different pocket from the one the ball sat in.
  - **Fixed and smoother:** the ball is now placed relative to the wheel. It slows against the pockets to a stop as it drops in, so it can't lurch or drift into a neighbour. It settles within its own pocket, and the number appears only once it has.
  - **Checked:** the screenshot run tests 40 rounds and confirms the pocket under the ball is always the number shown.
- **One lamp over the table:** a single, larger green-glass lamp, hung high, with one broad cone of light over the wheel and the felt.
- **The room comes alive, behind every screen:**
  - the out-of-focus lights drift and breathe;
  - now and then someone walks past in the background, sometimes in a hat or carrying a tray;
  - smoke curls up from below;
  - a far table's lights flare when someone over there wins;
  - brass catches the light.

  It's lively on the home screen and calmer behind the table and the Cage, so it never competes with the felt.
- **New option, Background motion:** On, Calm (calm everywhere) or Off (holds the room still).

## 0.0.62
- **The Cage no longer locks the felt after you buy a felt upgrade.** A bought upgrade waits for you to lay it, and until now every click on the felt tried to lay it instead.
  - Chips in your rack couldn't be placed, and clicking anywhere else did nothing, with no explanation.
  - Now a rack chip you're holding still goes down where it can (its spots light up). Clicking anywhere else says "Your Fat Box is waiting: click a glowing spot to lay it", and NEXT TABLE explains why it won't go yet.
- **No more permanent lock:** an upgrade with no room left on the felt can't be bought any more. Before, buying one left it with nowhere to go, and the Cage could never be left.

## 0.0.61
- **NEXT TABLE lights up when you're done in the Cage.** Once every chip is placed and there's nothing left you can afford (no item, reroll or bigger stack), it becomes a lit marquee and the hint says "All set".
- **Oro's Coin is worth winning.** It used to add a flat +10 when a zero hit, less than any $5 chip sitting on the zero (35 per level). Now a zero adds +10 and then doubles the whole spin, so a chip on 0 pays (35 + 10) x2 = 90.
- **Undo works on your first bet.** Placing a bet refreshed the screen before the bet was recorded, so Undo stayed greyed out until a second bet.
- **The tutorial can't get stuck.** If you took the RED bet off before the first spin, you couldn't put it back. Now RED can go back on, and Rosa's step returns to "bet on RED" until it does.
- The screenshot run now checks that the felt still takes a bet after viewing a House Rule (mouse and touch), that Undo works after the first bet, and that NEXT TABLE lights up only when you're done.

## 0.0.60
- **Meet Rosa.** Dolores the cigarette girl is gone. Your guide is now **Rosa Marchetti, the night-shift croupier** who runs your table: green visor, black waistcoat, a sleek dark bob, and a tiny casino chip for an earring. Every one of her lines is rewritten in her voice (dry, warm, and it's her felt). The tutorial teaches the same steps, and old saves keep working.
- **Every portrait is redrawn.** Characters are now half-body busts on a 48x48 grid with proper pixel-art shading: a key light from the top left, a warm rim light, three tones per material, a dark outline, and expressions (warm, sly, stern, bored, grin) that set each face's brows and mouth.
  - Hair now has real styles, including bouffants that sit behind the head.
  - Fedoras, caps and a top hat, lapels, waistcoats, ties and bow ties, pearls, chains, badges, shades, glasses, and cigar smoke that drifts.
- **The three wheel Enforcers have their own faces at last:**
  - **The Twins:** two faces, one fair and one dark, sharing a frame;
  - **The Mechanic:** a red cap, a grease smudge and a wrench;
  - **The Ringmaster:** a top hat, a red coat with gold braid, and a moustache.
- A test now checks that every speaker and Enforcer has a portrait of their own.

## 0.0.59
- **The home table moves smoothly.**
  - **The wheel:** its angle carries on from round to round, so it never jumps when a new spin starts. Each push eases in, then slows to a drift.
  - **The ball:** it slows steadily round the rim, always the same way, then spirals in. It lands in whichever pocket it comes down in (no more steering or reversing to a pre-picked number), settles with three shrinking hops and rides the wheel. Between rounds it fades out as the croupier picks it up, and fades back in at the rim, instead of teleporting.
  - **The croupier's rake:** it now rests by their side, clear of the wheel. It reaches in at the near end, sweeps the losing stacks to the wheel and lifts back out on one continuous path. The winner is paid once the rake is clear.
- **Falling chips are back on the home screen.** Casino chips tumble down over the table (never over the menu), flipping as they fall, with their faces and a soft shadow.
- **Footer fix:** the phone tip on the web build wraps into two lines and no longer runs into the version number.
- **Rounded corners everywhere:** buttons, info cards, dialogue boxes, panels, tokens, plaques, the tray and its bays, the spin result and its pills, the ticket and the Cage windows. The corners are crisp pixel steps, not blurred. The felt's grid stays square.
- The screenshot run now checks that the home ball and rake never jump between frames, and that the footer never overlaps.

## 0.0.58
- **The live table fills the whole screen.** It now sits behind the game frame and stretches edge to edge on any window or phone, with no borders top and bottom.
  - It's framed to the layout: right of the menu in landscape, centred in the top half on a phone held upright.
  - It's drawn at the game's own pixel size, twice the detail of before. The wheel shows brass frets between the pockets and brass rims, a chrome turret whose four arms turn and catch the light, and a ball with its own shadow.
- **A new home screen, floating over the table.** There are no boxes any more:
  - the ROULETTER neon floats top-left;
  - a slim text menu runs down the left (a chip and a gold underline slide in on hover);
  - a small brass Markers plaque sits top-right (click it for the Pawn Shop);
  - NEW RUN and CONTINUE are the only lit marquees, with the run you left as a ticket stub beside them.

  A soft shade keeps the text readable. On a phone the menu sits on a dark floor under the table.
- **A new backdrop for every other screen:** the same room, out of focus. A deep night (ink blue fading to burgundy), soft lights from the other tables and the bar, two lamp glows that breathe, smoke catching the light. The damask wallpaper and wooden wainscot are gone.
- **No more brown wood.** Plaques (the night label, take meter, Cage header), the table's tray and the Cage's window frames are now dark lacquer and leather with brass trim.

## 0.0.57
- **A live table behind the home screen.** A roulette table seen over the croupier's shoulder, in chunky pixel 3D, now plays behind the menu.
  - The wheel spins at the far end and the ball rattles round and drops into a pocket. Its number pops up over the wheel and the winning square glows.
  - The croupier's rake sweeps the losing stacks away, and a payout piles onto the winner.
  - Green-glass pendant lamps light the felt, the rest of the casino glows out of focus behind, under a flickering "GILDED ACE" sign, and the camera drifts slowly.
  - It's drawn at 320x180 and shown at 2x, so it stays crisp pixel art. On a phone held upright it plays across the top with the menu under it.
- **Calmer buttons.** Only NEW RUN and CONTINUE keep the marquee lights. Every other button is now:
  - a warm lacquer face with a brass trim that turns gold on hover, with a small notch;
  - a soft dip when pressed.

  They redraw only when touched, which also saves battery on phones.
- **The home menu** sits on a pane of smoked glass, with the other options in a tidy two-column list.
- **Cosier all round:**
  - the wallpaper's lamps breathe slowly and smoke motes catch their light;
  - a soft vignette frames every screen;
  - info cards and dialogue have a fine framed border;
  - screens now change with a quick warm dip instead of a hard cut (skipped at the Fastest speed).

## 0.0.56
- **Haptics on iPhone too.** iPhones have no vibrate API for web pages, but Safari (iOS 18+) gives a haptic tick when a switch toggle flips, so the game flips a hidden one: one tick for a small buzz, two or three for big wins and jackpots. Android still vibrates as before.
- **More buzzes:** a tick when you press SPIN and a buzz when the ball drops, on top of wins and placing chips. Options > Vibration still turns them all off.
- **Touch cards checked with a real finger tap:** the screenshot run now taps a House Rule through the phone's touch input. It checks that the card opens, stays open after the finger lifts, and closes on the next tap.
- The phone checklist (docs/phone_test.md) covers iPhone haptics and tap-to-open cards.

## 0.0.55
- **The table is rebuilt around the felt.** The felt grows to fill the space beside the wheel, about twice its old size, and chips on it grow with the squares (pictures show at double size on big squares).
  - **The text log is gone.** A spin's result now covers the tray while it counts: the pocket as a ball, the Take in big gold numbers, "x3 HITS", and an icon pill for every bet and chip that paid. It fades back to the tray a few seconds later, or as soon as you bet again.
  - **A wooden tray under the felt** has three bays: bet chips with your stack and Undo/Clear, the rack (which glows while chips wait to be placed), and House Rules and vouchers as icons. "COMBOS n" next to the rules lists your combos when you hover it.
  - **The Enforcer or the table's condition and side job** is now one strip over the felt: the boss's portrait, name and twist. Hover it for the full text.
  - **Under the wheel:** balls, SPIN, the odds and the last numbers (two rows).
  - The free-chip pick now covers only the tray, so the whole felt stays visible for its previews.
  - Tap-to-zoom switches itself off now that the felt already fills the screen.
  - Pressing SPIN closes any open info card.
- **The Cage is rebuilt the same way.** The vendor counter runs across the top with reroll, Bigger Stack and your House Rules beside it. A one-line strip under it names what you're looking at, with BUY. The felt fills the full width below, with chip modes, the rack and hints in one strip at the bottom.
  - NEXT TABLE and what the next table needs sit in the top bar.
  - Bonus picks, refines and vendor events open as a panel over the counter.
- Both screens use the same layout on a phone held upright: the felt stands up in the middle, with the tray (table) or modes and rack (Cage) under it.

## 0.0.54
- **On a phone, a tapped info card stays open** until your next press anywhere. Lifting your finger used to close it before you could read it.
  - With a mouse, nothing changes: cards still close when you move off.
  - Moving a real mouse again switches straight back to hover behaviour, so touch laptops work either way.

## 0.0.53
- **Every chip on a crowded square shows.** Several chips on one number shrink a little and fan out so each one's face stays visible (up to three, counting a bet). Any more turn the last slot into a dark "+N" token.
- **Hovering a square lists every chip on it,** not just one: the first in full, then a row for each of the others with its icon, name, level and what it does. This works on the table and in the Cage.
- An item's level number is drawn after all the chips, so the next chip never covers it.

## 0.0.52
- **Every item on the felt has its own face.** Each chip kind shows a small picture of its own (a snowflake for Snowball, a U magnet, a key, a ticket...) on a dark inlay, in its own colour.
  - Item chips have gold edge spots; bet chips keep cream ones, so a Snowball no longer looks like a 1 chip.
  - Chips on the felt are a size bigger, and an item's level sits on its rim instead of covering the picture.
  - Twelve newer chips that fell back to bet-chip cream now have colours of their own.
- **Felt upgrades get a badge:** each upgrade's own picture in the corner of its square, and a strip colour no other upgrade shares.
- **Pattern chips go on numbers they watch.** Odd Fellow, Even Keel, Low Roller, Penthouse, Prime Time, Square Deal, Teen Idol, Fibonacci, Nickel and Seventh Heaven only go on numbers in their own set (e.g. Seventh Heaven on 7, 17 or 27), and only those light up while you hold one.
  - On its own number a pattern chip now pays both ways: the straight bet and its bonus.
  - On a wheel with none of its numbers (Teen Idol on the Mini Wheel) it can still go anywhere.
  - Chips already on the felt from an older save stay where they are.
- **Info cards say a chip is also a bet:** "Its own number also pays as a straight bet of its level (35 to 1)." Watch chips (Dozen Watch, Pillar, Doorbell, Last Digit, Clover, Far Side) say their bonus fires on other numbers.

## 0.0.51
- **Every new wheel has its own Enforcer,** met on that wheel only, and always somewhere in Act I:
  - **The Twins** (Twin Ball): two balls drop, but only the better one counts for you.
  - **The Mechanic** (Crooked Wheel): the fat pockets move every 2 spins, not just every table.
  - **The Ringmaster** (Carousel): the hot arc runs backwards, 2 pockets a spin.
- **Three legendary capstones,** one for each combo family:
  - **Ivory Tower** (chip): whenever anything hits, your tallest chip scores half its pay too.
  - **Standing Ovation** (rule): an extra ball earns another ball, once a table.
  - **House Odds** (rule): with 3 or more box chips on the felt, outside boxes pay +1x.
- **The Cheater's Wheel is fairer:**
  - Payments are a touch smaller (they were 25% bigger).
  - It starts with an Even Stevens beside its Satin Gloves.
  - The bot's win rate is about 27% (it was 6%).
- Every wheel now sits in the same difficulty band for the bot: 21–41% in Act I.

## 0.0.50
- **Combos you can see.** Six named combos, groups of items that feed each other:
  - **Encore Chain:** Respin or Second Wind, plus Encore or Wind-Up.
  - **Skyscraper:** High Rise or Old Timers, plus a growing chip.
  - **Long Odds:** an Odds Maker, plus another box chip.
  - **Growth Engine:** chips that grow other chips, plus chips that grow.
  - **Crown Jewels:** a Conductor, plus a multiplier chip.
  - **House of Zero:** zero chips, plus zero rules.
- **How they show up:**
  - **At the table:** the combos your build has switched on are listed under your House Rules. Hover one to see what it's made of.
  - **When one fires:** when every part of a combo acts in the same spin, its name flashes up (e.g. **ENCORE CHAIN!**) with a sting and a buzz.
  - **In the Cage:** an item's card now says about how much Take a spin it adds to your build, and if it would complete a combo ("Completes the LONG ODDS combo").
  - **Run report:** counts how often each combo fired.

## 0.0.49
- **A guided first run.** A brand-new player's first run on the European wheel is walked through by Dolores, one action at a time. Only the spot she's talking about is lit; the rest of the felt dims.
  1. Put the Box Office on a column.
  2. Put the Magnet on a number.
  3. Bet on red.
  4. SPIN. The first ball is rigged to land on a red number in your Box Office's column, so you see a bet and a chip pay together.
  5. Keep playing the table.
  6. In the Cage, drag something off the counter to buy it.
  7. NEXT TABLE, and you're on your own.
- Every one of her lines has a **SKIP TUTORIAL** button.
- Casebook > How to Play > **Replay the guided first run** turns it back on.
- While it runs, the free chip and the usual first-time tips stay out of the way.

## 0.0.48
- **Phone polish:**
  - **Vibration:** a little buzz on hits, big wins, jackpots and placing chips. Most Androids support it; iPhones don't let web pages vibrate. You can turn it off in Options > Vibration.
  - **Bigger touch targets when upright:** fatter split and corner zones on the upright felt, bigger rack tokens, and no tap-to-zoom (the upright felt is already big).
  - **Long-press to inspect:** long-press an empty spot to see its odds, or a chip to see its card (phones have no hover).
  - **Faster odds:** Twin Ball's pay-off chance is about 10x faster (3ms instead of 37ms on desktop, so no stutter on phones). It's cached between updates, too.
  - **Fixed:** previews on the Crooked Wheel and the Carousel could show stale results after the fat pockets or the arc moved.
  - **Phone test checklist:** `docs/phone_test.md` lists what to check on a real iPhone or Android.

## 0.0.47
- **The run's arc, finished:** steady odds early, stacking in the middle, then spins and combos late.
  - **Early, better odds:** the **Odds Maker** chip sits on an outside box, and every bet there pays +0.25x per level, your betting chips included. At level 4, red pays 2 to 1.
  - **Mid game, stacking pays:**
    - **Keystone:** a hit pays +4 Take per chip stacked on it.
    - **Tall Stack:** +1 Take every spin per level of your tallest chip.
    - **High Rise** (House Rule): chips at level 5 or higher score x2. It stacks with Old Timers.
  - **Late game, spins and combos:**
    - **Night 4 now runs 7 balls,** like the tables upstairs, so Act I's last night gives you room to go after numbers.
    - **Extra balls,** anything past a table's usual count (respins and so on), show as gold balls under the wheel, with an EXTRA BALL banner.
    - **Encore** (House Rule): extra balls score x2.
    - **Second Wind** (House Rule): your first straight-up hit at each table earns a ball.
    - **Wind-Up:** grows a level every time you earn a respin.
    - **Combo chain:** Respin chips and Second Wind feed Encore, Wind-Up and Keystone, and High Rise doubles the big stacks.
- **Payments rebalanced** for night 3 (112) and night 4 (310) so overall difficulty stays where it was.

## 0.0.46
- **Portrait mode, part 2: every screen.** The home screen, wheel select, end of run, Pawn Shop, Casebook, Options, Credits and the title card all have upright layouts now:
  - **Home:** the wheel spins at the top, with the sign and buttons beneath.
  - **Wheel select:** the same layout you know, stacked: modes, the wheel between its arrows, the details, then DEAL ME IN.
  - **Pawn Shop:** narrower lanes with more room between rows, Feats on two lines each.
  - **Casebook:** the list on top and the detail panel underneath.
- Turning the phone mid-run re-lays out every screen on the spot.

## 0.0.45
- **Portrait mode, part 1: the table and the Cage.** Hold your phone upright and the game re-lays itself out. Rotate back and the landscape layout returns.
  - **The felt stands up** like a real table seen from the end: numbers run down in three roomy columns, with the outside boxes along the left. The squares are bigger than in landscape, which makes them easier to hit with a thumb.
  - **Table:**
    - the payment bar across the top;
    - the wheel beside BALLS, SPIN, your stack and the odds;
    - the felt with your bet chips, rack, rules and side job beside it;
    - the count underneath.
  - **Cage:**
    - the counter across the full width, then the description;
    - the felt with your modes and rack beside it;
    - NEXT TABLE at the bottom.
  - Drag-to-buy, dialogue, cards, banners, the free-chip pick and the pause menu all fit the upright screen.
  - **Other screens** (title, wheel select, Pawn Shop, Casebook...) still show the landscape layout, centred, until part 2.
- The web build and phones no longer lock to landscape.

## 0.0.44
- **New wheels that change how a spin works,** not just how many zeros there are:
  - **Twin Ball:**
    - Two balls drop every spin (the second one is gold), and a bet wins if either lands on it.
    - A lost stake is only charged once.
    - Both balls in one pocket is **TWIN!**: the spin's Take x3.
    - Four spins a table, with bigger payments.
  - **Crooked Wheel:**
    - Four pockets are three times as wide. You can see them on the wheel, and they're marked x3 on the felt.
    - They come in far more often, and their payouts follow the true odds, so every bet stays fair.
    - They move to new numbers at every table: chase them or stay put.
  - **Carousel:**
    - A gold arc of seven pockets glows on the wheel and steps round after every spin. A ball inside it doubles the spin.
    - The felt underlines the arc and, faintly, where it's going next.
    - Momentum is built in, and you start with a Kingmaker.
- **Fewer look-alikes:**
  - American and Triple Zero are merged into the **Zero Wheel** (0, 00 and 000, with a Sentinel, a Wildcard Zero and +$2).
  - Sunrise has given way to the Carousel.
  - Now every wheel in the selector plays differently.
- **Saves and Feats:**
  - Old saves, unlocks and Feats carry across.
  - New Feats: Seeing Double (Twin Ball), Bent Pins (Crooked), Carousel Rider.
- **Hit chances** account for crooked pockets and both balls.

## 0.0.43
- **Start steady, hunt numbers later.** A single number hits 1 spin in 37, so a lone number chip often went whole tables without scoring. The run now grows from safe bets into big ones on its own, without any gating by night:
  - **Four new box chips** sit on the outside boxes. They hit about half the time (or a third) but pay small:
    - **Even Stevens:** its box wins, +2 Take.
    - **Box Office:** its column or dozen wins, +3 Take.
    - **Coin Purse:** its box wins, +$1.
    - **Streak Rider:** its box wins, it grows a level (up to 8).
  - Box chips stack and level like any chip, but they can't keep up with later payments on their own. Number chips, stacking, respins and multipliers are where the big Take is.
  - **The opening pick** always includes one option for the outside boxes.
  - **Kits:** the European kit is now Box Office + Magnet, and the French kit trades its Hedge for Even Stevens.
  - **Upstairs tables (Act II and endless) run 7 balls,** so there's room to chase numbers and combos. Their payments are 15% bigger to match.
- **See the odds:**
  - every chip's info card says how often it pays ("Pays on 18 of 37 spins (49%)");
  - hovering a spot shows "hits 18 in 37";
  - Dolores explains the odds at your first table.

## 0.0.42
- **Drag to buy, Balatro-style.** Drag an item off the Cage counter:
  - **A chip onto the felt:** bought and placed in one move. It stays free to move until the spin.
  - **A felt upgrade onto a lit spot:** bought and laid there.
  - **Anything onto the glowing "DROP HERE TO BUY" box** over your rack and House Rules: bought into the rack, rules or perks.
  - **If you can't afford it,** it won't lift, and its card says why.
  - Click, then BUY still works.
- **See where a chip can go.** While you hold or drag a chip, every spot it fits pulses gold (green where it would level up a twin), and everywhere else is dimmed. The status line says the rule in words, e.g. "Goes on an even-money box: red, black, odd, even, high or low."
- **Info cards everywhere:** free chips, everything on the Cage counter, opening, bonus and stash picks, Refine paths, and Pawn Shop and Casebook tiles. The same card shows:
  - the one-line effect;
  - where it goes and how it scales;
  - the fine print;
  - how it fits your build;
  - its price.
- **Shorter descriptions:** every chip, rule, upgrade, favour and voucher is now one short line. The rules detail lives on the card.
- **Table HUD:**
  - the balls count sits under the wheel ("BALLS 4/6");
  - cash is just "$4";
  - your betting-chip stack lies right under the felt;
  - the speed and MENU buttons moved up into the top bar;
  - the LOG button is gone (click the score panel's receipt for the full calculation);
  - "where it pays" previews now clearly recolour the felt.
- **The Take bar fills as the count plays.** Each win pours in with rising coin ticks, a multiplier surges it, a loss drains it. A sparkling leading edge, "HALFWAY", and a gold flash and "PAID!" the moment you cross the payment. (Fastest speed still does one quick fill.)
- **Hedge fixed:** it never pays its box's odds now (it was paying on a hit as well). It's insurance: every spin its box misses, +2 Take per level.

## 0.0.41
- Placements aren't final until the next spin. Any chip you place, in the Cage or at the table, can be picked back up for free until you spin:
  - **In the Cage:** click it (or right-click it) and it's back in your hand, ready to put somewhere else. MOVE is also free for these chips.
  - **At the table:** right-click it, or hold it on a touch screen and choose "Pick up chip".
  - **Stacked onto a twin:** only the chip you just added comes back off; the rest of the stack stays.
  - **Sticky:** even Sticky chips can be repositioned until the spin.
  - **How to tell:** chips placed this turn have a dashed cyan ring and say NEW on their info card.
  - Spinning locks every placement in. Older chips still cost $2 to move in the Cage.

## 0.0.40
- The Mini wheel's felt now fills the same space as every other wheel, at the table and in the Cage. Its four columns of numbers are wider squares instead of a small felt with empty space around it.
- On a busy Cage counter, price tags are shortened to fit the narrower tokens (e.g. the Loan Shark's "+15%").

## 0.0.39
- **No more accidental buys.** Clicking an item in the Cage now selects it: it lights up, and the panel shows what it does, how it fits your build, and a BUY button with its price. Click it again (or BUY) to buy it. Right-click or long-press still holds an item through a reroll.
- **See what your chips do.** Point at (or tap) any of these and a card pops up beside it:
  - a chip on the felt: its level, how many are stacked, any refine or flaw, and what it does (plus any other chips on that spot);
  - a chip in your rack;
  - a House Rule or a voucher.
- **Smoother placing:**
  - While you hold a chip from the rack, every spot it can go is outlined. Spots where its twin already sits glow green, because it'll level up there.
  - The chip follows your pointer as a ghost (a red cross where it can't go).
  - You can drag a chip from the rack straight onto the felt.
  - Right-click puts the held chip back down.
  - After you place a chip, the next one in your rack is picked up automatically.

## 0.0.38
- Playtest kit:
  - **Copy report:** a new button on the end screen copies the whole run as text, ready to paste. It covers:
    - each table, with its payment, Take, spins, the straight-up / inside / outside mix, condition, route and side job;
    - every free chip taken or passed, and every Cage purchase;
    - where the money came from, the top chips, and the final felt and House Rules.
  - `docs/playtest.md`: a one-page guide for testers (what to play, what to answer), plus what to watch for.
  - `docs/balance_report.md`: the balance bot's view. The finding to watch: about a third of the bot's lost runs end on the very first table.
  - `tools/sim.gd -- report` prints item buy rates, Enforcer and condition clear rates, and where runs end.

## 0.0.37
- The Casebook replaces the Almanac, the Journal and run History. One screen, four tabs:
  - **COLLECTION:** every chip, felt upgrade, House Rule and Dealer perk, as icon tiles grouped by family.
    - Each family shows seen, bought and locked counts and a progress bar.
    - Seen tiles are bright, bought tiles have a gold frame, and locked tiles show their Marker cost.
    - Tap a tile for its description, what it works with and its rarity. A locked one takes you to the Pawn Shop.
  - **STORY:** every story scene, by chapter (Prologue, The story, Faces in the Cage, Between nights), with a count per chapter. Click a page to replay it.
  - **HOW TO PLAY:** ten short guide pages covering every part of the game. "Hear it from Dolores" replays her lines for that topic.
  - **RUNS:** your last 10 runs (hover one for its key chips and seed) and this week's weekly-challenge results (click one to copy its share code).
- The title menu is now Pawn Shop, Casebook, How to Play, Options, Credits and Quit.

## 0.0.36
- The Pawn Shop is now the hub for everything about Markers: earning them and spending them.
  - **Top bar:** your Markers and a progress bar to the next unlock you can buy. If you're short, it names the Feats that would earn the rest.
  - **UNLOCKS tab:** the unlock tree. Hovering an unlock you can't afford yet lists the Feats that would pay for it. Clicking one you can't afford says how many Markers you need and how to get them.
  - **GOALS tab:** every Feat, grouped into Spins, Tables, Enforcers, Runs, Wheels and Challenges.
    - Each group has a progress bar and the Markers still left to earn.
    - Each Feat shows its reward.
    - A gold arrow marks any Feat that would, on its own, pay for the next unlock.
- The separate Feats screen is gone; the title menu's "Feats" button became "Almanac" until the Casebook arrives.

## 0.0.35
- Casino-marquee look: every button is now a lit sign. They have a black lacquer face, gold trim and a ring of light bulbs.
  - At rest the bulbs glow warm and twinkle.
  - On hover they chase round the border.
  - On a press they all flash.
  - Big "hero" buttons (NEW RUN, DEAL ME IN) breathe with a slow pulse.
- A new home screen:
  - **The sign:** "ROULETTER" is a neon sign in a frame of chasing bulbs. It flickers now and then, like an old tube.
  - **Markers board:** shows your Markers and a progress bar to the next Pawn Shop unlock. Click it to go straight to the Pawn Shop.
  - **NEW RUN** is a big pulsing plaque, with CONTINUE beside it.
  - **The run you left** sits on a ticket stub: wheel, night, where you are, marker left, cash, seed and key chips.
  - **The wheel** spins under a soft spotlight, with chips tumbling past now and then.
  - **Everything else** is in a tidy grid of smaller marquees.

## 0.0.34
- The game takes its time now. At the new default speed (Normal), the wheel spin, the count, chips flying, banners and screen transitions all play about 1.5x slower.
- Fast-forward: a > / >> / >>> button next to MENU at the table and in the Cage (or press F) cycles Normal, Fast and Fastest.
  - Fast is the old speed.
  - Fastest is the old Fast spins (a short wheel spin and a brisk count).
  - The pause menu and Options have the same setting. If you had Fast spins on, you start on Fastest.

## 0.0.33
- Fixed: on iPhone Safari (landscape), the game could slide under the address bar and run off the bottom of the screen, hiding your stack, chips and SPIN.
  - The page is now pinned to the screen and can't scroll or bounce.
  - The game measures the part of the screen that's really visible and fits itself into it.
- New option, Screen fit (Options, also from the in-game MENU): shrink the game to 95-70% and pin it to the top, for any browser that still hides part of it.
- Add to Home Screen: the web build is now an installable app. On iPhone, Share > Add to Home Screen opens it full screen in landscape, with no Safari bars at all. The title screen says so on the web.

## 0.0.32
- Under the hood, so the next round of features is safer to build:
  - The run is split in two: `core/run_table.gd` (state, saves, tables, spins) and `core/run_state.gd` (the Cage), which extends it.
  - The table screen's overlays (free chip, touch menu, quick edits, tips) moved into `scenes/screens/table_overlays.gd`.
  - Behaviour is unchanged: the balance bot gives the same results.
- Versioned saves: run saves and profiles carry a format version.
  - Older run saves are upgraded step by step on load.
  - A save from a newer version of the game is refused rather than misread.

## 0.0.31
- Every Enforcer has a musical sting: a low stab and a four-note motif from a dark scale, worked out from their name. It plays as their card comes up.
- Enforcer entrances: the loading card before a boss table holds longer. A spotlight snaps on, their portrait slides in out of the dark, and a red bar sweeps under the name.
- A victory theme: a brisk major-key version of the lounge band with a horn line, playing on the end screen when you pay the marker in full.
- Each wheel has its own table skin:
  - French: blue felt.
  - European: classic green.
  - American: bright green with a red rail.
  - Mini: purple.
  - Triple Zero: charcoal.
  - Sunrise: burnt orange.
  - Cheater's: crimson.

## 0.0.30
- Where the money came from: every dollar in a run is logged by source (starting cash, base pay, balls left, comps, side jobs, chips like Mint, Dealer favours, loans and more).
  - The end screen has a MONEY tab beside YOUR BUILD.
  - The pause menu shows your top three sources so far.
- The Pawn Shop is now a tree: seven lanes (Wheels, Chips I/II, Felt, Rules I/II, Extras), cheapest at the top. Each unlock needs the one above it in its lane. The lines light up as you climb.
- Challenge ladder: win a challenge to open its next level. Level II runs on a Grade 3 marker, Level III on Grade 5. Pick the level on the wheel screen. Winning any challenge at Level III earns the Hard Way Round Feat.
- Weekly sharing: finishing a weekly run copies a share code (like RLT-W2917-N3-T1234-L-1A2B) to your clipboard and shows it on the end screen.
  - Paste a friend's code into the CODE box in Weekly mode to compare.
  - Your best weekly runs this week are listed there too.
  - An online leaderboard would need a server; codes work today without one.

## 0.0.29
- Three new Act II Enforcers. Each Act II run now meets three of the six before the Owner:
  - The Auditor: your House Rules are suspended (the wheel's own still apply).
  - Silk Montague: skims 15% off every spin.
  - Mr. Winter: permanent chips on red numbers score half.
- Enforcer rewards: beat an Enforcer and raid their stash. Take their trophy or one of two rare chips. Trophies are House Rules sold nowhere else:
  - Sal's Whistle: every 3rd spin x1.5.
  - Oro's Coin: +10 Take on zeros.
  - Accountant's Book: +$1 when an outside bet wins.
  - Velvet Rope: +2 stack chips every spin.
  - Kline's Watch: +1 spin at every table.
- Marker grades get rule twists in place of two plain number changes:
  - Grade 5 is now Cracked Luck: from night 2, one of your chips cracks each night.
  - Grade 8 is now One Window: only the Cashier works the Cage.
- Balance: Enforcer tables ask a little more (x1.95 of the night's base, was x1.8) to offset the trophies.

## 0.0.28
- Builds can explode now:
  - Three scaling House Rules:
    - Crowd Pleaser: every scoring spin x(1 + 0.05 per level of permanent chips on your felt).
    - Purist: x2 when every winning bet was a straight-up.
    - High Stakes: x1.5 with 15+ chips riding.
  - Three chain chips, where one chip sets off others:
    - Conductor: when it hits, every multiplier chip you own fires too, wherever it sits.
    - Relay: when it hits, your other number chips score half their straight-up pay.
    - Fuse: +2 Take for every level your other chips grow that spin.
  - New Almanac categories: Scaling Rules and Chain Chips, all with pixel icons.
- Run summary: the end screen shows your build.
  - The felt you finished with.
  - Your top three chips by Take scored.
  - Your best spin broken down by chip and multiplier.
  - The run's seed.
- Save image saves the summary as a PNG to share: a download on the web, your user folder on desktop.

## 0.0.27
- Gentler first runs. Until you've cleared a night, the extra systems arrive one night at a time:
  - night 1 is just roulette, your kit and the free chip;
  - side jobs start on night 2;
  - table conditions and the route pick start on night 3;
  - Cage events start on night 4.
  Veterans get everything from the start.
- Dolores explains each system the first time it shows up: the free chip, side jobs, table conditions, the route pick, Cage events, and Refine/Trade.
- Touch screens: hold a bet for a menu with Take back, -1 chip, Pin/Unpin and Clear inside. These match right-click, Shift, Alt and Ctrl with a mouse.
- Faster previews: the hover previews and the gold "could clear" rings are cached until the felt changes, so they don't re-run dozens of spin calculations on every hover (helps phones and the web build).

## 0.0.26
- A free special chip at every table: before the first spin, pick one of three, each from a different build direction. It's never a plain Permanent. Hover to see what it does; picking it puts it in your rack to place. This replaces the one-off pick after the first table.
- More to buy: the Cashier now stocks 3 chips. Plain Permanents are much rarer in the Cage (about 1 slot in 7, for levelling), so the counter is mostly special chips.
- The Cage's tokens shrink a little when a busy counter needs the room.
- Balance: payments from night 2 on are higher to match the extra chips. Night bases went from 8 / 21 / 52 / 96 to 9 / 32 / 105 / 240, and Act II scales the same way. Balance bot wins: French 35%, European 28%, Mini 40%.

## 0.0.25
- Stacking a chip on its twin is never worse than owning the two apart. Each chip in a stack keeps its full effect:
  - Multipliers multiply per stacked chip: two Kingmakers stacked are x1.5 x1.5 = x2.25 (was x2.0). The same goes for Ace of Spades and Column Crown. Levels gained other ways (Echo, Ledger, growth) still add +0.5 / +0.25 each.
  - Respin gives a spin per stacked chip. Echo and Ledger give a level per stacked chip. Wildcard Zero and Collector pay per stacked chip.
  - Growth chips (Compounding, Snowball, Green Thumb, Seedling) grow once per stacked chip. Seedling's cap is 5 per chip. Jackpot Jar empties back to one level per chip.
  - Selling a stack refunds every chip in it. Moving or trading a stack keeps it whole.
- Hovering a square shows how many chips are stacked there. Dolores' tip and the item descriptions explain stacking.

## 0.0.24
- Balance: Mini wheel payments x1.05 -> x1.2. With its Bridge starter it was winning far more often than the other wheels (balance bot: 62% -> 45%).

## 0.0.23
- Art pass: the 31 items that showed two-letter tiles now have real pixel icons (a die, a sailboat, an owl, a piggy bank, a clover, a pocket watch and more). So do the four bridge rules.
- New Feats:
  - Small Wonder: win on the Mini wheel.
  - Dawn Patrol: win on the Sunrise wheel.
  - Grand Tour: win a run on every wheel.
- Design doc updated with everything from 0.0.15 on.

## 0.0.22
- Run modes on the wheel screen (the MODE button):
  - Weekly challenge: the same wheel, seed and Grade 2 marker for everyone this week, worked out from the date (no server needed). Your best weekly run is remembered. Winning it earns the Weekly Winner Feat.
  - Four named challenges, each with its own Feat:
    - No Outside Bets: the boxes are closed all run.
    - The Fence's Run: only the Fence works the Cage. You start with a Magnet, a Permanent and +$10.
    - Enforcer Gauntlet: every table is an Enforcer.
    - Shoestring: a 12-chip stack, and no Pit Boss or Loan Shark.
- Seeds: every run has one, shown in the pause menu and the run history. Type a seed (a number or any word) on the wheel screen to replay or share a run.
- Starting kits: buy alternative kits at the Pawn Shop and pick one with the KIT button.
  - Banker's Kit: no chips, +$8.
  - Collector's Kit: three random common chips.
  - High Roller's Kit: a Kingmaker.
- Continue Run now shows the saved run: wheel, night, where you are, marker left, mode or grade, your key chips, cash and seed.
- The pause menu lists your marker grade's modifiers.
- The "Short Stack" table condition is now "Thin Stack", so it isn't confused with the Grade 2 marker.

## 0.0.21
- Four new Act I Enforcers. Each run now meets four of the eight, so no two runs face the same lineup:
  - The Duchess: any bet of 5+ chips on one spot pays half. Spread out.
  - Miss Tempo: every spin that scores nothing costs 10% of the Take you've built.
  - The Timekeeper: the payment grows 5% every spin.
  - Countess Ilsa: no encores. You can't bet on a spot you bet on last spin.
- Table conditions: from night 2, ordinary tables can roll a twist.
  - Spread Out: spins covering all three dozens score +25%.
  - Tight Felt: 6 bet spots at most.
  - Early Bird: clear by the 3rd ball for +$2.
  - Thin Stack: 4 fewer chips, but +$2 when you clear.
- Side jobs: every table has an optional objective that pays on the clear: Clean Hands, Bullseye, Hat Trick or Light Touch. Progress shows in the table's side panel.
- Pick your table: before each night's High Roller, choose one:
  - The Back Room: 4 balls, payment x0.8.
  - The Long Table: 8 balls, payment x1.2, Tight Felt.
  - The usual table.
- Between tables: before the Enforcer, someone in the Cage may have an offer. Dolores' tip, Lucky Lou's side bet, or a free (hot) chip from the Fence.
- The Cage now previews the next table: its Enforcer, route, condition and side job. Hover it for the details.
- The clear tally lists every condition, route, side job and side bet that paid.

## 0.0.20
- Every wheel now starts you on a different plan, named on the select screen:
  - French: Safety Net. A Permanent x2 and a Hedge.
  - European: Numbers. A Magnet and a Permanent.
  - American: Zero Chips. A Sentinel, and +$4.
  - Mini: Inside Bets. A Bridge.
  - Triple Zero: Zero Economy. Wildcard Zero and a Spare Key.
  - Sunrise: Multipliers. A Kingmaker, with Momentum built in.
  - Cheater's: Even Money. Starts with Satin Gloves.
- On the house: after your first table, pick one free chip or House Rule from three different build directions (or pass).
- Paid with 3+ balls to spare? Instead of the balls-left cash being paid automatically, pick a bonus: that cash, a free Dealer favour, or a free reroll.
- Hold an item through a reroll: right-click (or long-press) it in the Cage. It's marked HOLD and stays when you reroll.
- New Cashier services:
  - TRADE $3: swap a placed chip for a related one. It keeps its square and level.
  - REFINE $6: give a number chip at level 2+ a second act. Focused scores double on its own number. Steady pays +1 Take per level on every miss. A small diamond on the chip marks its path.
- Four bridge House Rules, each linking two ways of betting:
  - Outside Connection: winning dozens and columns pay +1 per level of your number chips inside them.
  - Inside Track: winning inside bets level up the chip on the winning number.
  - Colour Coded: red or black wins pay +1 per level of your number chips of that colour.
  - Rainy Day Fund: a spin that scores nothing pays +$2.
- Each Cage window now says what it's for: the Cashier deepens your build, the Pit Boss sells rules, the Loan Shark patches the next table, the Fence sells cheap gambles, and the Dealer invests in the run.

## 0.0.19
- See your build on the felt:
  - Hover a square to light every bet and chip that would score if it hits, with the Take it would add.
  - Holding a chip from your rack, hover the felt to see every pocket it would pay on from there.
  - Hovering a chip in your rack lights the pockets it pays on, for chips that don't care where they sit.
- The payment is the star of the HUD: "TAKE 3 / 8   NEED 5". Before you spin, any bet that would pay the rest of the table on one hit gets a pulsing gold ring.
- Quicker layout edits:
  - Shift-click takes back one chip of your bet size.
  - Ctrl-click a dozen, column, red/black or other outside box to clear every bet inside it.
  - Alt-click pins a bet (a small red pin), so Clear leaves it on the felt.
- The Cage reads your build. Hovering an item shows what it adds to your felt and last layout, e.g. "With your last layout: +1.4 Take a spin". A trigger chip lights the pockets it pays on, and a placed chip names your best bet to put it on.

## 0.0.18
- Feats that tell a story, announced the moment they happen:
  - Paid in the Nick of Time: pay an Enforcer with your last ball.
  - One and Done: clear a table on its first spin.
  - The Comeback: clear on the last ball from under half the payment.
  - Seasoned: a chip reaches level 5.
  - Inside Man: win a run without ever betting on an outside box.

## 0.0.17
- No more black borders: the game now scales smoothly to any window or phone screen instead of in whole steps, with pixel snapping to keep the art crisp.
- New wheel select screen: one wheel at a time, shown big, with < and > buttons (or the arrow keys) to browse. Dots show where you are, locked wheels say what they cost, and the panel lists pockets, zeros, house edge, payments, starting cash, kit and built-in rules. Enter deals you in.
- Title screen: the lifetime "paid to Vance" stat is gone (each run's marker is its own).

## 0.0.16
- Distinct sounds for each felt action:
  - placing a bet, and stacking a chip on its twin (with a "LEVEL UP!" pop)
  - taking a bet back, Undo, and clearing the felt
- Chips now fly visibly between your stack and the felt when you bet, take back, undo or clear.
- The music follows the table. A tension layer (a heartbeat and a ticking clock, in time with the band) fades in on the last two balls and when the payment is within reach. It drops away when the table is paid.

## 0.0.15
- Spins now play out in three beats:
  - The pocket is revealed and lights up.
  - Each winning bet and triggered chip lights up in turn.
  - The Take counts into the payment.
- Exceptional spins get their own beat and a new musical sting: a final-ball clear ("ON THE LAST BALL!", a dealer line and a gold log entry), a one-spin jackpot, a personal-best spin, or a 5+ hit combo. Ordinary spins stay brisk.
- Spin receipt: a one-line summary under the score (bets, chips, multipliers, losses, cash = total). Click the panel for the full calculation.
- Missed a payment? The end screen now says how far short you were and lists the layout you had down.
- Fast spins (Options and the pause menu): a short wheel spin and a brisk count, remembered between runs.
- Code: the count moved to `scenes/screens/table_count.gd`.

## 0.0.14
- **50 chips.** 22 new ones, sorted in the Almanac as Pattern, Watch, Growth and Cash chips:
  - Pattern: Odd Fellow, Even Keel, Low Roller, Penthouse, Prime Time, Square Deal, Teen Idol, Fibonacci, Nickel, Seventh Heaven, Last Digit.
  - Watch: Dozen Watch, Pillar, Doorbell, Four-Leaf Clover, Far Side, Night Owl, Heart of Gold.
  - Growth: Seedling.
  - Cash: Piggy Bank, Golden Goose, Spare Key.
- **25 House Rules.** 9 new ones:
  - Zero Tolerance: bets come back on a zero.
  - Bankroll: +1 chip a spin.
  - Compound Interest: $1 per $10 held at each clear.
  - Double Down: first spin x2.
  - Corner Office: corners pay 10:1.
  - Big Spender: +$3 on 50+ spins.
  - Patron: +1 spin at Enforcer tables.
  - Late Bloomer: x1.5 from spin 4.
  - Old Timers: level 3+ chips x1.5.
- New Almanac category: Money rules.

## 0.0.13
- 10 new chips (28 total):
  - Street Light: +3 when another number in its street hits.
  - Red Herring: +2 on any red.
  - Jackpot Jar: grows every miss, pays big, then empties.
  - Hedge: sits on an even-money box, +1 every spin it misses.
  - Wheel Spoke: +4 when the ball lands 1-2 pockets away on the wheel.
  - Echo (legendary): when it hits, every other chip levels up.
  - Ace of Spades (legendary): black numbers only, x2 spin.
  - Tip Jar: $1 per losing betting chip.
  - Green Thumb: a zero chip that grows on every zero.
  - Signpost: a line chip that pays $2.
- 8 new felt upgrades (17 total):
  - Diamond Square: levels its chips when it hits.
  - Magnetized Square: its chips score half on grid neighbours.
  - Twin Square: its chips also pay on the mirror number.
  - Spoke Square: wheel neighbours' chips score half when it hits.
  - Gold Trim: +0.5x and +$1.
  - Fat Box: +2 per winning chip.
  - Repeat Box: x2 if the last ball landed there too.
  - Lucky Colour: a new kind of upgrade for the even-money boxes, pays 2:1.
- Icons, rarities, Almanac categories, Cage hints and on-felt markers for all of them.

## 0.0.12
- Fix: the macOS build (universal, for Apple Silicon too) now exports; Windows and Linux already did.

## 0.0.11
- Almanac sorted into categories (Scoring, Growth, Modifier, Zero and Cash & Time chips; Number and Outside upgrades; Payout, Multiplier and Safety rules; Dealer favours and vouchers), each with "found / total", "bought" and a progress bar.
- Unseen entries show their rarity, and locked ones say how many Markers they cost at the Pawn Shop.

## 0.0.10
- Desktop builds: Windows, Linux and macOS exports. Every version bump that reaches `main` publishes a GitHub Release with all three zips and these notes (`.github/workflows/desktop.yml`).

## 0.0.9
- 13 new things to buy:
  - Chips: Black Cat (+Take on any black hit), Lucky Penny (+$2 when it hits), Snowball (grows 2 levels per hit), Sentinel (zero chip: +8 on any zero), Column Crown (sits on a column: x1.25 spin when it hits).
  - Felt upgrades: Lucky Lamp (+$3 when its number hits), Silk Box (losing bets on that column/dozen go back to your stack), Sweet Spot (every bet covering that number x1.5).
  - House Rules: Last Call (final spin of each table doubles), Comped Drinks (+$3 per clear), Insurance (your biggest losing bet each spin is forgiven), High Society (columns and dozens pay +1x), Black Tie (black straight-ups x1.5).
- All of them have icons, rarity, Almanac entries and Cage synergy hints.

## 0.0.8
- Marker grades: a 9-step difficulty ladder. Win a run to open the next grade on the wheel screen. Each grade keeps the ones below it and adds a twist: Short Stack, Tight Cage, Heavy Payments, No Tips, Fast Tables, Mean Enforcers, Pricey Rerolls, Vance's Own Marker. Bigger grades carry a bigger marker.
- Two new Feats: win on Grade 3+, and win on Grade 9.

## 0.0.7
- Pause menu (Esc, or the MENU button at the table and in the Cage): Resume, Options, Abandon run (two clicks; counts as a loss), Quit to title (your run is kept for Continue).
- Options: Reset progress (two clicks; keeps your options), and a Credits screen.
- Run history: your last 10 runs on a new HISTORY tab of the Feats screen.

## 0.0.6
- Balance: nights 2-4 ask a little more (8 / 21 / 52 / 96, Act II raised to match); Mini wheel payments x1.05 (was 1.15), Cheater's x1.25 (was 1.35).
- The balance bot now places Bridges on corners, skips zero chips on zero-less wheels, buys Dealer perks and only pays the Pit Boss when its stack can take it.

## 0.0.5
- Cage hints: hovering an item says which of your chips, rules and upgrades it works with ("Works with your Porch Light"), and whether it's good or useless against the Enforcer at the next table.
- Bigger description panel in the Cage.

## 0.0.4
- Tap-to-zoom felt: on touch screens (or with the new Options toggle) the first tap zooms the felt to nearly full screen so splits and corners are easy to hit; tap outside to close. Spinning closes it too.
- Fix: win sparkles and floating text now land on the right square on widescreen windows.

## 0.0.3
- Music: a synthesised lounge band (walking bass, brushes, comped chords, vibraphone) and a darker, faster version at Enforcer tables.
- Music and sound volume controls in Options.

## 0.0.2
- New players meet the Cage one window at a time: only the Cashier on night 1, the Pit Boss from night 2, the Loan Shark and Dealer after your first Enforcer.
- One-time tips from Dolores the first time you see a flawed chip, a rare item, spare Take, or buy a chip you can level up.

## 0.0.1
First numbered build. Everything up to now:
- **Table:** split, street, corner and line bets on the felt's lines; bets repeat each spin; Undo, Clear and 1/2/3 chip keys; touch tap-to-bet and hold-to-take-back.
- **The Cage:** vendor windows: Cashier, Pit Boss (paid in stack chips), Loan Shark, Fence (flawed chips), Dealer (favours and vouchers paid in spare Take).
- **Chips and rules:** rarity tiers, levelling by stacking twins, Bridge, Kingmaker, Mirror, Porch Light, Cornerstone, Split Decision, Momentum, Lucky Sevens, Satin Gloves.
- **Run:** each run is one $1,000,000 marker paid off table by table; run saves with Continue.
- **Story:** the cast (Vance, Dolores, Lou, Abe, Sal, the vendors), interludes between nights, Journal, Act I epilogue; Act II on the Floor Above with new Enforcers and the Owner.
- **Progression:** Feats paying Markers, the Almanac, run summary, next-unlock goals; Sunrise and Cheater's wheels.
- **Presentation:** title card, themed loading cards and boot splash, pixel portraits, jackpot/big-win juice, reward tally, new sounds, Options (CRT, colour-blind marks, cards, shake), fullscreen without black bars.
