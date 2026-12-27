extends RefCounted
## Pure spin resolution. `resolve_spin(felt, pocket)` never mutates `felt`; it works on a copy
## and returns the result plus the resulting felt (`felt_after`).
##
## Fixed resolution order, shown to the player:
##   1. base     - every chip covering the pocket scores value x payout; losing bets leave
##   2. upgrades - felt upgrades (Gilded, Hot, Double Felt, Pinned, Neighbour Link)
##   3. chips    - chip effects (Magnet slides as the ball drops, Croupier, Ledger, Mint, ...)
##   4. rules    - House Rules multiply the spin's Take; Enforcer twists
##
## Outputs: `take` (score added this spin), `stack` (betting chips returned to the stack:
## winning stakes, pushes, La Partage halves), `cash`, `respins`.
## A betting chip's net result is take + stake back - stake, so a plain bet is exactly
## fair-minus-zeros: -zeros / pockets per unit.


const Board := preload("res://core/board.gd")
const Content := preload("res://core/content.gd")
const Felt := preload("res://core/felt_state.gd")
const Chip := preload("res://core/chip.gd")   # (loops over chips are typed: far quicker, and this runs thousands of times)

const STAGES := ["base", "upgrades", "chips", "rules"]


static func resolve_spin(felt, pocket: int) -> Dictionary:
	_bonus_mods = []
	var w: Felt = felt.copy()
	w.hold_perms(true)
	var B: Board = w.board
	var res := {
		"pocket": pocket, "take": 0.0, "gross": 0.0, "lost": 0, "stack": 0, "bonus": 0, "cash": 0, "respins": 0,
		"zero_tax": false, "zero_sweep": false, "red_streak": felt.red_streak, "hit_streak": felt.hit_streak, "effects": [], "events": [],
		"log": {"base": [], "upgrades": [], "chips": [], "rules": []},
		"felt_after": w,
	}
	var zero_hit: bool = B.is_zero(pocket)
	var pkey := Board.straight_key(pocket)
	# Sets: copies of a chip on separate spots each play levels higher this spin (taken off
	# again at the end, so growth earned during the spin is kept).
	var set_boost := {}
	_set_boost = set_boost
	var set_of := {}
	if w.sets:
		for c: Chip in w.perm_chips():
			set_of[c.kind] = set_of.get(c.kind, 0) + 1
	for c: Chip in w.perm_chips():
		var sb: int = clampi(set_of.get(c.kind, 0) - 1, 0, Felt.SET_MAX)   # (w.set_bonus, counted once)
		if sb > 0:
			set_boost[c.id] = sb
			c.value += sb
	if not set_boost.is_empty():
		res.log.chips.append("Sets: %d chips play higher" % set_boost.size())
	# Doppelganger (mythic): for this spin it is your highest-level other chip.
	var dops := []
	for c: Chip in w.perm_chips():
		if c.kind == "doppelganger" and c.id != w.frozen_id:
			var best = null
			for oc: Chip in w.perm_chips():
				if oc.kind != "doppelganger" and oc.id != c.id and (best == null or oc.value > best.value):
					best = oc
			if best != null:
				dops.append(c)
				c.kind = best.kind
				res.log.chips.append("Doppelganger on %s copies %s" % [c.bet, Content.CHIPS[best.kind].name])

	# Magnets slide as the ball drops.
	for c: Chip in w.chips:
		if c.kind == "magnet" and Board.is_straight(c.bet):
			var n := Board.straight_number(c.bet)
			if n != pocket and pocket in B.neighbours(n) and not w.chips_on(pkey).any(func(o): return o.kind == "magnet"):   # twins never share a spot
				res.effects.append({"type": "move", "id": c.id, "from": c.bet, "to": pkey})
				res.log.chips.append("Magnet slides from %s onto %s" % [B.label(n), B.label(pocket)])
				c.bet = pkey

	var wildcards := 0
	for c: Chip in w.chips:
		if c.kind == "wildcard_zero":
			wildcards += c.copies

	var take := 0.0
	var lost := 0
	var biggest_loss := 0
	var lost_chips := 0
	var hits := []
	var region_m := _region_mult(w, B, pocket)   # positional multipliers on the outside boxes
	for c: Chip in w.chips.duplicate():
		var b: Dictionary = B.bet(c.bet)
		var covers: bool = pocket in b.numbers
		var mirrored := false
		if not covers and c.kind == "mirror" and Board.is_straight(c.bet) and pocket > 0 \
				and pocket == B.numbers + 1 - Board.straight_number(c.bet):
			covers = true
			mirrored = true
		var outside: bool = B.is_outside(c.bet)
		var dead: bool = (w.boss_is("no_outside") and outside) or (w.boss_is("no_inside") and B.is_line_bet(c.bet)) \
				or c.id == w.frozen_id or _marked(w, c)
		if c.is_bet():
			if covers and not dead:
				var bsteps := []
				var amt := _score(w, c, b, pocket, res, bsteps)
				if w.boss_is("crowd") and c.value >= Content.CROWD_PILE:
					amt = _times(bsteps, amt, 0.5, "The Duchess", "")
					res.log.rules.append("The Duchess: the %d-chip pile on %s pays half" % [c.value, c.bet])
				take += amt
				_event(res, "win", c.bet, amt, "straight" if b.type == "straight" else b.type, "bet")
				_attach_steps(res, bsteps)
				res.stack += c.value
				_remove(res, w, c, "won")
			elif zero_hit and outside and wildcards > 0:
				res.stack += c.value
				res.log.chips.append("Wildcard Zero: %s bet pushes" % c.bet)
				_event(res, "push", c.bet, 0.0, "push")
				_remove(res, w, c, "push")
			elif zero_hit and B.is_even_money(c.bet) and w.has_rule("en_prison"):
				res.bonus += w.rule_level("en_prison") - 1   # levels above 1: extra chips next spin
				res.log.rules.append("En Prison: %s bet stays for the next spin" % c.bet)
				_event(res, "push", c.bet, 0.0, "en prison")
			elif zero_hit and B.is_even_money(c.bet) and w.has_rule("la_partage"):
				var back: int = mini(c.value, int(c.value * (0.5 + 0.25 * (w.rule_level("la_partage") - 1))))
				res.stack += back
				lost += c.value - back
				res.log.rules.append("La Partage: %d of %s bet returned" % [back, c.bet])
				_event(res, "loss", c.bet, -(c.value - back), "half back")
				_remove(res, w, c, "half")
			elif zero_hit and w.has_rule("zero_tolerance"):
				res.stack += c.value
				res.bonus += w.rule_level("zero_tolerance") - 1   # levels above 1: extra chips next spin
				res.log.rules.append("Zero Tolerance: %s bet doesn't count as lost" % c.bet)
				_event(res, "push", c.bet, 0.0, "zero tolerance")
				_remove(res, w, c, "push")
			elif w.bet_upgrades.get(c.bet, "") == "silk":
				res.stack += c.value
				res.log.upgrades.append("Silk Box: %s bet doesn't count as lost" % c.bet)
				_event(res, "push", c.bet, 0.0, "silk")
				_remove(res, w, c, "push")
			else:
				lost += c.value
				lost_chips += c.value
				biggest_loss = maxi(biggest_loss, c.value)
				_event(res, "loss", c.bet, -c.value, "")
				_remove(res, w, c, "lost")
			continue
		if not covers:
			continue
		if dead:
			res.log.rules.append("%s chip on %s pays nothing (Enforcer)" % [c.kind, c.bet])
			_event(res, "push", c.bet, 0.0, "frozen" if c.id == w.frozen_id else "off the books")
			continue
		if not Content.CHIPS[c.kind].get("pays_odds", true):
			continue  # Hedge: insurance, not a bet
		var psteps := []
		var pamt := _score(w, c, b, pocket, res, psteps)
		if b.type == "straight" and not c.is_bet() and not mirrored and region_m > 1.0:
			pamt = _times(psteps, pamt, region_m, "Cluster lines", "hinge")   # Hinge, Street Sign, Corner Post, Six Shooter over this number
			res.log.chips.append("Cluster: %s chip on %s x%s" % [c.kind, c.bet, _fmt(region_m)])
		if w.boss_is("cold_red") and b.type == "straight" and B.is_red(pocket):
			pamt = _times(psteps, pamt, 0.5, "Mr. Winter", "")
			res.log.rules.append("Mr. Winter: the %s chip on red scores half" % c.kind)
		if c.mod == "focused" and b.type == "straight" and not mirrored:
			pamt = _times(psteps, pamt, 2.0, "Focused", "")
			res.log.chips.append("Focused chip on %s scores double" % c.bet)
		take += pamt
		_event(res, "win", c.bet, pamt, "mirror" if mirrored else ("straight" if b.type == "straight" else b.type), c.kind)
		_attach_steps(res, psteps)
		if mirrored:
			res.log.chips.append("Mirror on %s catches %s" % [c.bet, B.label(pocket)])
		hits.append(c)
	# Porch Light: half a straight when the ball lands one pocket away on the wheel.
	for c: Chip in w.perm_chips():
		if c.kind == "porch_light" and Board.is_straight(c.bet):
			var pn := Board.straight_number(c.bet)
			if pn != pocket and B.wheel_distance(pn, pocket) == 1 and c.id != w.frozen_id:
				var pl: float = c.value * w.payout_of(c.bet) * Content.PORCH_SHARE
				if c.flaw == "cracked":
					pl *= 0.5
				take += pl
				res.log.chips.append("Porch Light on %s: neighbour %s, +%s" % [B.label(pn), B.label(pocket), _fmt(pl)])
				_event(res, "bonus", c.bet, pl, "porch light", c.kind)
	if lost > 0:
		res.log.base.append("%d betting chips lost" % lost)

	# Gravity Well (mythic): a ball within 2 wheel pockets of it pays its number as a hit.
	for gw: Chip in w.perm_chips():
		if gw.kind == "gravity_well" and gw.id != w.frozen_id and Board.is_straight(gw.bet):
			var gn: int = Board.straight_number(gw.bet)
			if gn != pocket and B.wheel_distance(pocket, gn) <= 2:
				for c: Chip in w.chips_on(gw.bet):
					if Content.CHIPS.get(c.kind, {}).get("pays_odds", true):
						var ga: float = c.value * w.payout_of(gw.bet) * (0.5 if c.flaw == "cracked" else 1.0)
						take += ga
						_bonus(res, c, ga, "gravity well")
				res.log.chips.append("Gravity Well pulls %s onto %s" % [B.label(pocket), B.label(gn)])
	# Open House (mythic): the ball on it, every bet on a square touching it wins too.
	for oh: Chip in w.perm_chips():
		if oh.kind == "open_house" and oh.id != w.frozen_id and oh.bet == pkey:
			for m in B.neighbours(pocket):
				var mk := Board.straight_key(m)
				for c: Chip in w.chips_on(mk):
					if Content.CHIPS.get(c.kind, {}).get("pays_odds", true):
						var oa: float = c.value * w.payout_of(mk) * (0.5 if c.flaw == "cracked" else 1.0)
						take += oa
						_bonus(res, c, oa, "open house")
			res.log.chips.append("Open House: every bet touching %s wins" % B.label(pocket))

	# Neighbour Link.
	if w.square_upgrades.get(pocket, "") == "link":
		for m in B.neighbours(pocket):
			for c: Chip in w.chips_on(Board.straight_key(m)):
				var amt: float = c.value * w.payout_of(Board.straight_key(m)) * Content.LINK_SHARE * w.sq_level(pocket)
				take += amt
				res.log.upgrades.append("Link: chip on %s scores %.1f" % [B.label(m), amt])
				_event(res, "bonus", Board.straight_key(m), amt, "link")

	# Chip effects.
	var kings := []
	var guards := []   # Sentinel: the spin x on a zero
	var crowns := []
	var aces := []
	var bells := []
	var fractal := 0
	var conduct := 0
	# Most special chips (Content.NEAR) work with the ball on them or on a number touching them.
	var fired: Array = hits
	var by: Array = B.neighbours(pocket)
	for c: Chip in w.perm_chips():
		if Content.NEAR.has(c.kind) and c.id != w.frozen_id and Board.is_straight(c.bet) and Board.straight_number(c.bet) in by:
			if is_same(fired, hits):
				fired = hits.duplicate()
			fired.append(c)
	for c in fired:
		match c.kind:
			"conductor":
				conduct += c.copies
			"relay":
				for oc: Chip in w.perm_chips():
					if oc.id != c.id and Board.is_straight(oc.bet) and not oc in hits and oc.id != w.frozen_id:
						var ra: float = oc.value * w.payout_of(oc.bet) * Content.RELAY_SHARE * c.copies
						take += ra
						_bonus(res, oc, ra, "relay")
			"bridge":
				var nb: float = Content.BRIDGE_PER_NUMBER * B.bet(c.bet).numbers.size() * c.value
				take += nb
				res.log.chips.append("Bridge: +%d for %d numbers" % [int(nb), B.bet(c.bet).numbers.size()])
				_event(res, "bonus", c.bet, nb, "bridge", c.kind)
			"kingmaker":
				kings.append([c.value, c.copies])
			"crown":
				crowns.append([c.value, c.copies])
			"fractal":
				fractal += c.copies
			"landslide":   # doubles on every hit, up to its cap
				if _own_lv(c) < Content.LANDSLIDE_CAP:
					_value(res, c, mini(_own_lv(c) * c.copies, Content.LANDSLIDE_CAP - _own_lv(c)))
					res.log.chips.append("Landslide on %s doubles to %d" % [c.bet, c.value])
			"jackpot_bell":
				bells.append([c.value, c.copies])
				_value(res, c, c.copies - c.value)
				res.log.chips.append("Jackpot Bell on %s rings and resets" % c.bet)
			"penny":
				res.cash += Content.PENNY_CASH * c.value
				res.log.chips.append("Lucky Penny: +$%d" % (Content.PENNY_CASH * c.value))
				_event(res, "cash", c.bet, Content.PENNY_CASH * c.value, "penny", c.kind)
			"snowball":
				var sg: int = mini(c.copies, Content.SNOWBALL_CAP * c.copies - _own_lv(c))
				if sg > 0:
					_value(res, c, sg)
				res.log.chips.append("Snowball on %s grows to %d" % [c.bet, c.value])
			"jar":
				if c.value > c.copies:
					res.log.chips.append("Jackpot Jar on %s pays out and empties" % c.bet)
					_value(res, c, c.copies - c.value)
			"echo":   # its column's chips gain a level
				var eo: int = Board.straight_number(c.bet) if Board.is_straight(c.bet) else -99
				for oc: Chip in w.perm_chips():
					if oc.id != c.id and eo > 0 and Board.is_straight(oc.bet) and Board.straight_number(oc.bet) > 0 \
							and Board.grid_row(Board.straight_number(oc.bet)) == Board.grid_row(eo):
						_value(res, oc, c.copies)
				res.log.chips.append("Echo: chips in its column gain %d level%s" % [c.copies, "" if c.copies == 1 else "s"])
			"ace":
				aces.append([c.value, c.copies])
			"signpost":
				res.cash += Content.SIGNPOST_CASH * c.value
				res.log.chips.append("Signpost: +$%d" % (Content.SIGNPOST_CASH * c.value))
				_event(res, "cash", c.bet, Content.SIGNPOST_CASH * c.value, "signpost", c.kind)
			"croupier":
				if lost > 0:
					take += lost * c.value
					res.log.chips.append("Croupier rakes %d losing chips: +%d" % [lost, lost * c.value])
					_event(res, "bonus", c.bet, lost * c.value, "rake", c.kind)
			"ledger":
				for m in B.neighbours(pocket):
					for pc: Chip in w.chips_on(Board.straight_key(m)):
						if not pc.is_bet():
							_value(res, pc, c.copies)
							res.log.chips.append("Ledger: chip on %s grows to %d" % [B.label(m), pc.value])
			"spotlight":   # the other chips on its square pay their odds again
				var sl := 0.0
				for oc: Chip in w.perm_chips():
					if oc.id != c.id and oc.bet == c.bet and oc.id != w.frozen_id and Content.CHIPS[oc.kind].get("pays_odds", true):
						sl += oc.value * w.payout_of(oc.bet) * 0.5 * (0.5 if oc.flaw == "cracked" else 1.0)
				if sl > 0.0:
					sl *= c.copies
					take += sl
					_bonus(res, c, sl, "spotlight")
			"deep_pockets":
				var dp: float = float(w.purse / 3) * c.value
				if dp > 0.0:
					take += dp
					_bonus(res, c, dp, "deep pockets")
			"chip_leader":
				var cl: float = float(w.hoard) * Content.HOARD_X * c.value
				if cl > 0.0:
					take += cl
					_bonus(res, c, cl, "chip leader")
			"full_felt":
				var ff: float = 2.0 * w.perm_chips().size() * c.value
				take += ff
				_bonus(res, c, ff, "full felt")
			"keystone":
				var kb: float = Content.KEYSTONE_BONUS * c.copies * (0.5 if c.flaw == "cracked" else 1.0)
				take += kb
				_bonus(res, c, kb, "keystone")
			"respin":
				res.respins += c.copies
				res.log.chips.append("Respin: +%d spin%s" % [c.copies, "" if c.copies == 1 else "s"])
			"collector":
				var bonus: int = _collector_bonus(w, c) * c.copies
				if bonus > 0:
					take += bonus
					res.log.chips.append("Collector: +%d for crowding" % bonus)
					_event(res, "bonus", c.bet, bonus, "collector", c.kind)
	# Ivory Tower: when anything hits, your tallest chip scores half its own pay too.
	if res.events.any(func(e): return e.kind == "win"):
		for it: Chip in w.perm_chips():
			if it.kind == "ivory_tower" and it.id != w.frozen_id:
				var tallest = null
				for oc: Chip in w.perm_chips():
					if tallest == null or oc.value > tallest.value:
						tallest = oc
				if tallest != null:
					var iv: float = tallest.value * w.payout_of(tallest.bet) * 0.5 * it.copies
					take += iv
					_bonus(res, it, iv, "ivory tower")
	# Conductor: every multiplier chip you own fires too (once per Conductor in the stack).
	for i in range(conduct):
		for oc: Chip in w.perm_chips():
			if oc.id == w.frozen_id:
				continue
			match oc.kind:
				"kingmaker":
					kings.append([oc.value, oc.copies])
				"crown":
					crowns.append([oc.value, oc.copies])
				"ace":
					aces.append([oc.value, oc.copies])
		res.log.chips.append("Conductor: every multiplier chip fires")
	if zero_hit and w.has_rule("oros_coin"):
		take += Content.OROS_COIN_TAKE
		res.log.rules.append("Oro's Coin: +%d on the zero" % int(Content.OROS_COIN_TAKE))
		_event(res, "bonus", pkey, Content.OROS_COIN_TAKE, "oro's coin")
	if zero_hit and wildcards > 0:
		take += Content.WILDCARD_BONUS * wildcards
		res.log.chips.append("Wildcard Zero: +%d" % int(Content.WILDCARD_BONUS * wildcards))
		for c: Chip in w.chips:
			if c.kind == "wildcard_zero":
				_event(res, "bonus", c.bet, Content.WILDCARD_BONUS * c.copies, "wildcard", c.kind)
	# Amplifier: other box chips' bonuses and cash, doubled (once more per Amplifier stacked).
	var amps := 0
	for ac: Chip in w.perm_chips():
		if ac.kind == "amplifier" and ac.id != w.frozen_id:
			amps += ac.copies
	for c: Chip in w.perm_chips():
		if c.id == w.frozen_id:
			continue
		var crack: float = 0.5 if c.flaw == "cracked" else 1.0
		var amp: int = (1 + amps) if amps > 0 and c.kind != "amplifier" and B.is_outside(c.bet) else 1
		crack *= amp
		_bonus_mods = []   # the count shows these as their own lines under each bonus this chip pays
		if amp > 1:
			_bonus_mods.append(["Amplifier", "amplifier", float(amp)])
		if c.flaw == "cracked":
			_bonus_mods.append(["Cracked", "", 0.5])
		var own: int = Board.straight_number(c.bet) if Board.is_straight(c.bet) else -99
		if c.mod == "steady" and own != pocket:
			var st: float = Content.STEADY_BONUS * c.value * crack
			take += st
			_bonus(res, c, st, "steady")
		var covered: bool = pocket in B.bet(c.bet).numbers
		match c.kind:
			"block_captain":
				if (covered or own in by) and own > 0:
					var bc_n := _touching(w, own)
					if bc_n > 0:
						var bcb: float = Content.CAPTAIN_BONUS * bc_n * c.value * crack
						take += bcb
						_bonus(res, c, bcb, "block captain")
			"landlord":
				if (covered or own in by) and own > 0:
					var nb_l: Array = B.neighbours(own)
					var raised := 0
					for lo: Chip in w.perm_chips():
						if lo.id != c.id and Board.is_straight(lo.bet) and Board.straight_number(lo.bet) in nb_l:
							_value(res, lo, c.copies)
							raised += 1
					if raised > 0:
						res.log.chips.append("Landlord on %s: %d chips touching it gain a level" % [c.bet, raised])
			"tall_stack":   # Skyline: every spin, +1 per chip of yours in its column
				var col_nums: Array = B.area("row%d" % own) if own > 0 else []
				var ts: float = Content.TALL_STACK_STEP * _area_count(w, col_nums, c) * c.value * crack
				if ts > 0.0:
					take += ts
					_bonus(res, c, ts, "skyline")
			"street_light":
				if own > 0 and pocket > 0 and pocket != own and Board.grid_col(pocket) == Board.grid_col(own):
					_bonus(res, c, Content.STREET_LIGHT_BONUS * c.value * crack, "street light")
					take += Content.STREET_LIGHT_BONUS * c.value * crack
			"red_herring":
				if pocket > 0 and B.is_red(pocket):
					var rh: float = Content.RED_HERRING_BONUS * c.value * crack * _area_count(w, B.area("red"), c)
					if rh > 0.0:
						_bonus(res, c, rh, "red herring")
						take += rh
			"hedge":
				if not covered:
					_bonus(res, c, Content.HEDGE_BONUS * c.value * crack, "hedge")
					take += Content.HEDGE_BONUS * c.value * crack
			"wheel_spoke":
				if own >= 0 and pocket != own:
					var wd: int = B.wheel_distance(own, pocket)
					if wd >= 1 and wd <= 2:
						_bonus(res, c, Content.SPOKE_CHIP_BONUS * c.value * crack, "wheel spoke")
						take += Content.SPOKE_CHIP_BONUS * c.value * crack
			"jar":
				if not covered:
					_value(res, c, 1)
			"green_thumb":
				if zero_hit or own in by:
					_value(res, c, c.copies)
					res.log.chips.append("Green Thumb grows to %d" % c.value)
			"tip_jar":
				var tips: int = mini(Content.TIP_JAR_CAP, lost_chips) * c.value
				if tips > 0:
					res.cash += tips
					_event(res, "cash", c.bet, tips, "tip jar", c.kind)
		# Felt upgrades that let a square's chips catch nearby balls.
		if own > 0 and own != pocket:
			var sq: String = w.square_upgrades.get(own, "")
			var part := 0.0
			if sq == "magnetized" and pocket in B.neighbours(own):
				part = c.value * w.payout_of(c.bet) * 0.5 * w.sq_level(own) * crack
			elif sq == "twin_square" and pocket > 0 and pocket == B.numbers + 1 - own:
				part = c.value * w.payout_of(c.bet) * (1.0 + 0.5 * (w.sq_level(own) - 1)) * crack
			if part > 0.0:
				take += part
				_bonus(res, c, part, sq.replace("_", " "))
		var trig: Dictionary = Content.CHIPS.get(c.kind, {}).get("trigger", {})
		if not trig.is_empty() and _triggered(trig, B, own, pocket, covered):
			if trig.has("cash") or trig.has("grow"):   # (Take bonuses log themselves via _bonus)
				res.log.chips.append("%s on %s fires" % [Content.CHIPS[c.kind].name, c.bet])
			var tk: float = trig.get("take", 0.0) * c.value * crack
			if trig.get("per_chip", false):   # pays per permanent number chip of yours in its area
				tk *= _area_count(w, _trigger_area(trig, B, own, c.bet), c)
			if tk > 0.0:
				take += tk
				_bonus(res, c, tk, Content.CHIPS[c.kind].name.to_lower())
			var tc: int = int(trig.get("cash", 0)) * c.value * amp
			if tc > 0:
				res.cash += tc
				_event(res, "cash", c.bet, tc, Content.CHIPS[c.kind].name.to_lower(), c.kind)
			var cap: int = int(trig.get("cap", 99)) * c.copies
			if trig.has("grow") and _own_lv(c) < cap:
				_value(res, c, mini(int(trig.grow) * c.copies, cap - _own_lv(c)))
		if c.kind == "shopaholic" and w.bought > 0:   # every spin: +1 per item bought this run, per level
			var sh: float = float(w.bought) * c.value * crack
			take += sh
			_bonus(res, c, sh, "shopaholic")
		if c.kind == "black_cat" and B.is_black(pocket):
			var bc: float = Content.BLACK_CAT_BONUS * c.value * (0.5 if c.flaw == "cracked" else 1.0) * _area_count(w, B.area("black"), c)
			take += bc
			res.log.chips.append("Black Cat: black %s, +%s" % [B.label(pocket), _fmt(bc)])
			_event(res, "bonus", c.bet, bc, "black cat", c.kind)
		elif c.kind == "sentinel" and zero_hit:
			var sb: float = Content.SENTINEL_BONUS * c.value * (0.5 if c.flaw == "cracked" else 1.0)
			take += sb
			res.log.chips.append("Sentinel: +%s on the zero" % _fmt(sb))
			_event(res, "bonus", c.bet, sb, "sentinel", c.kind)
			guards.append([c.value, c.copies])
	_bonus_mods = []
	if w.square_upgrades.get(pocket, "") == "spoke":
		var idx: int = B.order.find(pocket)
		for d in [-1, 1]:
			var nb: int = B.order[(idx + d + B.order.size()) % B.order.size()]
			for c: Chip in w.chips_on(Board.straight_key(nb)):
				if not c.is_bet():
					var sp: float = c.value * w.payout_of(c.bet) * 0.5 * w.sq_level(pocket)
					take += sp
					_bonus(res, c, sp, "spoke")
	if w.square_upgrades.get(pocket, "") == "diamond":
		for c: Chip in w.chips_on(pkey):
			if not c.is_bet():
				_value(res, c, w.sq_level(pocket))
				res.log.upgrades.append("Diamond Square: %s chip grows to %d" % [c.kind, c.value])
	if w.square_upgrades.get(pocket, "") == "lamp":
		var lc: int = Content.LAMP_CASH * w.sq_level(pocket)
		res.cash += lc
		res.log.upgrades.append("Lucky Lamp on %s: +$%d" % [B.label(pocket), lc])
		_event(res, "cash", pkey, lc, "lamp")
	if zero_hit:
		for c: Chip in w.perm_chips():
			if c.flaw == "hot":
				res.log.chips.append("Hot chip on %s confiscated by the house" % c.bet)
				_event(res, "loss", c.bet, 0.0, "confiscated")
				_remove(res, w, c, "confiscated")
	for c: Chip in w.perm_chips():
		if c.kind == "mint":
			res.cash += c.value
			res.log.chips.append("Mint: +$%d" % c.value)
			_event(res, "cash", c.bet, c.value, "mint", c.kind)
		elif c.kind == "compounding" and _own_lv(c) < Content.COMPOUNDING_CAP * c.copies:
			_value(res, c, mini(c.copies, Content.COMPOUNDING_CAP * c.copies - _own_lv(c)))
			res.log.chips.append("Compounding on %s grows to %d" % [c.bet, c.value])

	# Bridge rules: one way of betting feeds another.
	var won_keys := []
	for e in res.events:
		if e.kind == "win" and e.key != "":
			won_keys.append(e.key)
	if w.has_rule("outside_connection") or w.has_rule("colour_coded"):
		for k in won_keys:
			var rule := ""
			if w.has_rule("outside_connection") and (B.bet(k).type in ["dozen", "column"]):
				rule = "outside connection"
			elif w.has_rule("colour_coded") and B.bet(k).type in Board.COLOURS:
				rule = "colour coded"
			if rule == "":
				continue
			var nums: Array = B.bet(k).numbers
			var lv := 0
			for c: Chip in w.perm_chips():
				if Board.is_straight(c.bet) and Board.straight_number(c.bet) in nums:
					lv += c.value
			lv *= w.rule_level("outside_connection" if rule == "outside connection" else "colour_coded")
			if lv > 0:
				take += lv
				res.log.rules.append("%s: +%d from number chips in %s" % [rule.capitalize(), lv, k])
				_event(res, "bonus", k, lv, rule)
	if w.has_rule("inside_track") and won_keys.any(func(k): return B.is_line_bet(k)):
		for c: Chip in w.chips_on(pkey):
			if not c.is_bet() and _own_lv(c) < Content.INSIDE_TRACK_CAP:
				_value(res, c, mini(w.rule_level("inside_track"), Content.INSIDE_TRACK_CAP - _own_lv(c)))
				res.log.rules.append("Inside Track: %s chip grows to %d" % [c.kind, c.value])
				break

	# Fuse: growth turns into score.
	for fc: Chip in w.perm_chips():
		if fc.kind == "fuse" and fc.id != w.frozen_id:
			var grown := 0
			for e in res.effects:
				if e.type == "value" and e.delta > 0 and e.id != fc.id:
					grown += e.delta
			if grown > 0:
				var fb: float = Content.FUSE_BONUS * grown * fc.value
				take += fb
				_bonus(res, fc, fb, "fuse")

	# Table condition "Spread Out": bets covering all three dozens score +25%.
	if w.condition == "regions" and take > 0.0:
		var doz := {}
		for c: Chip in felt.chips:
			if c.is_bet():
				for n in B.bet(c.bet).numbers:
					if n > 0:
						doz[B.dozen_of(n)] = true
		if doz.size() >= 3:
			take *= Content.REGIONS_MULT
			res.log.rules.append("Spread Out: x%s" % _fmt(Content.REGIONS_MULT))
			_mult(res, Content.REGIONS_MULT, "Spread Out")

	# Jackpot Bell: every miss winds it a level higher.
	for bc: Chip in w.perm_chips():
		if bc.kind == "jackpot_bell" and not bc in hits and bc.id != w.frozen_id:
			_value(res, bc, bc.copies)
	# Philosopher's Stone (mythic): every spin your lowest-level chip gains a level (two from level 8).
	for ps: Chip in w.perm_chips():
		if ps.kind == "philosophers_stone" and ps.id != w.frozen_id:
			var others: Array = w.perm_chips().filter(func(oc): return oc.id != ps.id)
			others.sort_custom(func(a, b): return a.value < b.value or (a.value == b.value and a.id < b.id))
			for oc in others.slice(0, 2 if ps.value >= 8 else 1):
				_value(res, oc, 1)
				res.log.chips.append("Philosopher's Stone: %s on %s grows to %d" % [Content.CHIPS[oc.kind].name, oc.bet, oc.value])
	# Fractal: a hit lifts every multiplier chip that scored this spin by its level count.
	if fractal > 0:
		for lst in [kings, crowns, aces]:
			for e in lst:
				e[0] += fractal
		res.log.chips.append("Fractal: multipliers +%d level%s this spin" % [fractal, "" if fractal == 1 else "s"])

	# Hall of Mirrors (mythic): every multiplier chip's bonus counts twice (more past level 4).
	var mirrors := 0.0
	for hm: Chip in w.perm_chips():
		if hm.kind == "hall_of_mirrors" and hm.id != w.frozen_id:
			mirrors += (1.0 + 0.25 * maxi(0, hm.value - 4)) * hm.copies
	# House Rules multiply the spin.
	var rule_ev0: int = res.events.size()
	if w.has_rule("red_streak"):
		if pocket > 0 and B.is_red(pocket):
			var m: float = 1.0 + Content.RED_STREAK_STEP * felt.red_streak
			if m > 1.0 and take > 0.0:
				res.log.rules.append("Red Streak x%.1f" % m)
				_mult(res, m, "Red Streak")
			take *= m
			res.red_streak = felt.red_streak + 1
		else:
			res.red_streak = 0
	if w.has_rule("thumb_on_the_rail") and w.nudged > 0 and take > 0.0:
		var tm: float = 1.0 + Content.NUDGE_MULT * w.nudged
		take *= tm
		res.log.rules.append("Thumb on the Rail: %d nudged, x%s" % [w.nudged, _fmt(tm)])
		_mult(res, tm, "Thumb on the Rail")
	if w.has_rule("cool_head") and w.nudges_left > 0 and take > 0.0:
		var ch: float = 1.0 + Content.COOL_STEP * w.nudges_left
		take *= ch
		res.log.rules.append("Cool Head: %d nudges in hand, x%s" % [w.nudges_left, _fmt(ch)])
		_mult(res, ch, "Cool Head")
	if w.has_rule("hot_hand") and pocket == felt.last_pocket and take > 0.0:
		take *= Content.HOT_HAND_MULT
		res.log.rules.append("Hot Hand: %s again! x%s" % [B.label(pocket), _fmt(Content.HOT_HAND_MULT)])
		_mult(res, Content.HOT_HAND_MULT, "Hot Hand")
	if w.has_rule("dealer_signature") and felt.last_pocket != -99 and take > 0.0 \
			and B.wheel_distance(pocket, felt.last_pocket) <= Content.SIGNATURE_RANGE:
		take *= 1.0 + Content.SIGNATURE_BONUS
		res.log.rules.append("Dealer's Signature: +50%")
		_mult(res, 1.0 + Content.SIGNATURE_BONUS, "Signature")
	for av in aces:
		if take > 0.0:
			var am: float = _mirror(_level_mult(Content.ACE_MULT, Content.ACE_STEP, av), mirrors)
			take *= am
			res.log.chips.append("Ace of Spades x%.1f" % am)
			_mult(res, am, "Ace of Spades")
	# Oro's Coin: a zero doubles the whole spin (a chip on the zero then pays 35 x2, +10 x2).
	if zero_hit and w.has_rule("oros_coin") and take > 0.0:
		take *= Content.OROS_COIN_MULT
		res.log.rules.append("Oro's Coin: the zero doubles the spin")
		_mult(res, Content.OROS_COIN_MULT, "Oro's Coin")
	if w.has_rule("crowd_pleaser") and take > 0.0:
		var on_col: int = _area_count(w, B.area(B.colour_of(pocket)) if pocket > 0 else [])
		var cpm: float = 1.0 + Content.CROWD_STEP * on_col
		if cpm > 1.0:
			take *= cpm
			res.log.rules.append("Crowd Pleaser x%.2f (%d chips on its colour)" % [cpm, on_col])
			_mult(res, cpm, "Crowd Pleaser")
	var wins: Array = res.events.filter(func(e): return e.kind == "win")
	if w.has_rule("purist") and take > 0.0 and not wins.is_empty() and wins.all(func(e): return e.label == "straight"):
		take *= 2.0
		res.log.rules.append("Purist: straight-ups only, x2")
		_mult(res, 2.0, "Purist")
	if w.has_rule("high_stakes") and take > 0.0:
		var riding := 0
		for bc: Chip in felt.chips:
			if bc.is_bet():
				riding += bc.value
		if riding >= maxi(Content.HIGH_STAKES_CHIPS, w.hoard):   # every chip of the hand down
			take *= 1.5
			res.log.rules.append("High Stakes: %d chips riding, x1.5" % riding)
			_mult(res, 1.5, "High Stakes")
	if w.has_rule("sals_whistle") and w.spin_no > 0 and w.spin_no % 3 == 0 and take > 0.0:
		take *= 1.5
		res.log.rules.append("Sal's Whistle: every 3rd spin x1.5")
		_mult(res, 1.5, "Sal's Whistle")
	if w.has_rule("double_down") and w.spin_no == 1 and take > 0.0:
		take *= 2.0
		res.log.rules.append("Double Down: the first spin scores double")
		_mult(res, 2.0, "Double Down")
	if w.has_rule("late_bloomer") and w.spin_no >= 4 and take > 0.0:
		take *= 1.5
		res.log.rules.append("Late Bloomer x1.5")
		_mult(res, 1.5, "Late Bloomer")
	if w.has_rule("last_call") and w.final_spin and take > 0.0:
		take *= 2.0
		res.log.rules.append("Last Call: the final spin scores double")
		_mult(res, 2.0, "Last Call")
	# Encore: an extra ball (past the table's usual count) scores double.
	if take > 0.0 and w.extra_ball and w.has_rule("encore"):
		take *= 2.0
		res.log.rules.append("Encore: an extra ball, x2")
		_mult(res, 2.0, "Encore")
	# Carousel: the ball landed inside the gold arc.
	if take > 0.0 and pocket in w.arc_pockets():
		take *= Content.ARC_MULT
		res.log.rules.append("Carousel: %s is in the hot arc, x%s" % [B.label(pocket), _fmt(Content.ARC_MULT)])
		_mult(res, Content.ARC_MULT, "Carousel")
	for cv in crowns:
		if take > 0.0:
			var crm: float = _mirror(_level_mult(Content.CROWN_MULT, Content.CROWN_STEP, cv), mirrors)
			take *= crm
			res.log.chips.append("Column Crown x%.2f" % crm)
			_mult(res, crm, "Column Crown")
	for kv in kings:
		if take > 0.0:
			var km: float = _mirror(_level_mult(Content.KINGMAKER_MULT, Content.KINGMAKER_STEP, kv), mirrors)
			take *= km
			res.log.chips.append("Kingmaker x%.1f" % km)
			_mult(res, km, "Kingmaker")
	for gv in guards:
		if take > 0.0:
			var gm: float = _mirror(_level_mult(Content.SENTINEL_MULT, Content.SENTINEL_STEP, gv), mirrors)
			take *= gm
			res.log.chips.append("Sentinel x%.1f" % gm)
			_mult(res, gm, "Sentinel")
	for bv in bells:
		if take > 0.0:
			var bm: float = 1.0 + Content.BELL_STEP * bv[0]
			take *= bm
			res.log.chips.append("Jackpot Bell x%s" % _fmt(bm))
			_mult(res, bm, "Jackpot Bell")
	if take > 0.0:
		for sc: Chip in w.perm_chips():
			if sc.id == w.frozen_id:
				continue
			if sc.kind == "compound":   # any win: x1.1 per level (it grows a level each table cleared)
				var cm: float = 1.0 + Content.COMPOUND_STEP * (sc.value + fractal)
				take *= cm
				res.log.chips.append("Nest Egg x%s" % _fmt(cm))
				_mult(res, cm, "Nest Egg")
			elif sc.kind == "whale" and w.hoard > 0:   # any win: +6% per chip in your hand, per level
				var whm: float = 1.0 + 0.02 * Content.HOARD_X * w.hoard * sc.value
				take *= whm
				res.log.chips.append("Whale (%d chips) x%s" % [w.hoard, _fmt(whm)])
				_mult(res, whm, "Whale")
			elif sc.kind == "gallery":   # any win: +5% per chip on the felt, per level
				var gm: float = 1.0 + 0.05 * w.perm_chips().size() * sc.value
				take *= gm
				res.log.chips.append("Gallery (%d chips) x%s" % [w.perm_chips().size(), _fmt(gm)])
				_mult(res, gm, "Gallery")
			elif sc.kind == "grand_collection":   # any win: +10% per different chip on the felt, per level
				var kinds := {}
				for pc: Chip in w.perm_chips():
					kinds[pc.kind] = true
				var gcm: float = 1.0 + Content.GRAND_COLLECTION_STEP * kinds.size() * sc.value
				take *= gcm
				res.log.chips.append("Grand Collection (%d kinds) x%s" % [kinds.size(), _fmt(gcm)])
				_mult(res, gcm, "Grand Collection")
			elif sc.kind == "war_chest" and w.purse > 0:   # any win: x(1 + cash/30) per level
				var wm: float = 1.0 + float(w.purse) / Content.WAR_CHEST_PER * sc.value
				take *= wm
				res.log.chips.append("War Chest ($%d) x%s" % [w.purse, _fmt(wm)])
				_mult(res, wm, "War Chest")
	# Lightning Rod (mythic): the ball on a struck number multiplies the spin by its level + 1.
	if take > 0.0 and pocket in felt.struck:
		for lr: Chip in w.perm_chips():
			if lr.kind == "lightning_rod" and lr.id != w.frozen_id:
				var lm: float = 1.0 + lr.value
				take *= lm
				res.log.chips.append("Lightning Rod: %s was struck, x%s" % [B.label(pocket), _fmt(lm)])
				_mult(res, lm, "Lightning Rod")
	take = _felt_readers(res, w, pocket, take)
	res.hit_streak = felt.hit_streak
	if w.has_rule("momentum"):
		if take > lost:
			var mm: float = 1.0 + Content.MOMENTUM_STEP * felt.hit_streak
			if mm > 1.0:
				take *= mm
				res.log.rules.append("Momentum x%.2f" % mm)
				_mult(res, mm, "Momentum")
			res.hit_streak = felt.hit_streak + 1
		else:
			res.hit_streak = 0
	take = _rule_levels(res, w, rule_ev0, take)   # levelled House Rules multiply again
	# The ball you threw (the Ball Bag): payout balls and engravings.
	take = _ball_payout(res, w, felt, pocket, take)
	if w.boss_is("skim") and take > 0.0:
		take *= 1.0 - Content.SKIM_CUT
		res.log.rules.append("Silk Montague skims 15%")
		_mult(res, 1.0 - Content.SKIM_CUT, "Skimmed")
	if zero_hit and w.boss_is("zero_sweep"):
		res.zero_sweep = true
		res.log.rules.append("The Sweeper sweeps a fifth of the table's Take")
	if zero_hit and w.boss_is("zero_tax"):
		res.zero_tax = true
		res.log.rules.append("Madame Oro takes her cut")

	# Take is what the spin paid minus what it cost you: hedging both colours scores nothing.
	w.red_streak = res.red_streak
	w.hit_streak = res.hit_streak
	w.last_pocket = pocket
	# Second Wind: the first straight-up hit at a table earns a ball.
	if w.has_rule("second_wind") and not w.second_wind_used and res.events.any(func(e): return e.kind == "win" and e.label == "straight"):
		res.respins += w.rule_level("second_wind")
		w.second_wind_used = true
		res.log.rules.append("Second Wind: a straight-up hit, +1 ball")
		_event(res, "push", pkey, 0.0, "second wind +1 ball")
	# Standing Ovation: an extra ball earns another (once a table).
	if w.has_rule("standing_ovation") and w.extra_ball and not w.ovation_used:
		res.respins += w.rule_level("standing_ovation")
		w.ovation_used = true
		res.log.rules.append("Standing Ovation: an extra ball, +1 ball")
	# Wind-Up: every respin earned winds it a level tighter.
	var turns: int = res.respins + w.nudged   # every nudge too
	if turns > 0:
		for wc: Chip in w.perm_chips():
			if wc.kind == "wind_up" and _own_lv(wc) < Content.WIND_UP_CAP * wc.copies:
				_value(res, wc, mini(turns * wc.copies, Content.WIND_UP_CAP * wc.copies - _own_lv(wc)))
				res.log.chips.append("Wind-Up on %s grows to %d" % [wc.bet, wc.value])
	if w.has_rule("velvet_rope"):
		res.bonus += Content.VELVET_ROPE_CHIPS * w.rule_level("velvet_rope")
		res.log.rules.append("Velvet Rope: +%d wild chip next spin" % (Content.VELVET_ROPE_CHIPS * w.rule_level("velvet_rope")))
	if w.has_rule("accountants_book") and res.events.any(func(e): return e.kind == "win" and e.key != "" and B.is_outside(e.key)):
		var ab: int = w.rule_level("accountants_book")
		res.cash += ab
		res.log.rules.append("Accountant's Book: +$%d" % ab)
		_event(res, "cash", "", ab, "accountant's book")
	if w.has_rule("bankroll"):
		res.bonus += w.rule_level("bankroll")
		res.log.rules.append("Bankroll: +%d wild chip next spin" % w.rule_level("bankroll"))
	if w.has_rule("rainy_day") and take - lost <= 0.0:
		var rd: int = Content.RAINY_DAY_CASH * w.rule_level("rainy_day")
		res.cash += rd
		res.log.rules.append("Rainy Day Fund: +$%d" % rd)
		_event(res, "cash", "", rd, "rainy day")
	if w.has_rule("big_spender") and take - lost >= 50.0:
		var bs: int = 3 * w.rule_level("big_spender")
		res.cash += bs
		res.log.rules.append("Big Spender: +$%d" % bs)
		_event(res, "cash", "", bs, "big spender")
	if w.has_rule("insurance") and biggest_loss > 0:
		biggest_loss = mini(lost, biggest_loss * w.rule_level("insurance"))   # each level covers one more such loss
		lost -= biggest_loss
		res.log.rules.append("Insurance: the %d-chip loss doesn't count" % biggest_loss)
		_event(res, "refund", "", biggest_loss, "insurance")
	lost = _ball_after(res, w, take, lost)
	take = minf(take, 1e300)   # past this the numbers are infinite in all but name
	res.gross = take
	res.lost = lost
	res.take = maxf(0.0, take - lost)
	if lost > 0 and take > 0.0:
		res.log.base.append("Net of %d lost: %s" % [lost, _fmt(res.take)])
	for dc in dops:   # the Doppelganger goes back to being itself
		dc.kind = "doppelganger"
	for sc in w.chips:   # set levels were for this spin only
		if set_boost.has(sc.id):
			sc.value = maxi(1, sc.value - set_boost[sc.id])
	w.hold_perms(false)
	return res


