extends "res://core/run_table.gd"
## The run, part 2: the Cage. Vendors and their stock, prices, buying, rerolls, the Cashier's
## services, the Enforcer's stash and the between-table choices. The run's state, saves, tables
## and spins are in run_table.gd. Scene-independent; UI and tests drive it as one RunState.


# --- Shop ---------------------------------------------------------------------------------

func _open_shop(info: Dictionary = {}) -> void:
	phase = Phase.SHOP
	shop = {"stock": [], "reroll": Content.REROLL_BASE, "pending_upgrade": "", "pending_ball": {}, "vendors": _pick_vendors(),
		"reserved": -1, "free_rerolls": 1 if "loyalty_card" in vouchers else 0, "offer": [], "bonus": []}
	_fit_bag()
	_restock()
	# Roll the next table's twist and side job now, so the Cage can show them.
	shop.next_condition = _roll_condition() if not table_is_boss(table_idx) else ""
	shop.next_objective = _roll_objective()
	# (Routes, a choice of a shorter or longer High Roller table, are retired: every table has a
	# fixed number of balls, and only purchases add more.)
	# Before the Enforcer: sometimes someone in the Cage has an offer.
	if table_idx == 2 and feature_on("event") and rng.chance(Content.EVENT_CHANCE):
		shop.event = rng.pick(Content.ENFORCER_EVENTS)
	elif table_idx != 2 and feature_on("event") and rng.chance(Content.TABLE_EVENT_CHANCE):
		shop.event = rng.pick(Content.TABLE_EVENTS)   # before the other tables, now and then
	# The night's free chip: one of three, in the Cage after the night's first table (never mid-round).
	if (int(info.get("table", -1)) == 0 or free_chip_owed) and challenge != "fence_run":
		shop.offer = _opening_offer(true)
	free_chip_owed = false
	if skip_rerolls > 0:   # a skip's reward: free rerolls here
		shop.free_rerolls += skip_rerolls
		skip_rerolls = 0
	# Cleared with balls to spare: choose a bonus.
	if info.get("boss", false) and phase == Phase.SHOP:
		shop.stash = _enforcer_stash(info.enforcer)
	if info.get("bonus_pick", false):
		var fav: String = rng.pick(Content.FAVOURS.keys())
		shop.bonus = [
			{"type": "cash", "amount": info.spins_left * Content.CASH_PER_SPIN_LEFT * (2 if "night_cap" in vouchers else 1)},
			{"type": "favour", "id": fav},
			{"type": "reroll", "amount": 1},
		]


# --- Swapping tonight's Enforcer ------------------------------------------------------------

## What a swap costs now: night 1's base plus the night's markup, doubling with each swap this visit.
func boss_swap_price() -> int:
	var p: int = (Content.BOSS_SWAP_BASE + night * Content.NIGHT_PRICE_STEP) * int(pow(Content.BOSS_SWAP_GROWTH, int(shop.get("boss_swaps", 0))))
	if "house_credit" in vouchers:
		p = maxi(1, p - 1)
	if mode().has("discount"):
		p = maxi(1, p - int(mode().discount))
	return p


## Enforcers who could stand in tonight: not already booked this run, not the final boss, not
## another wheel's own; this night's act first.
func _boss_swap_pool() -> Array:
	var now: String = night_enforcer()
	var act: int = 2 if upstairs() else 1
	var same := []
	var any := []
	for k in Content.ENFORCERS:
		var e: Dictionary = Content.ENFORCERS[k]
		if k == now or e.get("final", false) or (e.has("wheel") and e.wheel != wheel_id):
			continue
		if k in enforcer_order:
			continue
		any.append(k)
		if int(e.get("act", 1)) == act:
			same.append(k)
	return same if not same.is_empty() else any


## Is the Enforcer next, and can they be paid off for another one?
func can_swap_boss(check_cash: bool = true) -> bool:
	if phase != Phase.SHOP or table_idx != 2 or not table_is_boss(2) or challenge == "gauntlet" or safety_net:
		return false
	if Content.ENFORCERS[night_enforcer()].get("final", false) or _boss_swap_pool().is_empty():
		return false
	return not check_cash or cash >= boss_swap_price()


## Pay to face someone else tonight. Returns the new Enforcer's id ("" if not allowed).
func swap_boss() -> String:
	if not can_swap_boss():
		return ""
	var price: int = boss_swap_price()
	var old: String = night_enforcer()
	var nu: String = rng.pick(_boss_swap_pool())
	enforcer_order[night % enforcer_order.size()] = nu
	cash -= price
	shop.boss_swaps = int(shop.get("boss_swaps", 0)) + 1
	boss_swaps_total += 1
	if shop.has("event") and feature_on("event"):   # someone else's table: someone else's offer
		shop.event = rng.pick(Content.ENFORCER_EVENTS)
	report.append("N%d Cage: paid $%d to swap %s for %s" % [night + 1, price, Content.ENFORCERS[old].name, Content.ENFORCERS[nu].name])
	changed.emit()
	return nu


## What the next table holds, for the Cage's preview card.
func next_table_lines() -> Array:
	var out := []
	var route: Dictionary = Content.ROUTES.get(shop.get("route", ""), {})
	var cond: String = route.get("condition", shop.get("next_condition", ""))
	if table_is_boss(table_idx):
		var e: Dictionary = Content.ENFORCERS[table_enforcer(table_idx)]
		out.append("%s: %s" % [e.name, e.desc])
	var bits := []
	if not route.is_empty():
		bits.append(route.name)
	if cond != "":
		bits.append(Content.CONDITIONS[cond].name)
	var o: String = shop.get("next_objective", "")
	if o != "":
		bits.append("Job: %s +$%d" % [Content.OBJECTIVES[o].name, Content.OBJECTIVES[o].cash])
	if not bits.is_empty():
		out.append("  ·  ".join(bits))
	if not table_is_boss(table_idx) and feature_on("skip"):
		out.append("Skip it for: " + skip_short(skip_reward()).to_lower())
	return out


