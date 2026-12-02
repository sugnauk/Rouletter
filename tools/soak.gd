extends SceneTree
## Memory soak for the felt previews: a late-game felt (60+ chips) through hundreds of layout
## changes and hovers, the way a long run churns them. Logs static memory and the cache size.
##   godot --headless --path . -s tools/soak.gd -- [cycles=300]
func _init():
	var S = load("res://core/showcase.gd")
	var Preview = load("res://core/preview.gd")
	var cycles := 300
	for a in OS.get_cmdline_user_args():
		if a.begins_with("cycles="):
			cycles = int(a.substr(7))
	var felt = S.build(S.REELS[0])
	for n in range(1, 37):   # pile on more chips: a crowded late-game felt
		felt.add_chip("perm", "S%d" % n, 6)
	for n in range(1, 30, 3):
		felt.add_chip("box_office", "COL%d" % (1 + n % 3), 4)
	var base: int = OS.get_static_memory_usage()
	print("SOAK chips %d, start %.1f MB" % [felt.chips.size(), base / 1048576.0])
	var kinds := ["perm", "magnet", "kingmaker", "black_cat", "tower", "pillar"]
	for i in range(cycles):
		felt.spin_no = 1 + i % 6            # every spin is a new layout to the previews
		felt.hit_streak = i % 5
		felt.last_pocket = i % 37
		Preview.fill_spins(felt, 1 << 30)
		for k in range(3):                  # a few hovers per spin
			Preview.pays_on_try(felt, kinds[(i + k) % kinds.size()], "S%d" % (1 + (i * 7 + k) % 36), 1, "", 1 << 30)
		if i % 50 == 49:
			print("SOAK %4d cycles: %.1f MB (+%.1f), cache %s" % [i + 1, OS.get_static_memory_usage() / 1048576.0,
				(OS.get_static_memory_usage() - base) / 1048576.0, str(Preview.stats() if Preview.has_method("stats") else Preview._cache.size())])
	quit()