## Chips that read the rest of your felt and multiply the spin: Crescendo (how many of your
## chips scored), Block Party (how many sit near the ball on the wheel), True Colours (all your
## number chips on one colour).
static func _felt_readers(res: Dictionary, w: Felt, pocket: int, take: float) -> float:
	if take <= 0.0:
		return take
	var B: Board = w.board
	for sc: Chip in w.perm_chips():
		if sc.id == w.frozen_id:
			continue
		var m := 1.0
		var why := ""
		match sc.kind:
			"crescendo":
				var kinds := {}
				for e in res.events:
					if e.kind in ["win", "bonus"] and Content.CHIPS.has(e.get("chip", "")):
						kinds[e.chip] = true
				if not kinds.is_empty():
					m = 1.0 + Content.CRESCENDO_STEP * mini(kinds.size(), Content.CRESCENDO_CAP) * sc.value
					why = "Crescendo"
			"block_party":
				var nums := {}   # distinct numbers of yours near the ball (a pile counts once)
				for oc: Chip in w.perm_chips():
					if Board.is_straight(oc.bet) and B.wheel_distance(Board.straight_number(oc.bet), pocket) <= Content.BLOCK_RANGE:
						nums[Board.straight_number(oc.bet)] = true
				var near: int = mini(nums.size(), Content.BLOCK_CAP)
				if near > 0:
					m = 1.0 + Content.BLOCK_STEP * near * sc.value
					why = "Block Party"
			"packed_house":
				if pocket > 0:
					var crowd: int = _touching(w, pocket)
					for oc: Chip in w.perm_chips():
						if oc.bet == Board.straight_key(pocket) and oc.id != w.frozen_id:
							crowd += oc.copies
					if crowd > 0:
						m = pow(1.0 + Content.PACKED_STEP + Content.PACKED_LEVEL_STEP * (sc.value - 1), mini(crowd, Content.PACKED_CAP))
						why = "Packed House (%d)" % crowd
			"true_colours":
				var seen := {}
				var count := 0
				for oc: Chip in w.perm_chips():
					if Board.is_straight(oc.bet) and Board.straight_number(oc.bet) > 0:
						seen[B.colour_of(Board.straight_number(oc.bet))] = true
						count += 1
				if count >= 2 and seen.size() == 1:
					m = 1.0 + Content.TRUE_COLOURS_STEP * sc.value
					why = "True Colours"
		if m > 1.0:
			if sc.flaw == "cracked":
				m = 1.0 + (m - 1.0) * 0.5
			take *= m
			res.log.chips.append("%s: x%s" % [why, _fmt(m)])
			_mult(res, m, why)
			res.events[-1].chip = sc.kind
	return take