## The full text behind next_table_lines(), for the Cage's description panel.
func next_table_detail() -> String:
	var out := []
	var route: Dictionary = Content.ROUTES.get(shop.get("route", ""), {})
	var cond: String = route.get("condition", shop.get("next_condition", ""))
	if table_is_boss(table_idx):
		var e: Dictionary = Content.ENFORCERS[table_enforcer(table_idx)]
		out.append("%s: %s" % [e.name, e.desc])
	if not route.is_empty():
		out.append("%s: %s" % [route.name, route.desc])
	if cond != "":
		out.append("%s: %s" % [Content.CONDITIONS[cond].name, Content.CONDITIONS[cond].desc])
	var o: String = shop.get("next_objective", "")
	if o != "":
		out.append("Side job, %s: %s +$%d" % [Content.OBJECTIVES[o].name, Content.OBJECTIVES[o].desc, Content.OBJECTIVES[o].cash])
	if not table_is_boss(table_idx) and feature_on("skip"):
		out.append("Skip it (on the night map, before its first ball) for %s: %s" % [Content.SKIP_REWARDS[skip_reward()].name, skip_text(skip_reward(), table_idx)])
	return "\n".join(out)


## Three free items, each pointing the build a different way.
## Beat an Enforcer, raid their stash: their trophy (a rule sold nowhere else) and two rare chips.
func _enforcer_stash(enforcer: String) -> Array:
	var out := []
	var trophy: String = Content.ENFORCERS.get(enforcer, {}).get("trophy", "")
	if trophy == "" or felt.has_rule(trophy):
		var left: Array = Content.HOUSE_RULES.keys().filter(func(k): return Content.HOUSE_RULES[k].get("trophy", false) and not felt.has_rule(k))
		trophy = rng.pick(left) if not left.is_empty() else ""
	if trophy != "":
		out.append({"type": "rule", "id": trophy})
	var pool := []
	for k in Content.CHIPS:
		if (k in unlocked) and Content.rarity_of(k) != "common":
			pool.append(k)
	for i in range(2):
		if pool.is_empty():
			break
		var k: String = _pick_rare(pool)
		pool.erase(k)
		out.append({"type": "chip", "id": k})
	return out


## Can you take House Rule `id`? A new one needs a free slot; one you own (that levels) doesn't.
func can_gain_rule(id: String) -> bool:
	if id in felt.house_rules:
		return id in Content.LEVELLING_RULES
	return felt.house_rules.size() < relic_slots()


## Add House Rule `id`, or level it up if you already have it.
func gain_rule(id: String) -> bool:
	if not can_gain_rule(id):
		return false
	if id in felt.house_rules:
		felt.rule_levels[id] = int(felt.rule_levels.get(id, 1)) + 1
		note("House Rule: %s levels up to %d" % [Content.HOUSE_RULES[id].name, felt.rule_levels[id]])
	else:
		felt.house_rules.append(id)
	return true


## Is counter item `i` one you could never buy right now (not just short of money)? Those stay
## off the counter: a rule with no slot for it, an upgrade with nowhere to go.
func item_hidden(i: int) -> bool:
	var b := buy_block(i)
	return b == "Your House Rule slots are full." or b == "There's no room left on the felt for that."


func take_stash(i: int) -> bool:
	if phase != Phase.SHOP or i < 0 or i >= shop.get("stash", []).size():
		return false
	var item: Dictionary = shop.stash[i]
	if item.type == "rule":
		if not gain_rule(item.id):
			return false
	else:
		inventory.append({"kind": item.id, "value": Content.arrival_level(item.id)})
	shop.stash = []
	changed.emit()
	return true


func take_offer(i: int) -> bool:
	if phase != Phase.SHOP or i < 0 or i >= shop.get("offer", []).size():
		return false
	var item: Dictionary = shop.offer[i]
	if item.type == "rule":
		if not gain_rule(item.id):
			return false
	else:
		inventory.append({"kind": item.id, "value": Content.arrival_level(item.id)})
	note("Free chip: took %s (offered %s)" % [Content.CHIPS.get(item.id, Content.HOUSE_RULES.get(item.id, {})).get("name", item.id),
		", ".join(shop.offer.map(func(o): return Content.CHIPS.get(o.id, Content.HOUSE_RULES.get(o.id, {})).get("name", o.id)))])
	shop.offer = []
	changed.emit()
	return true


func take_table_offer(i: int) -> bool:
	if phase != Phase.TABLE or i < 0 or i >= table_offer.size():
		return false
	inventory.append({"kind": table_offer[i].id, "value": Content.arrival_level(table_offer[i].id)})
	note("Free chip: took %s (offered %s)" % [Content.CHIPS[table_offer[i].id].name, _offer_names()])
	table_offer = []
	changed.emit()
	return true


func skip_table_offer() -> void:
	if not table_offer.is_empty():
		note("Free chip: passed (offered %s)" % _offer_names())
	table_offer = []


func _offer_names() -> String:
	return ", ".join(table_offer.map(func(o): return Content.CHIPS[o.id].name))
	changed.emit()


func skip_offer() -> void:
	if shop.has("offer"):
		shop.offer = []
		changed.emit()


func pick_route(id: String) -> bool:
	if phase != Phase.SHOP or (id != "" and not id in shop.get("routes", [])):
		return false
	shop.route = id
	shop.routes = []
	changed.emit()
	return true


