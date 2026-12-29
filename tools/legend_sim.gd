extends SceneTree
## godot --headless --path . -s res://tools/legend_sim.gd -- [seconds=50] [seed=1] [level=8]
## چند درصد بردها «ماندگار» می‌شوند؟ دو بات هم‌سطح با دسته‌های تصادفی می‌جنگند. فقط ابزار توسعه است.


func _init() -> void:
	var a: PackedStringArray = OS.get_cmdline_user_args()
	var seconds: int = int(a[0]) if a.size() > 0 else 50
	var seed_value: int = int(a[1]) if a.size() > 1 else 1
	var level: int = int(a[2]) if a.size() > 2 else 8
	var db: ContentDb = ContentDb.shared()
	var catalog: BotCatalog = BotCatalog.new()
	catalog.load_all(db)
	var ids: Array = db.cards.keys()
	ids.sort()
	var rng: Pcg32 = Pcg32.new(seed_value)
	var battles: int = 0
	var wins: int = 0
	var hairs: int = 0
	var gaps: Array[int] = []
	var end: int = Time.get_ticks_msec() + seconds * 1000
	while Time.get_ticks_msec() < end:
		var decks: Array = []
		for p: int in 2:
			var pool: Array = ids.duplicate()
			var deck: Array[String] = []
			while deck.size() < 12:
				deck.append(pool.pop_at(rng.range_int(0, pool.size() - 1)))
			decks.append(deck)
		var s: int = seed_value * 1000003 + battles
		var m: MatchSession = MatchSession.start(s, decks[0], decks[1], ["hirtashk", "zal"], catalog.make_bot(level, "balanced", s), [] as Array[String], ["", ""])
		var me: Bot = catalog.make_bot(level, "balanced", s + 1)
		var before: Dictionary = {}
		while m.state.phase != MatchState.PHASE_ENDED:
			before = LegendWin.standing(m.state)
			var acts: Array[PlayAction] = me.choose(m.state, 0)
			m.pending = acts if RulesEngine.validate_actions(m.state, 0, acts).is_empty() else ([] as Array[PlayAction])
			m.end_turn()
		battles += 1
		if m.state.winner != 0 or not m.state.end_reason in ["locations", "total"]:
			continue
		wins += 1
		hairs += 1 if LegendWin._by_a_hair(m.state) else 0
		if int(before["behind"]) >= 2:
			gaps.append(int(before["gap"]))
	gaps.sort()
	var steps: Dictionary = {}
	for limit: int in [0, 4, 6, 8, 10, 12, 15, 20]:
		steps[limit] = gaps.filter(func(g: int) -> bool: return g <= -limit).size()
	print("LEGEND battles=%d wins=%d hair=%d comeback_by_gap=%s" % [battles, wins, hairs, steps])
	quit()