## The ball being thrown (felt.ball, see core/balls.gd): payout balls and engravings change
## what this pocket pays. Flat bonuses first, then multipliers. Multi balls' extra pockets are
## scored afterwards by Balls.apply().
static func _ball_payout(res: Dictionary, w: Felt, felt, pocket: int, take: float) -> float:
	var ball: Dictionary = w.ball
	if ball.is_empty():
		return take
	var B: Board = w.board
	var kind: String = ball.get("kind", "ivory")
	var eng: String = ball.get("eng", "")
	# Flat bonuses.
	if eng == "seven" and pocket in Content.SEVENS:
		var sb: float = Content.SEVEN_BONUS * w.flat_scale
		take += sb
		res.log.rules.append("Sevens Charm: %s, +%s" % [B.label(pocket), _fmt(sb)])
		_event(res, "bonus", Board.straight_key(pocket), sb, "lucky seven", "ball")
	if eng == "rabbit":
		for c: Chip in felt.chips:
			if c.is_bet() and Board.is_straight(c.bet):
				var n := Board.straight_number(c.bet)
				if n != pocket and B.wheel_distance(n, pocket) == 1:
					var rb: float = c.value * w.payout_of(c.bet) * Content.RABBIT_SHARE
					take += rb
					res.log.rules.append("Rabbit's Foot: %s just missed, +%s" % [B.label(n), _fmt(rb)])
					_event(res, "bonus", c.bet, rb, "rabbit's foot", "ball")
	if eng == "golden_touch":
		var here: Array = felt.perm_chips().filter(func(c): return c.bet == Board.straight_key(pocket))
		if not here.is_empty():
			var gt: float = Content.GOLDEN_TOUCH * here.size() * w.flat_scale
			take += gt
			res.log.rules.append("Golden Touch: %d chips on %s, +%s" % [here.size(), B.label(pocket), _fmt(gt)])
			_event(res, "bonus", Board.straight_key(pocket), gt, "golden touch", "ball")
	if eng == "lucky_zero" and B.is_zero(pocket):
		var lz: float = Content.LUCKY_ZERO_TAKE * w.flat_scale
		take += lz
		res.log.rules.append("Lucky Zero: +%s" % _fmt(lz))
		_event(res, "bonus", Board.straight_key(pocket), lz, "lucky zero", "ball")
	if eng == "straight_shooter":
		for e in res.events.duplicate():
			if e.kind == "win" and e.label == "straight" and not e.get("post", false):
				take += e.amount
				res.log.rules.append("Straight Shooter: %s pays double, +%s" % [e.key, _fmt(e.amount)])
				_event(res, "bonus", e.key, e.amount, "straight shooter", "ball")
	if eng == "gilded_ball":
		var best = null
		for c: Chip in w.perm_chips():
			if c.bet == Board.straight_key(pocket) and (best == null or c.value > best.value):
				best = c
		if best != null:
			_value(res, best, 1)
			res.log.rules.append("Gilded Ball: %s on %s gains a level" % [best.kind, B.label(pocket)])
	var chalk: int = int(ball.get("chalk_at", -99))
	if chalk != -99 and B.wheel_distance(chalk, pocket) <= Content.CHALK_RANGE:
		var cb: float = Content.CHALK_BONUS * w.flat_scale
		take += cb
		res.chalk_hit = true
		res.log.rules.append("Chalk Mark: near the chalk on %s, +%s" % [B.label(chalk), _fmt(cb)])
		_event(res, "bonus", "", cb, "chalk mark", "ball")
	if take <= 0.0:
		return take
	# Multipliers.
	var m := 1.0
	var why := ""
	match kind:
		"gold":
			m = 1.5
			why = "Gold Ball"
		"glass":
			m = 3.0
			why = "Glass Ball"
		"avalanche":
			var k: int = maxi(0, w.spin_no - 1)
			if k > 0:
				m = 1.0 + Content.SNOWBALL_STEP * k
				why = "Avalanche (%d throws in)" % k
	if m != 1.0:
		take *= m
		res.log.rules.append("%s: x%s" % [why, _fmt(m)])
		_mult(res, m, why)
	var em := 1.0
	var ewhy := ""
	match eng:
		"number":
			if pocket == int(ball.get("num", -1)):
				em = Content.NUMBER_MULT
				ewhy = "Engraved %s" % B.label(pocket)
		"red_lacquer", "black_lacquer":
			if not B.is_zero(pocket):
				var want_red: bool = eng == "red_lacquer"
				em = Content.LACQUER_UP if B.colour_of(pocket) == ("red" if want_red else "black") else Content.LACQUER_DOWN
				ewhy = "Red Lacquer" if want_red else "Black Lacquer"
		"kiss":
			em = Content.KISS_FIRST if w.spin_no == 1 else Content.KISS_MULT
			ewhy = "Kissed for Luck"
		"compound":
			var cw: int = int(ball.get("wins", 0))
			if cw > 0:
				em = 1.0 + Content.ENCH_COMPOUND_STEP * cw
				ewhy = "Veteran (%d wins)" % cw
		"infinity":
			var iw: int = int(ball.get("wins", 0))
			if iw > 0:
				em = pow(Content.INFINITY_STEP, iw)
				ewhy = "Infinity (%d wins)" % iw
		"fever":
			em = pow(Content.FEVER_MULT, 1 + mini(Content.FEVER_MAX - 1, w.hit_streak))
			ewhy = "Fever" + (" x%d" % (w.hit_streak + 1) if w.hit_streak > 0 else "")
		"echo":
			em = Content.ECHO_MULT
			ewhy = "Reverb"
		"on_fire":
			if not ball.get("doused", false):
				var heat: int = int(ball.get("heat", 0))
				em = Content.FIRE_MULT + Content.FIRE_STEP * heat
				ewhy = "On Fire" + (" (%d hot)" % heat if heat > 0 else "")
		"crowd":
			var near := 0
			if pocket > 0:
				for c: Chip in felt.perm_chips():
					if Board.is_straight(c.bet) and Board.straight_number(c.bet) in B.neighbours(pocket):
						near += 1
			if near > 0:
				em = pow(Content.ENCH_CROWD_STEP, near)
				ewhy = "Crowd Favourite (%d)" % near
		"royal":
			var nm: int = res.events.filter(func(e): return e.kind == "mult").size()
			if nm > 0:
				em = pow(Content.ROYAL_MULT, nm)
				ewhy = "Royal (%d multipliers)" % nm
		"jackpot_charm":
			var sh: bool = res.events.any(func(e): return e.kind == "win" and e.label == "straight" and e.get("chip", "") == "bet")
			em = Content.CHARM_STRAIGHT if sh else Content.CHARM_MULT
			ewhy = "Jackpot Charm"
	if em != 1.0:
		take *= em
		res.log.rules.append("%s: x%s" % [ewhy, _fmt(em)])
		_mult(res, em, ewhy)
	return take