## Answer a between-table event (option 0 or 1).
func answer_event(opt: int) -> String:
	var ev: String = shop.get("event", "")
	if phase != Phase.SHOP or ev == "":
		return ""
	var out := ""
	match [ev, opt]:
		["dolores_tip", 0]:
			favours.append("extra_spin")
			out = "+1 ball at the next table."
		["dolores_tip", 1]:
			cash += 2
			log_cash("Auntie Mei", 2)
			out = "+$2."
		["lou_bet", 0]:
			if cash < Content.LOU_STAKE:
				return ""
			cash -= Content.LOU_STAKE
			shop.lou_bet = true
			out = "Lou holds your $%d. Clear with 2 balls left for $%d." % [Content.LOU_STAKE, Content.LOU_PAYOUT]
		["quick_bet", 0]:
			if cash < Content.QUICK_BET_STAKE:
				return ""
			cash -= Content.QUICK_BET_STAKE
			shop.quick_bet = true
			out = "Lou holds your $%d. Clear the next table within %d balls for $%d." % [Content.QUICK_BET_STAKE, Content.QUICK_BET_BALLS, Content.QUICK_BET_PAY]
		["stranger", 0]:
			var mine: Array = felt.perm_chips().filter(func(c): return c.flaw != "sticky")
			if mine.is_empty():
				return ""
			var old = mine[rng.range_i(0, mine.size() - 1)]
			var rares: Array = Content.CHIPS.keys().filter(func(k): return k != old.kind and Content.rarity_of(k) in ["rare", "legendary"] \
				and not Content.CHIPS[k].get("trophy", false) and k in unlocked and can_place_chip(k, old.bet))
			if rares.is_empty():
				return ""
			var nk: String = rng.pick(rares)
			var lvl: int = old.value
			var on: String = old.bet
			felt.remove(old.id)
			felt.add_chip(nk, on, lvl)
			out = "Your %s became a %s (level %d)." % [Content.CHIPS[old.kind].name, Content.CHIPS[nk].name, lvl]
		["rigged", 0]:
			shop.rigged = true
			out = "The next table asks %d%% more and pays double cash." % int(round((Content.RIGGED_TARGET - 1.0) * 100))
		["tip_dealer", 0]:
			if cash < Content.TIP_PRICE:
				return ""
			cash -= Content.TIP_PRICE
			favours.append("extra_spin")
			out = "+1 ball at the next table."
		["fence_hot", 0]:
			var pool := ["perm"]
			for k in Content.CHIPS:
				if k in unlocked:
					pool.append(k)
			var k: String = _pick_rare(pool)
			inventory.append({"kind": k, "value": Content.arrival_level(k), "flaw": "hot"})
			out = "A hot %s chip, on the house." % Content.CHIPS[k].name
	shop.event = ""
	changed.emit()
	return out


func take_bonus(i: int) -> bool:
	if phase != Phase.SHOP or i < 0 or i >= shop.get("bonus", []).size():
		return false
	var b: Dictionary = shop.bonus[i]
	match b.type:
		"cash":
			cash += b.amount
			log_cash("Balls left", b.amount)
		"favour":
			favours.append(b.id)
		"reroll":
			shop.free_rerolls = shop.get("free_rerolls", 0) + b.amount
	shop.bonus = []
	changed.emit()
	return true


func bonus_text(b: Dictionary) -> String:
	match b.type:
		"cash":
			return "+$%d cash" % b.amount
		"favour":
			return "%s (free): %s" % [Content.FAVOURS[b.id].name, Content.FAVOURS[b.id].desc]
		"reroll":
			return "%d free rerolls this visit" % b.amount
	return ""


## Hold one stock item through rerolls (one at a time; reserve it again to let it go).
func reserve(i: int) -> bool:
	if phase != Phase.SHOP or i < 0 or i >= shop.stock.size() or shop.stock[i].sold or shop.stock[i].type == "loan":
		return false
	shop.reserved = -1 if shop.get("reserved", -1) == i else i
	changed.emit()
	return true


## Refine a levelled number chip down one of two paths (Content.REFINES), at the Cashier.
func can_refine(chip_id: int) -> bool:
	var c = felt.find(chip_id)
	return phase == Phase.SHOP and c != null and not c.is_bet() and c.mod == "" and Board.is_straight(c.bet) \
		and c.value >= Content.REFINE_LEVEL and "cashier" in shop.get("vendors", [])


func refine(chip_id: int, path: String) -> bool:
	if not can_refine(chip_id) or not Content.REFINES.has(path) or cash < Content.REFINE_PRICE:
		return false
	cash -= Content.REFINE_PRICE
	felt.find(chip_id).mod = path
	changed.emit()
	return true


## Cashier trade-in: swap a placed chip for a different one from the same build family,
## keeping its level and square. Returns the new kind ("" if none fits).
func convert_chip(chip_id: int) -> String:
	var c = felt.find(chip_id)
	if phase != Phase.SHOP or c == null or c.is_bet() or c.flaw == "sticky" or cash < Content.CONVERT_PRICE:
		return ""
	if not "cashier" in shop.get("vendors", []):
		return ""
	var tags := Content.tags_of(c.kind)
	var pool := []
	felt.remove(chip_id)
	for k in Content.CHIPS:
		if k != c.kind and (k in unlocked or k == "perm") and Content.tags_of(k).any(func(t): return t in tags) and can_place_chip(k, c.bet):
			pool.append(k)
	if pool.is_empty():
		felt.chips.append(c)
		return ""
	var nk: String = _pick_rare(pool)
	cash -= Content.CONVERT_PRICE
	felt.add_chip(nk, c.bet, c.value, c.flaw).copies = c.copies
	changed.emit()
	return nk


## Who is working the Cage this visit: the Cashier, plus others drawn from the unlocked pool.
## They stay for the whole visit (rerolls refresh their stock, not the staff).
## New players meet the Cage a window at a time: only the Cashier on night 1, the Pit Boss
## from night 2, the Dealer once an Enforcer has been beaten.
func _vendor_open(v: String) -> bool:
	if not new_player:
		return true
	match v:
		"pit_boss":
			return night >= 1
		"dealer":
			return not beaten.is_empty()
		"ballmaker":
			return night >= 1
	return true


func _pick_vendors() -> Array:
	if challenge == "fence_run":
		return ["fence"]
	if graded(7):   # One Window (the Cashier keeps the felt upgrades)
		return [Content.ALWAYS_VENDOR]
	var pool := []
	for v in Content.VENDORS:
		if challenge == "shoestring" and (v == "pit_boss" or v == "ballmaker"):
			continue
		if v != Content.ALWAYS_VENDOR and v != Content.FELT_VENDOR and (Content.VENDORS[v].unlock == 0 or v in unlocked) and _vendor_open(v):
			pool.append(v)
	if pool.is_empty():
		return [Content.ALWAYS_VENDOR, Content.FELT_VENDOR]
	# One merchant beside the Cashier, taken in turn from a shuffled rotation: everyone gets a
	# visit before anyone comes back, and nobody works two Cages in a row.
	var cycle: Array = vendor_cycle.filter(func(v): return v in pool)
	if cycle.is_empty():
		cycle = rng.shuffle(pool.duplicate())
		if cycle.size() > 1 and cycle[0] == last_vendor:
			cycle.push_back(cycle.pop_front())
	var pick: String = cycle.pop_front()
	vendor_cycle = cycle
	last_vendor = pick
	return [Content.ALWAYS_VENDOR, pick, Content.FELT_VENDOR]


