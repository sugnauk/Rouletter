extends SceneTree
## Synergy check:  godot --headless --path . --script res://tools/team_check.gd
## Expected Take a spin of a few hand-built teams of chips vs random sets of six (same levels).
const FeltState := preload("res://core/felt_state.gd")
const Resolver := preload("res://core/resolver.gd")
const Content := preload("res://core/content.gd")
func ev(spec: Array) -> float:
	var f = FeltState.new("european")
	for c in spec: f.add_chip(c[0], c[1], c[2])
	f.add_chip("bet", "RED", 3)
	f.add_chip("bet", "DOZ2", 2)
	return Resolver.expected_value(f).take
func _initialize():
	var L := int(OS.get_environment("LV")) if OS.get_environment("LV") != "" else 3
	var teams := {
		"Box band (Amplifier, Even Stevens, Box Office, Odds Maker, Crescendo, Coin Purse)": [["amplifier","ODD",L],["even_stevens","RED",L],["box_office","DOZ2",L],["odds_maker","RED",L],["crescendo","S19",L],["coin_purse","DOZ1",L]],
		"Spotlight square (Spotlight, Kingmaker, Heart of Gold, Keystone, Perm, Block Party on 17)": [["spotlight","S17",L],["kingmaker","S17",L],["heart_of_gold","S17",L],["keystone","S17",L],["perm","S17",L],["block_party","S17",L]],
		"Wheel block (Block Party, Porch Light, Clover, Perm x2, Wheel Spoke round 17)": [["block_party","S17",L],["porch_light","S25",L],["clover","S34",L],["perm","S6",L],["perm","S2",L],["wheel_spoke","S21",L]],
		"True Colours red (True Colours, Red Herring, Perm x3, Crescendo on reds)": [["true_colours","S1",L],["red_herring","S3",L],["perm","S5",L],["perm","S7",L],["perm","S9",L],["crescendo","S12",L]],
	}
	var rng := RandomNumberGenerator.new()
	rng.seed = 9
	var kinds: Array = Content.CHIPS.keys()
	var tot := 0.0
	var N := 200
	for i in range(N):
		var spec := []
		var f = FeltState.new("european")
		for j in range(6):
			var k: String = kinds[rng.randi() % kinds.size()]
			var key := "S%d" % rng.randi_range(1, 36)
			var sp: Dictionary = Content.CHIPS[k]
			if sp.get("zero_only", false): key = "S0"
			elif sp.get("even_only", false) or sp.get("box_only", false): key = ["RED","BLACK","ODD","EVEN"][rng.randi() % 4]
			elif sp.get("coldoz_only", false) or sp.get("column_only", false): key = "COL%d" % rng.randi_range(1, 3)
			elif sp.get("line_only", false): key = "SP1_2"
			elif not Content.target_numbers(k, f.board).is_empty():
				var ts: Array = Content.target_numbers(k, f.board)
				key = "S%d" % ts[rng.randi() % ts.size()]
			spec.append([k, key, L])
		tot += ev(spec)
	print("Random 6 chips at level %d: %.1f Take a spin (average of %d)" % [L, tot / N, N])
	for t in teams:
		print("%s: %.1f" % [t, ev(teams[t])])
	quit()