## The ball's effects once the losses are known: the Bomb Ball doubles them; Lucky, Piggy and
## House Crest pay cash. Returns the (possibly doubled) loss.
static func _ball_after(res: Dictionary, w, take: float, lost: int) -> int:
	var ball: Dictionary = w.ball
	if ball.is_empty():
		return lost
	var kind: String = ball.get("kind", "ivory")
	if kind == "bomb" and lost > 0:
		res.log.rules.append("Bomb Ball: losing bets lose double (-%d)" % lost)
		_event(res, "loss", "", -lost, "bomb ball", "ball")
		lost *= 2
	if kind == "lucky":
		res.cash += Content.LUCKY_BALL_CASH
		res.log.rules.append("Lucky Ball: +$%d" % Content.LUCKY_BALL_CASH)
		_event(res, "cash", "", Content.LUCKY_BALL_CASH, "lucky ball")
	if kind == "piggy" and take - lost > 0.0 and int(ball.get("piggy", 0)) > 0:
		var pg: int = int(ball.piggy)
		res.cash += pg
		res.piggy_paid = pg
		res.log.rules.append("Piggy Ball breaks open: +$%d" % pg)
		_event(res, "cash", "", pg, "piggy ball")
	if ball.get("eng", "") == "midas":
		var mw: int = res.events.filter(func(e): return e.kind == "win" and e.get("chip", "") == "bet").size()
		if mw > 0:
			res.cash += mw * Content.MIDAS_CASH
			res.log.rules.append("Midas: +$%d" % (mw * Content.MIDAS_CASH))
			_event(res, "cash", "", mw * Content.MIDAS_CASH, "midas")
	if ball.get("eng", "") == "lucky_zero" and w.board.is_zero(res.pocket):
		res.cash += Content.LUCKY_ZERO_CASH
		_event(res, "cash", "", Content.LUCKY_ZERO_CASH, "lucky zero")
	if ball.get("eng", "") == "crest":
		var wins: int = res.events.filter(func(e): return e.kind == "win" and e.get("chip", "") == "bet").size()
		if wins > 0:
			res.cash += wins
			res.log.rules.append("House Crest: +$%d" % wins)
			_event(res, "cash", "", wins, "house crest")
	return lost