func _restock() -> void:
	if not shop.has("vendors"):
		shop.vendors = _pick_vendors()
	var vendors: Array = shop.vendors
	var stock := []
	_mythic_now = false
	var r: int = shop.get("reserved", -1)
	var kept = shop.stock[r] if r >= 0 and r < shop.get("stock", []).size() and not shop.stock[r].sold else null
	shop.reserved = -1
	for v in vendors:
		var vs := _vendor_stock(v)
		if kept != null and kept.vendor == v:
			# The reserved item keeps its place at the front of its window, replacing one new one.
			vs.pop_back()
			vs.push_front(kept)
			shop.reserved = stock.size()
		stock.append_array(vs)
	shop.vendors = vendors
	shop.stock = stock


## One chip for a shop slot: mostly special chips, now and then a plain Permanent (for levelling).
func _shop_chip() -> String:
	var pool := []
	var mythic_ok: bool = night >= Content.MYTHIC_FROM_NIGHT and not shop.get("stock", []).any(func(it): return Content.rarity_of(it.get("id", "")) == "mythic") \
			and not _mythic_now
	for k in Content.CHIPS:
		if k in unlocked and k != "perm" and (mythic_ok or Content.rarity_of(k) != "mythic"):
			pool.append(k)
	if pool.is_empty() or rng.chance(Content.PERM_CHANCE):
		return "perm"
	var k: String = _pick_rare(pool)
	if Content.rarity_of(k) == "mythic":
		_mythic_now = true   # one Mythic a visit
	return k


## `n` different felt upgrades that have somewhere to go on your felt.
func _felt_stock(n: int) -> Array:
	var out := []
	var ups := []
	for k in Content.UPGRADES:
		if k in unlocked and not _targets_for(k).is_empty():
			ups.append(k)
	for i in range(n):
		if ups.is_empty():
			break
		var u: String = _pick_rare(ups)
		ups.erase(u)
		out.append({"type": "upgrade", "id": u, "price": Content.UPGRADES[u].price})
	return out


var _mythic_now := false   ## a Mythic is already on this restock's counter


func _vendor_stock(v: String) -> Array:
	var out := []
	var cur: String = Content.VENDORS[v].currency
	match v:
		"cashier":
			for i in range(Content.CASHIER_CHIPS + (1 if "back_room" in vouchers else 0)):
				var k: String = _shop_chip()
				out.append({"type": "chip", "id": k, "price": Content.CHIPS[k].price})
			if not Content.FELT_VENDOR in shop.get("vendors", []):   # One Window: the Cashier sews too
				out.append_array(_felt_stock(1))
			if night >= Content.TRICKS_FROM_NIGHT and puzzle == "":   # a Trick, from Night 3
				var tk: String = rng.pick(Content.TRICKS.keys())
				out.append({"type": "trick", "id": tk, "icon": "trick:" + tk, "price": Content.TRICKS[tk].price})
		"tailor":
			out = _felt_stock(Content.TAILOR_UPGRADES)
		"dealer":
			var fav: String = rng.pick(Content.FAVOURS.keys())
			out.append({"type": "favour", "id": fav, "icon": Content.FAVOURS[fav].icon, "price": Content.FAVOURS[fav].price})
			var vs := []
			for k in Content.VOUCHERS:
				if k not in vouchers:
					vs.append(k)
			if not vs.is_empty():
				var vo: String = rng.pick(vs)
				out.append({"type": "voucher", "id": vo, "icon": Content.VOUCHERS[vo].icon, "price": Content.VOUCHERS[vo].price})
		"pit_boss":
			# New rules and level-ups of the ones you own. With the slots full, a new rule is
			# bought by swapping one of yours out (refunded at its sell value).
			var rules := []
			for k in Content.HOUSE_RULES:
				if Content.HOUSE_RULES[k].get("trophy", false) or k in felt.wheel_rules:
					continue
				if k in felt.house_rules:
					if k in Content.LEVELLING_RULES:
						rules.append(k)
				elif k in unlocked:
					rules.append(k)
			for n in range(2):
				if rules.is_empty():
					break
				var r: String = _pick_rare(rules)
				rules.erase(r)
				var lv: int = int(felt.rule_levels.get(r, 1)) if r in felt.house_rules else 0
				out.append({"type": "rule", "id": r, "price": Content.HOUSE_RULES[r].price + Content.RULE_LEVEL_PRICE_STEP * lv, "level_up": lv > 0})
			# The back room: his best rule (the rarest he has), for one of your balls, for good.
			if can_sell_ball() and challenge != "shoestring":
				var best := []
				for want in ["legendary", "rare"]:
					best = rules.filter(func(k): return Content.rarity_of(k) == want)
					if not best.is_empty():
						break
				if not best.is_empty():
					var br: String = _pick_rare(best)
					var blv: int = int(felt.rule_levels.get(br, 1)) if br in felt.house_rules else 0
					out.append({"type": "rule", "id": br, "price": 1, "level_up": blv > 0, "currency": "ball", "backroom": true})
		"ballmaker":
			var brng = GameRng.new(hash([run_seed, night, table_idx, "ballmaker", shop.get("reroll", 0), cash]))
			var pool := []
			var wts := []
			for k in Content.BALLS:
				if k != "ivory":
					pool.append(k)
					wts.append(Content.BALL_RARITY_WEIGHT[Content.BALLS[k].rarity] * Content.tier_weight(int(Content.BALLS[k].get("tier", 0)), night))
			for i in range(Content.BALLMAKER_BALLS):
				if pool.is_empty():
					break
				var bk: String = brng.pick_weighted(pool, wts)
				var bi: int = pool.find(bk)
				pool.remove_at(bi)
				wts.remove_at(bi)
				var bitem := {"type": "ball", "id": bk, "icon": "ball:" + bk, "price": Content.BALLS[bk].price}
				# Now and then a ball comes enchanted: more often, and rarer enchants, later on.
				var chance: float = minf(Content.ENCHANT_CHANCE_MAX, Content.ENCHANT_CHANCE + Content.ENCHANT_CHANCE_STEP * night)
				if brng.chance(chance):
					var ek: Array = Content.ENCHANTS.keys()
					var ew: Array = ek.map(func(e): return Content.enchant_weight(Content.ENCHANTS[e].rarity, night))
					var e: String = brng.pick_weighted(ek, ew)
					bitem.eng = e
					bitem.icon = "ball:%s:%s" % [bk, e]
					bitem.price += int(Content.ENCHANTS[e].price)
					if e == "number":
						bitem.num = brng.range_i(1, felt.board.numbers)
				out.append(bitem)
		"fence":
			for i in range(2):
				var k: String = _shop_chip()
				out.append({"type": "chip", "id": k, "flaw": rng.pick(Content.FLAWS.keys()),
					"price": maxi(1, int(ceil(Content.CHIPS[k].price * Content.FENCE_SHARE)))})
	for item in out:
		item.vendor = v
		if not item.has("currency"):
			item.currency = cur
		item.sold = false
	return out


