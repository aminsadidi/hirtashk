extends GdUnitTestSuite
## ابزار تعادل: آمار خوش‌ساخت و قطعی برای یک seed.


func test_stats_well_formed() -> void:
	var recs: Array[Dictionary] = BalanceStats.new().run(20, 7, false)
	var st: Dictionary = BalanceStats.aggregate(recs)
	assert_int(st["matches"]).is_equal(20)
	assert_float(st["avg_turns"]).is_equal(6.0)
	assert_float(st["draw_rate"]).is_between(0.0, 1.0)
	var total: int = 0
	for id: String in st["cards"]:
		var c: Dictionary = st["cards"][id]
		total += c["n_deck"]
		assert_int(c["n_played"]).is_less_equal(c["n_deck"])
		assert_float(c["lo"]).is_less_equal(c["wr_played"] + 0.0001)
		assert_float(c["hi"]).is_greater_equal(c["wr_played"] - 0.0001)
	assert_int(total).is_equal(20 * 2 * MatchConfig.DECK_SIZE)
	var cmd_n: int = 0
	for k: String in st["commanders"]:
		cmd_n += st["commanders"][k]["n"]
	assert_int(cmd_n).is_equal(40)
	assert_str(BalanceStats.format(st)).contains("| card |")


func test_deterministic_for_seed() -> void:
	var sim: BalanceStats = BalanceStats.new()
	var a: Dictionary = BalanceStats.aggregate(sim.run(20, 7, false))
	var b: Dictionary = BalanceStats.aggregate(sim.run(20, 7, false))
	var c: Dictionary = BalanceStats.aggregate(sim.run(20, 8, false))
	assert_str(JSON.stringify(a, "", true)).is_equal(JSON.stringify(b, "", true))
	assert_str(JSON.stringify(a, "", true)).is_not_equal(JSON.stringify(c, "", true))


func test_wilson_interval() -> void:
	var ci: Array[float] = BalanceStats.wilson(0.5, 100)
	assert_float(ci[0]).is_equal_approx(0.404, 0.005)
	assert_float(ci[1]).is_equal_approx(0.596, 0.005)