## Rebuild a spin's Take from its events alone, in the order they happened: wins and bonuses add,
## multipliers multiply what's built so far, losses come off at the end (refunds give some back),
## a Twin Ball wheel's second ball builds separately, and "post" steps (a split ball's share,
## its extra pockets, the Twin x3) act on the finished Take. The table's count follows exactly
## this, so what it shows always adds up to the Take.
static func replay(res: Dictionary) -> float:
	var g := 0.0
	var g1 := 0.0
	var lost := 0.0
	var post := []
	for e in res.get("events", []):
		if e.get("post", false):
			post.append(e)
			continue
		match e.kind:
			"win", "bonus":
				g += e.amount
			"mult":
				g *= e.amount
			"loss":
				lost += -e.amount
			"refund":
				lost -= e.amount
			"ball2":   # (older saves' replays)
				g1 += g
				g = 0.0
	var take: float = maxf(0.0, g1 + g - maxf(0.0, lost))
	for e in post:
		if e.kind == "mult":
			take *= e.amount
		elif e.kind in ["win", "bonus"]:
			take += e.amount
	return take


## Scoring events in resolution order, for the UI's count-up.
##   kind: win | bonus | loss | push | cash | mult
## chip: the chip kind that scored it ("bet" for betting chips), for the run summary.
static func _event(res: Dictionary, kind: String, key: String, amount: float, label: String, chip: String = "") -> void:
	res.events.append({"kind": kind, "key": key, "amount": amount, "label": label, "chip": chip})