## What an item costs right now, in its vendor's currency.
func price_of(item: Dictionary) -> int:
	if item.get("currency", "cash") == "ball":   # the back room: one ball, for good
		return 1
	if item.get("vendor", "") == "pit_boss":   # spare Take: dearer for every rule you own, scaled like the Dealer's
		var base: float = Content.RULE_TAKE_PRICE + Content.RULE_TAKE_STEP * felt.house_rules.size()
		return int(minf(ceil(base * Content.targets_for(night)[0] / float(Content.targets_for(0)[0])), 4.0e18))
	if item.get("currency", "cash") == "take":
		return int(minf(ceil(item.price * Content.targets_for(night)[0] / float(Content.targets_for(0)[0])), 4.0e18))
	var p: int = item.price + price_markup(item)
	if item.get("currency", "cash") == "cash" and graded(2):
		p += 1
	if item.get("currency", "cash") == "cash" and "house_credit" in vouchers:
		p = maxi(1, p - 1)
	if item.get("currency", "cash") == "cash" and mode().has("discount"):   # Golden Cage
		p = maxi(1, p - int(mode().discount))
	return p


## What the Cage adds to an item's list price: +$NIGHT_PRICE_STEP a night after the first, and on
## chips +$1 for every Content.CHIP_CROWD different kinds of permanent chip you already own (so
## building wide costs more; levelling a chip you have never adds to it). Cash items only.
func price_markup(item: Dictionary) -> int:
	if item.get("currency", "cash") != "cash" or item.get("type", "") in ["loan"]:
		return 0
	var m: int = night * Content.NIGHT_PRICE_STEP
	if item.get("type", "") == "chip":
		m += owned_kinds() / Content.CHIP_CROWD
	return m


## Different kinds of permanent chip you own (felt and rack). Twins and levels count once.
func owned_kinds() -> int:
	var kinds := {}
	for c in felt.perm_chips():
		kinds[c.kind] = true
	for it in inventory:
		kinds[it.kind] = true
	return kinds.size()


## The kinds of permanent chip you own (felt and rack), each once.
func kind_list() -> Array:
	var kinds := {}
	for c in felt.perm_chips():
		kinds[c.kind] = true
	for it in inventory:
		kinds[it.kind] = true
	return kinds.keys()


## Permanent chips you own: on the felt and waiting in the rack (stacked copies count).
func owned_chips() -> int:
	var n := 0
	for c in felt.perm_chips():
		n += c.copies
	for it in inventory:
		n += int(it.get("copies", 1))
	return n


## The back room takes a ball only while every table would still throw at least MIN_THROWS.
func can_sell_ball() -> bool:
	return throws_next_table() - 1 >= Content.MIN_THROWS and balls.size() > 1


func can_afford(item: Dictionary) -> bool:
	if item.get("currency", "cash") == "take":
		return overflow >= price_of(item)
	if item.get("currency", "cash") == "ball":
		return can_sell_ball()
	return cash >= price_of(item)


## "$6" or "8 chips", for price tags.
func price_text(item: Dictionary) -> String:
	if item.get("currency", "cash") == "take":
		return "%d TAKE" % price_of(item)
	if item.get("currency", "cash") == "ball":
		return "1 BALL"
	return "$%d" % price_of(item)


## "Works with your Porch Light" / "Good against Big Sal": hints for a Cage item.
func item_hints(item: Dictionary) -> Array:
	var out := []
	var tags := Content.tags_of(item.id)
	if tags.is_empty():
		return out
	var owned := {}
	for c in felt.perm_chips():
		owned[c.kind] = Content.CHIPS[c.kind].name
	for r in felt.house_rules:
		owned[r] = Content.HOUSE_RULES[r].name
	for u in felt.square_upgrades.values() + felt.bet_upgrades.values():
		owned[u] = Content.UPGRADES[u].name
	var friends := []
	for id in owned:
		if id == item.id:
			continue
		for t in Content.tags_of(id):
			if t in tags and t != "easy":
				friends.append(owned[id])
				break
	if not friends.is_empty():
		out.append("Works with your " + ", ".join(friends.slice(0, 3)) + ".")
	# The next Enforcer (the third table of this night, once we're past the first two).
	if table_is_boss(table_idx):
		var e: Dictionary = Content.ENFORCERS[table_enforcer(table_idx)]
		var rules: Array = Content.OWNER_RULES if e.rule == "owner" else [e.rule]
		for r in rules:
			var c: Dictionary = Content.COUNTERS.get(r, {})
			if tags.any(func(t): return t in c.get("bad", [])):
				out.append("Useless against %s at the next table." % e.name)
				break
			if tags.any(func(t): return t in c.get("good", [])):
				out.append("Good against %s at the next table." % e.name)
				break
	return out


func item_name(item: Dictionary) -> String:
	match item.type:
		"chip":
			var flaw: String = item.get("flaw", "")
			return ("%s " % Content.FLAWS[flaw].name if flaw != "" else "") + Content.CHIPS[item.id].name + " chip"
		"favour":
			return Content.FAVOURS[item.id].name
		"voucher":
			return Content.VOUCHERS[item.id].name + " perk"
		"trick":
			return Content.TRICKS[item.id].name + " (Trick)"
		"upgrade":
			return Content.UPGRADES[item.id].name
		"ball":
			return Balls.ball_name({"kind": item.id, "eng": item.get("eng", ""), "num": item.get("num", -1)})
		"engraving":
			return Balls.engraving_name(item.id, int(item.get("num", -1)))
	if item.get("level_up", false):
		return "%s, level %d" % [Content.HOUSE_RULES[item.id].name, int(felt.rule_levels.get(item.id, 1)) + 1]
	return Content.HOUSE_RULES[item.id].name