## Does a trigger chip (Content.CHIPS[...].trigger) fire on this pocket?
static func _triggered(t: Dictionary, B, own: int, pocket: int, covered: bool) -> bool:
	match t.on:
		"every":
			return true
		"hit":
			return covered
		"near":   # on it, or on a number touching it
			return covered or (own != -99 and pocket in B.neighbours(own))
		"miss":
			return not covered
		"zero":
			return B.is_zero(pocket)
		"by_zero":   # a zero, or a number touching one
			return B.is_zero(pocket) or B.neighbours(pocket).any(func(n): return B.is_zero(n))
		"odd":
			return pocket > 0 and pocket % 2 == 1
		"even":
			return pocket > 0 and pocket % 2 == 0
		"low":
			return pocket > 0 and pocket <= B.numbers / 2
		"high":
			return pocket > B.numbers / 2
		"set":
			return pocket in t.arg
	if own == -99 or pocket == own:  # the chip isn't on a single number (or it hit outright)
		return false
	match t.on:
		"dozen":
			return pocket > 0 and B.dozen_of(pocket) == B.dozen_of(own)
		"column":
			return pocket > 0 and Board.grid_row(pocket) == Board.grid_row(own)
		"grid":
			return pocket in B.neighbours(own)
		"wheel":
			return B.wheel_distance(own, pocket) <= int(t.arg)
		"digit":
			return pocket > 0 and pocket % 10 == own % 10
		"opposite":
			return B.wheel_distance(own, pocket) >= B.order.size() / 2 - 1   # straight across, or a pocket to either side
	return false


## How many of your permanent chips sit on single numbers in `nums` (zeros never count).
## `me`: the chip asking, which always counts itself once (so a lone chip still pays its base).
static func _area_count(w: Felt, nums: Array, me = null) -> int:
	var n := 0
	var counted_me := false
	for c: Chip in w.perm_chips():
		if Board.is_straight(c.bet):
			var v := Board.straight_number(c.bet)
			if v > 0 and v in nums:
				n += 1
				if me != null and c.id == me.id:
					counted_me = true
	if me != null and not counted_me:
		n += 1
	return n


## The numbers a per-chip trigger counts over: its half, set, dozen, column, digit or box.
static func _trigger_area(t: Dictionary, B, own: int, bet: String) -> Array:
	var all: Array = range(1, B.numbers + 1)
	match t.on:
		"odd":
			return all.filter(func(n): return n % 2 == 1)
		"even":
			return all.filter(func(n): return n % 2 == 0)
		"low":
			return all.filter(func(n): return n <= B.numbers / 2)
		"high":
			return all.filter(func(n): return n > B.numbers / 2)
		"set":
			return t.arg
		"dozen":
			return all.filter(func(n): return own > 0 and B.dozen_of(n) == B.dozen_of(own))
		"column":
			return all.filter(func(n): return own > 0 and Board.grid_row(n) == Board.grid_row(own))
		"digit":
			return all.filter(func(n): return own > 0 and n % 10 == own % 10)
	return B.bet(bet).numbers


## The modifiers behind the win event just added: the count lists each one on its own line.
## `base` is what the bet paid before them; base + every step's `d` = the event's amount.
static func _attach_steps(res: Dictionary, steps: Array) -> void:
	if steps.is_empty():
		return
	var e: Dictionary = res.events[-1]
	var sum := 0.0
	for st in steps:
		sum += st.d
	e.steps = steps
	e.base = e.amount - sum


## Multipliers acting on the bonuses the chip being scored pays (Amplifier, a cracked flaw):
## [label, icon, factor]. Set per chip in the bonus pass, empty everywhere else.
static var _bonus_mods: Array = []


static func _bonus(res: Dictionary, c, amount: float, label: String) -> void:
	res.log.chips.append("%s on %s: +%s" % [label.capitalize(), c.bet, _fmt(amount)])
	_event(res, "bonus", c.bet, amount, label, c.kind)
	if not _bonus_mods.is_empty() and amount != 0.0:
		var m := 1.0
		for bm in _bonus_mods:
			m *= bm[2]
		var cur: float = amount / m
		var steps := []
		for bm in _bonus_mods:
			cur = _times(steps, cur, bm[2], bm[0], bm[1])
		_attach_steps(res, steps)


static func _mult(res: Dictionary, m: float, label: String) -> void:
	res.events.append({"kind": "mult", "key": "", "amount": m, "label": label})


## Average over every pocket on the wheel.
##   take: expected score per spin (net of that spin's losses, floored at 0)
##   net:  expected (payouts + stake returned - stakes); a plain bet reads exactly -zeros/pockets
static func expected_value(felt) -> Dictionary:
	var t := 0.0
	var g := 0.0
	var s := 0.0
	var cash := 0.0
	for p in felt.board.pockets:
		var q: float = felt.pocket_chance(p)
		var r := resolve_spin(felt, p)
		t += r.take * q
		g += r.gross * q
		s += r.stack * q
		cash += r.cash * q
	return {"take": t, "net": (g + s) - felt.bet_stakes(), "cash": cash}


## Twin Ball: two balls drop on one layout. Ball 1 resolves as usual; ball 2 resolves on the
## felt it left behind, with the same bets put back down. A bet wins if either ball hits it
## (twice if both do); a stake is only ever charged once; both balls in one pocket is x3.
static func resolve_twin(felt, p1: int, p2: int) -> Dictionary:
	var r1 := resolve_spin(felt, p1)
	var f2 = r1.felt_after.copy()
	f2.ball = {}   # the bag's ball is ball 1; ball 2 is plain
	for c in felt.bet_chips():
		if f2.find(c.id) == null:
			f2.chips.append(c.copy())
	var r2 := resolve_spin(f2, p2)
	if felt.boss_is("one_ball"):   # The Twins: only the better ball counts for you
		var best: Dictionary = (r1 if r1.take >= r2.take else r2).duplicate()
		best.pocket = r1.pocket
		best.pocket2 = r2.pocket
		best.log.rules.append("The Twins: only the better ball counts")
		return best
	return combine_twin(felt, r1, r2)


## Several balls in one spin, scored together: every ball's base Take (its wins and bonuses,
## before multipliers) is added first, then every multiplier that fired on any ball applies once
## (at its biggest) to the lot. `parts`: [{res, share, label}], the landing ball first.
## Returns {events (base events scaled to their shares, a divider per extra ball, then the merged
## multipliers), base, m}. Losses are left to the caller.
static func pool_balls(parts: Array, losses_from_all: bool) -> Dictionary:
	var events := []
	var base := 0.0
	var mult_of := {}    # label -> biggest factor
	var mult_ev := {}    # label -> its event (first seen)
	var order := []
	for i in range(parts.size()):
		var r: Dictionary = parts[i].res
		var share: float = parts[i].share
		var raw := 0.0
		var m := 1.0
		for e in r.events:
			if e.get("post", false):
				continue
			if e.kind in ["win", "bonus"]:
				raw += e.amount
			elif e.kind == "mult":
				m *= e.amount
		var b: float = (r.gross / m if m > 0.0 else 0.0) * share
		base += b
		var k: float = b / raw if raw > 0.0 else 0.0
		if i > 0:
			events.append({"kind": "divider", "key": "", "amount": 0.0, "label": str(parts[i].get("label", "next ball")), "chip": ""})
		for e in r.events:
			if e.get("post", false):
				continue
			match e.kind:
				"win", "bonus":
					var e2: Dictionary = e.duplicate()
					e2.amount = e.amount * k
					if e2.amount > 0.0:
						events.append(e2)
				"mult":
					var lb: String = e.label
					if not mult_of.has(lb):
						order.append(lb)
						mult_ev[lb] = e.duplicate()
						mult_of[lb] = e.amount
					else:
						mult_of[lb] = maxf(mult_of[lb], e.amount)
				"loss", "refund":
					if i == 0 or losses_from_all:
						events.append(e)
				_:
					if i == 0 or losses_from_all:
						events.append(e)
	var mm := 1.0
	for lb in order:
		var me: Dictionary = mult_ev[lb]
		me.amount = mult_of[lb]
		mm *= me.amount
		events.append(me)
	return {"events": events, "base": base, "m": mm}


## Merge two balls' results into one spin (see resolve_twin). The odds also use it, with the
## balls resolved independently.
static func combine_twin(felt, r1: Dictionary, r2: Dictionary) -> Dictionary:
	var l1 := _losses(r1)
	var l2 := _losses(r2)
	var keys := {}
	for k in l1:
		keys[k] = true
	for k in l2:
		keys[k] = true
	var refund := 0
	for k in keys:
		var a: int = l1.get(k, 0)
		var b: int = l2.get(k, 0)
		refund += mini(a, b) if a > 0 and b > 0 else maxi(a, b)
	# A bet back to the stack on both balls only comes back once.
	var back2 := _returned(r2)
	var stack_fix := 0
	for k in _returned(r1):
		if back2.has(k):
			stack_fix += felt.bet_value_on(k)
	var res: Dictionary = r2.duplicate()
	res.pocket = r1.pocket
	res.pocket2 = r2.pocket
	# Both balls' Take first, then every multiplier once (see pool_balls).
	var pooled := pool_balls([{"res": r1, "share": 1.0}, {"res": r2, "share": 1.0, "label": "second ball"}], true)
	res.events = pooled.events
	if refund > 0:
		res.events.append({"kind": "refund", "key": "", "amount": refund, "label": "charged once", "chip": ""})
	res.effects = r1.effects + r2.effects
	res.log = {}
	for st in STAGES:
		res.log[st] = r1.log[st] + r2.log[st]
	res.stack = r1.stack + r2.stack - stack_fix
	res.bonus = r1.get("bonus", 0) + r2.get("bonus", 0)
	res.cash = r1.cash + r2.cash
	res.respins = r1.respins + r2.respins
	res.zero_tax = r1.zero_tax or r2.zero_tax
	res.gross = pooled.base * pooled.m
	res.lost = maxi(0, r1.lost + r2.lost - refund)
	var take: float = maxf(0.0, res.gross - res.lost)
	if r1.pocket == r2.pocket and take > 0.0:
		take *= Content.TWIN_MULT
		res.log.rules.append("TWIN! Both balls in %s: x%s" % [felt.board.label(r1.pocket), _fmt(Content.TWIN_MULT)])
		_mult(res, Content.TWIN_MULT, "Twin")
		res.events[-1].post = true
	res.take = take
	return res


## Betting chips lost on one ball, by spot.
static func _losses(r: Dictionary) -> Dictionary:
	var out := {}
	for e in r.events:
		if e.kind == "loss" and e.key != "":
			out[e.key] = out.get(e.key, 0) + int(-e.amount)
	return out


## Spots whose betting chips went back to the stack on one ball (won or pushed).
static func _returned(r: Dictionary) -> Dictionary:
	var out := {}
	for e in r.events:
		if (e.kind == "win" and e.get("chip", "") == "bet") or (e.kind == "push" and e.key != "" and e.label != "second wind +1 ball"):
			out[e.key] = true
	return out


static func log_lines(res: Dictionary) -> Array:
	var out := []
	for s in STAGES:
		for line in res.log[s]:
			out.append("[%s] %s" % [s, line])
	return out


## Score one covering chip: base payout, then felt upgrades, then Thirteen.
## The Cardsharp: a chip on the number that hit last spin is marked and can't score.
static func _marked(w: Felt, c: Chip) -> bool:
	return w.boss_is("marked") and w.last_pocket > 0 and Board.is_straight(c.bet) and Board.straight_number(c.bet) == w.last_pocket


static func _score(w: Felt, c: Chip, b: Dictionary, pocket: int, res: Dictionary, steps: Array = []) -> float:
	# `steps` collects every modifier as its own line for the count: {label, icon, d (Take it
	# adds), tag ("+1x", "x2")}. The base line's d plus every step's d adds up to the result.
	var B: Board = w.board
	var straight: bool = b.type == "straight"
	var payout: float = w.payout_of(b.key)
	var up: String = w.square_upgrades.get(pocket, "")
	var base: float = c.value * payout
	res.log.base.append("%s x%d on %s pays %s:1 = %s" % [c.kind, c.value, c.bet, _fmt(payout), _fmt(base)])
	var v: float = c.value
	if straight and up == "gilded":
		var add: float = payout * (8.0 / 7.0 - 1.0) * w.sq_level(pocket)
		payout += add
		steps.append({"label": "Gilded Number", "icon": "gilded", "d": v * add, "tag": "%s:1" % _fmt(payout)})
		res.log.upgrades.append("Gilded %s: pays %s:1" % [B.label(pocket), _fmt(payout)])
	if w.bet_upgrades.get(c.bet, "") == "hot":
		var hb: int = w.bet_level(c.bet)
		payout += 1.0 * hb
		steps.append({"label": _lv("Hot Box", hb), "icon": "hot", "d": v * hb, "tag": "+%dx" % hb})
		res.log.upgrades.append("Hot %s: +1x" % c.bet)
	for om: Chip in w.chips_on(c.bet):
		if om.kind == "odds_maker" and om.id != w.frozen_id:
			payout += Content.ODDS_STEP * om.value
			steps.append({"label": "Odds Maker", "icon": "odds_maker", "d": v * Content.ODDS_STEP * om.value, "tag": "+%sx" % _fmt(Content.ODDS_STEP * om.value)})
			res.log.chips.append("Odds Maker on %s: +%s" % [c.bet, _fmt(Content.ODDS_STEP * om.value)])
	if w.has_rule("house_odds") and B.is_outside(c.bet) and b.type != "sector":
		var boxes := 0
		for bc: Chip in w.perm_chips():
			if "box" in Content.tags_of(bc.kind):
				boxes += 1
		if boxes >= 3:
			var hl: int = w.rule_level("house_odds")
			payout += 1.0 * hl
			steps.append({"label": _lv("House Odds", hl), "icon": "house_odds", "d": v * hl, "tag": "+%dx" % hl})
			res.log.rules.append("House Odds: %s pays +1x" % c.bet)
	if w.has_rule("satin_gloves") and b.type in ["red", "black", "odd", "even", "low", "high"]:
		var sl: int = w.rule_level("satin_gloves")
		payout += 0.5 * sl
		steps.append({"label": _lv("Satin Gloves", sl), "icon": "satin_gloves", "d": v * 0.5 * sl, "tag": "+%sx" % _fmt(0.5 * sl)})
		res.log.rules.append("Satin Gloves: %s pays 1.5:1" % c.bet)
	var bu: String = w.bet_upgrades.get(c.bet, "")
	var bl: int = w.bet_level(c.bet)
	if bu == "gold_trim":
		payout += 0.5 * bl
		res.cash += bl
		steps.append({"label": "%s (+$%d)" % [_lv("Gold Trim", bl), bl], "icon": "gold_trim", "d": v * 0.5 * bl, "tag": "+%sx" % _fmt(0.5 * bl)})
		res.log.upgrades.append("Gold Trim %s: +0.5x and +$1" % c.bet)
	elif bu == "lucky_colour":
		payout += 1.0 * bl
		steps.append({"label": _lv("Lucky Colour", bl), "icon": "lucky_colour", "d": v * bl, "tag": "+%dx" % bl})
		res.log.upgrades.append("Lucky Colour %s pays 2:1" % c.bet)
	if w.has_rule("corner_office") and b.type == "corner":
		var col: int = w.rule_level("corner_office")
		payout += 2.0 * col
		steps.append({"label": _lv("Corner Office", col), "icon": "corner_office", "d": v * 2.0 * col, "tag": "+%dx" % (2 * col)})
		res.log.rules.append("Corner Office: %s +2x" % c.bet)
	if w.has_rule("high_society") and b.type in ["column", "dozen"]:
		var hsl: int = w.rule_level("high_society")
		payout += 1.0 * hsl
		steps.append({"label": _lv("High Society", hsl), "icon": "high_society", "d": v * hsl, "tag": "+%dx" % hsl})
		res.log.rules.append("High Society: %s +1x" % c.bet)
	if w.has_rule("split_decision") and b.type in Board.LINE_TYPES:
		var sdl: int = w.rule_level("split_decision")
		payout += 1.0 * sdl
		steps.append({"label": _lv("Split Decision", sdl), "icon": "split_decision", "d": v * sdl, "tag": "+%dx" % sdl})
		res.log.rules.append("Split Decision: %s +1x" % c.bet)
	var amount: float = c.value * payout
	if not c.is_bet():
		amount = _crowd(w, c, b, steps, amount)
	if b.type in Board.LINE_TYPES and up == "cornerstone":
		amount = _times(steps, amount, 2.0 + 0.5 * (w.sq_level(pocket) - 1), _lv("Cornerstone", w.sq_level(pocket)), "cornerstone")
		res.log.upgrades.append("Cornerstone %s: x2" % B.label(pocket))
	if bu == "fat_box":
		var fb: float = 2.0 * c.value * bl
		amount += fb
		steps.append({"label": _lv("Fat Box", bl), "icon": "fat_box", "d": fb, "tag": "+%d" % int(fb)})
		res.log.upgrades.append("Fat Box %s: +%d" % [c.bet, int(fb)])
	elif bu == "repeat_box" and w.last_pocket in b.numbers:
		amount = _times(steps, amount, 2.0 + 0.5 * (w.bet_level(c.bet) - 1), _lv("Repeat Box", w.bet_level(c.bet)), "repeat_box")
		res.log.upgrades.append("Repeat Box %s: same box again, x2" % c.bet)
	if w.has_rule("veterans") and not c.is_bet() and c.value >= 3:
		amount = _times(steps, amount, pow(1.5, w.rule_level("veterans")), _lv("Old Timers", w.rule_level("veterans")), "veterans")
		res.log.rules.append("Old Timers: level %d chip x1.5" % c.value)
	if w.has_rule("high_rise") and not c.is_bet() and c.value >= Content.HIGH_RISE_LEVEL:
		amount = _times(steps, amount, pow(2.0, w.rule_level("high_rise")), _lv("High Rise", w.rule_level("high_rise")), "high_rise")
		res.log.rules.append("High Rise: level %d chip x2" % c.value)
	if up == "sweet_spot":
		amount = _times(steps, amount, 1.5 + 0.25 * (w.sq_level(pocket) - 1), _lv("Sweet Spot", w.sq_level(pocket)), "sweet_spot")
		res.log.upgrades.append("Sweet Spot %s: x1.5" % B.label(pocket))
	if w.has_rule("black_tie") and straight and B.is_black(pocket):
		amount = _times(steps, amount, pow(1.5, w.rule_level("black_tie")), _lv("Black Tie", w.rule_level("black_tie")), "black_tie")
		res.log.rules.append("Black Tie: black %s x1.5" % B.label(pocket))
	if w.has_rule("sevens") and straight and pocket > 0 and "7" in B.label(pocket):
		amount = _times(steps, amount, pow(2.0, w.rule_level("sevens")), _lv("Lucky Sevens", w.rule_level("sevens")), "sevens")
		res.log.rules.append("Lucky Sevens: %s x2" % B.label(pocket))
	if c.flaw == "cracked":
		amount = _times(steps, amount, 0.5, "Cracked", "")
		res.log.chips.append("Cracked chip on %s scores half" % c.bet)
	if straight and up == "double_felt":
		amount = _times(steps, amount, 2.0 + 0.5 * (w.sq_level(pocket) - 1), _lv("Double Felt", w.sq_level(pocket)), "double_felt")
		res.log.upgrades.append("Double Felt: x2")
	if w.hot_square != "" and c.bet == w.hot_square:   # the Hot Square Trick
		amount = _times(steps, amount, Content.HOT_SQUARE_MULT, "Hot Square", "")
		res.log.rules.append("Hot Square %s: x%s" % [c.bet, _fmt(Content.HOT_SQUARE_MULT)])
	if w.has_rule("thirteen") and straight and B.numbers >= 13:
		if pocket == 13:
			res.log.rules.append("Thirteen: cursed, pays nothing")
			steps.append({"label": "Thirteen: cursed", "icon": "thirteen", "d": -amount, "tag": "x0"})
			return 0.0
		if 13 in B.neighbours(pocket):
			amount = _times(steps, amount, pow(2.0, w.rule_level("thirteen")), _lv("Thirteen's neighbour", w.rule_level("thirteen")), "thirteen")
			res.log.rules.append("Thirteen's neighbour: x2")
	return amount