func item_desc(item: Dictionary) -> String:
	match item.type:
		"chip":
			var flaw: String = item.get("flaw", "")
			return Content.CHIPS[item.id].desc + ("  FLAW: " + Content.FLAWS[flaw].desc if flaw != "" else "")
		"favour":
			return Content.FAVOURS[item.id].desc
		"voucher":
			return Content.VOUCHERS[item.id].desc
		"trick":
			return Content.TRICKS[item.id].desc + " Single use."
		"upgrade":
			return Content.UPGRADES[item.id].desc
		"ball":
			return Balls.ball_desc({"kind": item.id, "eng": item.get("eng", ""), "num": item.get("num", -1)})
		"engraving":
			if item.id == "number":
				return "Cut into a ball: landing on %d, Take x3." % int(item.get("num", -1))
			return Content.ENGRAVINGS[item.id].desc
	return Content.HOUSE_RULES[item.id].desc


## Why a counter item can't be bought right now ("" when it can).
func buy_block(i: int) -> String:
	if i < 0 or i >= shop.stock.size():
		return "Gone."
	var item: Dictionary = shop.stock[i]
	if item.sold:
		return "Sold."
	if shop.get("pending_upgrade", "") != "":
		return "Place your felt upgrade first."
	if not shop.get("pending_ball", {}).is_empty():
		return "Put your new ball in the bag first."
	if shop.get("pending_rule", "") != "":
		return "Pick a House Rule to swap out first."
	if not can_afford(item):
		match item.get("currency", "cash"):
			"take":
				return "Not enough spare Take."
			"ball":
				return "You can't spare a ball: every table needs %d." % Content.MIN_THROWS
		return "Not enough cash."
	if item.type == "rule" and not can_gain_rule(item.id) and not can_swap_rule(item.id):
		return "Your House Rule slots are full."
	if item.type == "trick" and tricks.size() >= Content.TRICK_SLOTS:
		return "You can hold %d Tricks: play one at the table first." % Content.TRICK_SLOTS
	if item.type == "upgrade" and _targets_for(item.id).is_empty():
		if Content.UPGRADES[item.id].target == "chip":
			return "No chips on the felt to polish."
		return "There's no room left on the felt for that."   # (buying it would leave nowhere to lay it)
	return ""


## Drag-to-buy: buy counter item `i` straight onto felt spot `key`.
## A chip is bought and placed there ("placed"), or bought into the rack when the spot can't
## take it ("rack"). A felt upgrade is only bought when the spot can take it ("placed").
## Anything else is bought as usual ("bought"). "" = nothing was bought.
func buy_onto(i: int, key: String) -> String:
	if buy_block(i) != "":
		return ""
	var item: Dictionary = shop.stock[i]
	match item.type:
		"chip":
			if not buy(i):
				return ""
			if key != "" and place_chip(inventory.size() - 1, key):
				return "placed"
			return "rack"
		"upgrade":
			if key not in _targets_for(item.id):
				return ""
			if not buy(i):
				return ""
			return "placed" if apply_upgrade(key) else "bought"
	return "bought" if buy(i) else ""


## The back room: buy item `i` (currency "ball") by giving up the ball in bag slot `slot`, for good.
func buy_with_ball(i: int, slot: int) -> bool:
	if i < 0 or i >= shop.stock.size() or shop.stock[i].get("currency", "cash") != "ball" or slot < 0 or slot >= balls.size():
		return false
	if buy_block(i) != "":
		return false
	return buy(i, slot)


func buy(i: int, ball_slot: int = -1) -> bool:
	if phase != Phase.SHOP or shop.pending_upgrade != "" or not shop.get("pending_ball", {}).is_empty() or shop.get("pending_rule", "") != "" \
			or i < 0 or i >= shop.stock.size():
		return false
	var item: Dictionary = shop.stock[i]
	if item.sold or not can_afford(item):
		return false
	if item.type == "rule" and not can_gain_rule(item.id) and not can_swap_rule(item.id):
		return false
	if item.type == "trick" and tricks.size() >= Content.TRICK_SLOTS:
		return false
	if item.get("currency", "cash") == "ball" and (ball_slot < 0 or ball_slot >= balls.size()):
		return false   # the back room needs the ball you're giving up (buy_with_ball)
	match item.get("currency", "cash"):
		"ball":
			var gone: Dictionary = balls[ball_slot]
			balls.remove_at(ball_slot)
			balls_sold += 1
			note("Back room: gave up %s" % Balls.ball_name(gone))
		"take":
			overflow -= price_of(item)
		_:
			cash -= price_of(item)
	item.sold = true
	items_bought += 1
	note("Cage: bought %s for %s" % [item_name(item), price_text(item)])
	match item.type:
		"chip":
			var inv := {"kind": item.id, "value": Content.arrival_level(item.id)}
			if item.get("flaw", "") != "":
				inv.flaw = item.flaw
			inventory.append(inv)
		"rule":
			if can_gain_rule(item.id):
				gain_rule(item.id)
			else:
				shop.pending_rule = item.id   # slots full: pick one of yours to swap out (swap_rule)
		"upgrade":
			shop.pending_upgrade = item.id
		"favour":
			favours.append(item.id)
		"voucher":
			vouchers.append(item.id)
		"trick":
			tricks.append(item.id)
		"ball", "engraving":
			shop.pending_ball = {"type": item.type, "id": item.id, "num": int(item.get("num", -1)), "eng": str(item.get("eng", ""))}
	_fit_bag()   # more throws (an Extra Spin, a rule): the bag grows to hold them
	changed.emit()
	return true


## Drag-to-buy for the Ballmaker: buy counter item `i` (a ball or an engraving) straight onto bag
## slot `slot`, replacing (or engraving) the ball there. False if either can't happen.
func buy_ball_onto(i: int, slot: int) -> bool:
	if i < 0 or i >= shop.stock.size() or buy_block(i) != "":
		return false
	var it: Dictionary = shop.stock[i]
	if not it.type in ["ball", "engraving"] or slot not in bag_slots(it.type):
		return false
	if not buy(i):
		return false
	return apply_ball(slot)