## A permanent chip's build-up bonuses: its level compounds and every other chip of yours on
## the same spot (a stack) lifts it, wherever it sits (a number, a line or an outside box); on a
## number the chips touching it (the neighbourhood) lift it too, and a Tall Stack lifts the whole
## stack. Each is its own line in the count.
static func _crowd(w: Felt, c: Chip, b: Dictionary, steps: Array, amount: float) -> float:
	var straight: bool = b.type == "straight"
	if c.value > Content.COMPOUND_FROM:
		amount = _times(steps, amount, pow(Content.LEVEL_COMPOUND, mini(c.value - Content.COMPOUND_FROM, LEVEL_CAP)), "Level %d compounds" % c.value, c.kind)
	var n := Board.straight_number(c.bet)
	var here := 0
	var towers := []
	for o: Chip in w.perm_chips():
		if o.bet != c.bet or o.id == w.frozen_id:
			continue
		if o.id != c.id:
			here += o.copies
		if o.kind == "tower":
			towers.append(o)
	if here >= Content.STACK_FROM:
		amount = _times(steps, amount, pow(Content.STACK_STEP, here), "Stacked (%d more here)" % here, "")
	for t in towers:
		var tm: float = 1.0 + Content.TOWER_STEP * (here + c.copies) * t.value
		amount = _times(steps, amount, tm, "Tall Stack", "tower")
	if straight and n > 0:
		var near := _touching(w, n)
		if near >= Content.NEIGHBOUR_FROM:
			amount = _times(steps, amount, pow(Content.NEIGHBOUR_STEP, near), "Neighbourhood (%d)" % near, "")
	return amount


## How many of your permanent chips sit on the numbers touching `n` on the felt (not on n).
static func _touching(w: Felt, n: int) -> int:
	var nb: Array = w.board.neighbours(n)
	var k := 0
	for o: Chip in w.perm_chips():
		if o.id != w.frozen_id and Board.is_straight(o.bet) and Board.straight_number(o.bet) in nb:
			k += o.copies
	return k


const LEVEL_CAP := 400   ## levels past this stop compounding (keeps every number finite)


## "Black Tie" at level 1, "Black Tie Lv 3" above it.
static func _lv(label: String, level: int) -> String:
	return label if level <= 1 else "%s Lv %d" % [label, level]


## The spin's multiplier names a levelled House Rule fired under: each level past the first
## multiplies by the rule's factor again (its own line in the count).
const RULE_MULT_LABELS := {"Red Streak": "red_streak", "Hot Hand": "hot_hand", "Signature": "dealer_signature",
	"Oro's Coin": "oros_coin", "Crowd Pleaser": "crowd_pleaser", "Purist": "purist", "High Stakes": "high_stakes",
	"Sal's Whistle": "sals_whistle", "Double Down": "double_down", "Late Bloomer": "late_bloomer", "Last Call": "last_call",
	"Encore": "encore", "Momentum": "momentum", "Thumb on the Rail": "thumb_on_the_rail", "Cool Head": "cool_head"}


static func _rule_levels(res: Dictionary, w, from: int, take: float) -> float:
	var n: int = res.events.size()
	for i in range(from, n):
		var e: Dictionary = res.events[i]
		if e.kind != "mult" or not RULE_MULT_LABELS.has(e.label):
			continue
		var lv: int = w.rule_level(RULE_MULT_LABELS[e.label])
		if lv > 1 and e.amount > 1.0:
			var extra: float = pow(e.amount, lv - 1)
			take *= extra
			res.log.rules.append("%s Lv %d: x%s more" % [e.label, lv, _fmt(extra)])
			_mult(res, extra, "%s Lv %d" % [e.label, lv])
	return take


## One multiplying modifier on a chip's score, recorded as its own line for the count.
static func _times(steps: Array, amount: float, m: float, label: String, icon: String) -> float:
	steps.append({"label": label, "icon": icon, "d": amount * (m - 1.0), "tag": "x" + _fmt(m)})
	return amount * m


## Cluster multipliers (chips with a `region` step, on split / street / corner / six-line bets):
## every one whose bet covers the pocket multiplies the permanent number chip that hit there
## (region_base + region x level). Overlapping lines multiply each other.
static func _region_mult(w: Felt, B: Board, pocket: int) -> float:
	if pocket <= 0:
		return 1.0
	var m := 1.0
	for c: Chip in w.perm_chips():
		var spec: Dictionary = Content.CHIPS.get(c.kind, {})
		var step: float = float(spec.get("region", 0.0))
		if step <= 0.0 or c.id == w.frozen_id or not B.has_bet(c.bet):
			continue
		if pocket in B.bet(c.bet).numbers:
			var f: float = float(spec.get("region_base", 1.0)) + step * c.value
			m *= 1.0 + (f - 1.0) * (0.5 if c.flaw == "cracked" else 1.0)
	return m


## A multiplier chip's factor: `first` at level 1, `step` more at levels 2 and 3, then every
## level after multiplies it by (first + step) / first: a Kingmaker (x1.5, +0.5) is x2.5 at
## level 3, x3.33 at 4, x18.7 at 10. Levels compound, so a levelled multiplier snowballs.
## vc = [value, copies].
## Hall of Mirrors: a multiplier's bonus (m - 1) counts again per mirror.
static func _mirror(m: float, mirrors: float) -> float:
	return m if mirrors <= 0.0 else 1.0 + (m - 1.0) * (1.0 + mirrors)


static func _level_mult(first: float, step: float, vc: Array) -> float:
	var lv: int = maxi(0, int(vc[0]) - 1)
	var lin: int = mini(lv, Content.COMPOUND_FROM - 1)
	var m: float = first + step * lin
	if lv > lin:   # past level 3 every level multiplies again
		m *= pow((first + step) / first, mini(lv - lin, LEVEL_CAP))
	return m


static func _collector_bonus(w, chip) -> int:
	var B: Board = w.board
	var n := Board.straight_number(chip.bet)
	if n <= 0:
		return 0
	var total := 0
	for c: Chip in w.perm_chips():
		if c.id == chip.id or not Board.is_straight(c.bet):
			continue
		var m := Board.straight_number(c.bet)
		if m > 0 and (B.dozen_of(m) == B.dozen_of(n) or Board.grid_row(m) == Board.grid_row(n)):
			total += c.value
	return total


static func _remove(res: Dictionary, w, c, why: String) -> void:
	res.effects.append({"type": "remove", "id": c.id, "reason": why})
	w.remove(c.id)


## A chip's own level, without this spin's set bonus: growth caps count from it, so a chip
## in a set grows exactly as far as it would alone.
static var _set_boost: Dictionary = {}


static func _own_lv(c) -> int:
	return c.value - int(_set_boost.get(c.id, 0))


static func _value(res: Dictionary, c, delta: int) -> void:
	c.value += delta
	res.effects.append({"type": "value", "id": c.id, "delta": delta})


static func _fmt(x: float) -> String:
	if absf(x) >= 100000.0:
		return preload("res://core/num.gd").num(x)
	return str(int(x)) if is_equal_approx(x, round(x)) else "%.2f" % x