## The ball or engraving just bought, waiting for its place in the bag ({} = none).
func pending_ball() -> Dictionary:
	return shop.get("pending_ball", {}) if phase == Phase.SHOP else {}


## Where the pending ball or engraving can go.
func pending_ball_slots() -> Array:
	var pb := pending_ball()
	return [] if pb.is_empty() else bag_slots(pb.type)


## Put the pending ball into bag slot `slot` (replacing what's there, or a new slot at the end),
## or engrave the ball in that slot.
func apply_ball(slot: int) -> bool:
	var pb := pending_ball()
	if pb.is_empty() or slot not in pending_ball_slots():
		return false
	if pb.type == "ball":
		var nb := Balls.make(pb.id)
		if str(pb.get("eng", "")) != "":
			nb.eng = pb.eng
			nb.num = int(pb.get("num", -1))
		if slot == balls.size():
			balls.append(nb)
			note("Bag: %s joins the bag" % Balls.ball_name(nb))
		else:
			note("Bag: %s replaces %s" % [Balls.ball_name(nb), Balls.ball_name(balls[slot])])
			balls[slot] = nb
	else:
		balls[slot].eng = pb.id
		balls[slot].num = int(pb.get("num", -1))
		note("Bag: %s on the %s" % [Balls.engraving_name(pb.id, int(pb.get("num", -1))), Content.BALLS[balls[slot].kind].name])
	shop.pending_ball = {}
	changed.emit()
	return true


func upgrade_targets() -> Array:
	return _targets_for(shop.get("pending_upgrade", ""))


## Felt spots an upgrade can go on: empty ones, ones holding a different upgrade (it's replaced,
## refunded at its sell value) and ones holding the same upgrade (it levels up, if it can level).
func _targets_for(up: String) -> Array:
	if up == "":
		return []
	var out := []
	var keys := []
	if Content.UPGRADES[up].target == "chip":   # Chip Polish: any spot holding one of your felt chips
		for k in felt.board.bets:
			if not felt.chips_on(k).filter(func(c): return not c.is_bet()).is_empty():
				out.append(k)
		return out
	if Content.UPGRADES[up].target == "outside":
		for k in felt.board.bets:
			if felt.board.bets[k].type in ["column", "dozen"]:
				keys.append(k)
	elif Content.UPGRADES[up].target == "even":
		keys = Content.even_keys(felt.board)
	else:
		for p in felt.board.pockets:
			keys.append(Board.straight_key(p))
	for k in keys:
		if upgrade_action(up, k) != "":
			out.append(k)
	return out


## What laying upgrade `up` on `key` would do: "place" (empty), "level" (the same, levelling),
## "replace" (a different one, refunded), or "" (the same one, which can't level).
func upgrade_action(up: String, key: String) -> String:
	if Content.UPGRADES[up].target == "chip":
		return "polish" if not felt.chips_on(key).filter(func(c): return not c.is_bet()).is_empty() else ""
	var have: String = upgrade_on(key)
	if have == "":
		return "place"
	if have == up:
		return "level" if Content.UPGRADES[up].get("levels", true) else ""
	return "replace"


## The upgrade on a felt spot ("" = none), and its level.
func upgrade_on(key: String) -> String:
	if Board.is_straight(key):
		return felt.square_upgrades.get(Board.straight_number(key), "")
	return felt.bet_upgrades.get(key, "")


func upgrade_level_on(key: String) -> int:
	return felt.sq_level(Board.straight_number(key)) if Board.is_straight(key) else felt.bet_level(key)


## What an upgrade sells back for (half its price, more for each level).
static func upgrade_sell_value(up: String, level: int = 1) -> int:
	return int(Content.UPGRADES[up].price * Content.SELL_SHARE * level)


func apply_upgrade(target: String) -> bool:
	if target not in upgrade_targets():
		return false
	var up: String = shop.pending_upgrade
	if Content.UPGRADES[up].target == "chip":   # Chip Polish: the spot's best chip gains one level
		var best = null
		for c in felt.chips_on(target):
			if not c.is_bet() and (best == null or c.value > best.value):
				best = c
		best.value += 1
		note("Felt: Chip Polish: %s to level %d" % [Content.CHIPS.get(best.kind, {}).get("name", best.kind), best.value])
		shop.pending_upgrade = ""
		changed.emit()
		return true
	var lkey: String = ("s%d" % Board.straight_number(target)) if Board.is_straight(target) else ("b" + target)
	match upgrade_action(up, target):
		"level":
			felt.upgrade_levels[lkey] = upgrade_level_on(target) + 1
			note("Felt: %s on %s levels up to %d" % [Content.UPGRADES[up].name, target, felt.upgrade_levels[lkey]])
		"replace":
			var old: String = upgrade_on(target)
			var back: int = upgrade_sell_value(old, upgrade_level_on(target))
			cash += back
			felt.upgrade_levels.erase(lkey)
			note("Felt: %s replaces %s on %s (+$%d back)" % [Content.UPGRADES[up].name, Content.UPGRADES[old].name, target, back])
	if Content.UPGRADES[up].target in ["outside", "even"]:
		felt.bet_upgrades[target] = up
	else:
		felt.square_upgrades[Board.straight_number(target)] = up
	shop.pending_upgrade = ""
	changed.emit()
	return true


# --- House Rules: swap and sell ---------------------------------------------------------------

## Can a new rule come in by swapping one of yours out? (Slots full, it's new, you own one to give.)
func can_swap_rule(id: String) -> bool:
	return id not in felt.house_rules and felt.house_rules.size() >= relic_slots() and not felt.house_rules.is_empty()


## What a House Rule sells back for: half its price, again for each level.
func rule_sell_value(id: String) -> int:
	return int(Content.HOUSE_RULES[id].price * Content.SELL_SHARE * felt.rule_level(id))


func _drop_rule(id: String) -> int:
	var back := rule_sell_value(id)
	felt.house_rules.erase(id)
	felt.rule_levels.erase(id)
	cash += back
	return back


## The rule just bought with full slots: give up `old` for it (refunded at its sell value).
func swap_rule(old: String) -> bool:
	var nr: String = shop.get("pending_rule", "")
	if phase != Phase.SHOP or nr == "" or old not in felt.house_rules:
		return false
	var back := _drop_rule(old)
	felt.house_rules.append(nr)
	shop.pending_rule = ""
	note("House Rule: %s in, %s out (+$%d back)" % [Content.HOUSE_RULES[nr].name, Content.HOUSE_RULES[old].name, back])
	_fit_bag()
	changed.emit()
	return true


## Sell a House Rule you own (in the Cage): half its price, again per level.
func sell_rule(id: String) -> bool:
	if phase != Phase.SHOP or id not in felt.house_rules or shop.get("pending_rule", "") != "":
		return false
	var back := _drop_rule(id)
	note("House Rule: sold %s for $%d" % [Content.HOUSE_RULES[id].name, back])
	changed.emit()
	return true


func reroll() -> bool:
	var free: bool = shop.get("free_rerolls", 0) > 0
	if phase != Phase.SHOP or (cash < shop.reroll and not free) or shop.pending_upgrade != "" or not shop.get("pending_ball", {}).is_empty() or shop.get("pending_rule", "") != "":
		return false
	if free:
		shop.free_rerolls -= 1
	else:
		cash -= shop.reroll
		shop.reroll += 1
	_restock()
	changed.emit()
	return true


## The guided night puts a chip on the counter, if there isn't one already: in the first chip's
## place, or the first item's.
func guide_stock(kind: String) -> void:
	var open: Array = shop.stock.filter(func(it): return not it.sold)
	var chips: Array = open.filter(func(it): return it.type == "chip")
	if open.is_empty() or chips.any(func(it): return it.id == kind):
		return
	var at: Dictionary = chips[0] if not chips.is_empty() else open[0]
	var vendor: String = at.vendor
	at.clear()
	at.merge({"type": "chip", "id": kind, "price": int(Content.CHIPS[kind].price), "vendor": vendor, "currency": "cash", "sold": false})
	changed.emit()


## Move the ball in bag slot `from` to slot `to` (the rest shift along): the bag is the throw
## order, slot 1 first. Free, in the Cage, with nothing waiting to be placed.
func move_ball(from: int, to: int) -> bool:
	if phase != Phase.SHOP or not shop.get("pending_ball", {}).is_empty() or from == to:
		return false
	if from < 0 or to < 0 or from >= balls.size() or to >= balls.size():
		return false
	var b: Dictionary = balls[from]
	balls.remove_at(from)
	balls.insert(to, b)
	changed.emit()
	return true


## The Cage's +1 INSIDE / +1 OUTSIDE: one more chip of that kind in every spin's hand.
func hand_price(kind: String) -> int:
	return Content.HAND_PRICE + Content.HAND_PRICE_STEP * int(hand_buys.get(kind, 0))


func can_buy_hand(kind: String) -> bool:
	return phase == Phase.SHOP and kind in ["inside", "outside"] and cash >= hand_price(kind) and int(hand_size.get(kind, 0)) < Content.HAND_MAX


func buy_hand(kind: String) -> bool:
	if not can_buy_hand(kind):
		return false
	cash -= hand_price(kind)
	hand_buys[kind] = int(hand_buys.get(kind, 0)) + 1
	hand_size[kind] = int(hand_size.get(kind, 0)) + 1
	note("Cage: +1 %s chip per spin (now %d)" % [kind, hand_size[kind]])
	changed.emit()
	return true


## What a chip sells for: half the price of each stacked copy (less if flawed), plus $1 for every
## level above the first, up to $6, so trying a build and changing direction isn't all loss.
static func sell_value(kind: String, copies: int, level: int, flaw: String) -> int:
	var base: float = Content.CHIPS[kind].price * copies * Content.SELL_SHARE * (Content.FENCE_SHARE if flaw != "" else 1.0)
	return int(base) + mini(Content.SELL_LEVEL_MAX, maxi(0, level - 1) * Content.SELL_PER_LEVEL)


## Sell a chip waiting in the rack (half its price, like one on the felt).
func sell_rack(index: int) -> bool:
	if phase != Phase.SHOP or index < 0 or index >= inventory.size():
		return false
	var it: Dictionary = inventory[index]
	var got := sell_value(it.kind, int(it.get("copies", 1)), int(it.get("value", 1)), str(it.get("flaw", "")))
	cash += got
	log_cash("Sold chips", got)
	inventory.remove_at(index)
	changed.emit()
	return true


func sell_chip(chip_id: int) -> bool:
	var c = felt.find(chip_id)
	if phase != Phase.SHOP or c == null or c.is_bet() or c.flaw == "sticky":
		return false
	var got := sell_value(c.kind, c.copies, c.value, c.flaw)
	cash += got
	log_cash("Sold chips", got)
	fresh.erase(str(chip_id))
	felt.remove(chip_id)
	changed.emit()
	return true


## Pick a placed chip back up into the inventory to move it.
func pick_up(chip_id: int) -> bool:
	if is_fresh(chip_id):   # placed since the last spin: moving it is free
		return unplace(chip_id)
	var c = felt.find(chip_id)
	if phase != Phase.SHOP or c == null or c.is_bet() or c.flaw == "sticky" or cash < Content.RELOCATE_PRICE:
		return false
	cash -= Content.RELOCATE_PRICE
	var inv := {"kind": c.kind, "value": c.value}
	if c.flaw != "":
		inv.flaw = c.flaw
	if c.mod != "":
		inv.mod = c.mod
	if c.copies > 1:
		inv.copies = c.copies
	inventory.append(inv)
	felt.remove(chip_id)
	changed.emit()
	return true


## True while a rack chip is waiting that could go somewhere on the felt. The UI makes you
## place those before leaving the Cage or spinning.
func has_unplaced_chips() -> bool:
	for item in inventory:
		for k in felt.board.all_bet_keys():
			if can_place_chip(item.kind, k):
				return true
	return false


func leave_shop() -> bool:
	if phase != Phase.SHOP or shop.pending_upgrade != "" or not shop.get("pending_ball", {}).is_empty() or shop.get("pending_rule", "") != "":
		return false
	_start_table()
	return true
