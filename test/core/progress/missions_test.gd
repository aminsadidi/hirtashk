extends GdUnitTestSuite
## مأموریت‌های روزانه: انتخاب قطعی، پیشرفت، گرفتن یک‌باره، تغییر روز و خلاصه‌ی مسابقه.

const T0: int = 20000 * 86400 + 5000


func _ids(d: Dictionary) -> Array:
	var out: Array = []
	for m: Dictionary in d["list"]:
		out.append(m["id"])
	return out


func _win(extra: Dictionary = {}) -> Dictionary:
	var s: Dictionary = {"won": true, "rajaz_used": false, "cards_played_by_era": {"myth": 0, "kings": 0, "modern": 0},
		"max_location_power_won": 0, "kings_in_one_location": 0}
	s.merge(extra, true)
	return s


func test_same_day_and_seed_give_same_three_distinct_missions() -> void:
	var a: Dictionary = Missions.ensure({}, T0, 7)
	var b: Dictionary = Missions.ensure({}, T0 + 3000, 7)
	assert_array(_ids(a)).is_equal(_ids(b))
	assert_int(_ids(a).size()).is_equal(3)
	assert_int(Dictionary({_ids(a)[0]: 1, _ids(a)[1]: 1, _ids(a)[2]: 1}).size()).is_equal(3)


func test_other_days_and_seeds_vary() -> void:
	var seen: Dictionary = {}
	for day: int in 30:
		seen[str(_ids(Missions.ensure({}, (20000 + day) * 86400, 7)))] = true
	assert_int(seen.size()).is_greater(5)
	seen.clear()
	for sd: int in 30:
		seen[str(_ids(Missions.ensure({}, T0, sd)))] = true
	assert_int(seen.size()).is_greater(5)


func test_rewards_in_range_and_goals_positive() -> void:
	for m: Dictionary in Missions.POOL:
		assert_int(m["reward"]).is_between(20, 50)
		assert_int(m["goal"]).is_greater(0)


func test_record_progress_and_clamp() -> void:
	var d: Dictionary = {"day": Missions.day_of(T0), "seed": 1, "list": [
		{"id": "win2", "progress": 0, "claimed": false}, {"id": "myth5", "progress": 0, "claimed": false},
		{"id": "kings3", "progress": 0, "claimed": false}]}
	Missions.record(d, _win({"cards_played_by_era": {"myth": 3}, "kings_in_one_location": 3}), T0)
	assert_array(d["list"].map(func(m: Dictionary) -> int: return m["progress"])).is_equal([1, 3, 1])
	Missions.record(d, _win({"cards_played_by_era": {"myth": 4}}), T0)
	assert_array(d["list"].map(func(m: Dictionary) -> int: return m["progress"])).is_equal([2, 5, 1])


func test_loss_only_counts_card_missions() -> void:
	var d: Dictionary = {"day": Missions.day_of(T0), "seed": 1, "list": [
		{"id": "win2", "progress": 0, "claimed": false}, {"id": "rajaz_win", "progress": 0, "claimed": false},
		{"id": "play12", "progress": 0, "claimed": false}]}
	Missions.record(d, _win({"won": false, "rajaz_used": true, "cards_played_by_era": {"kings": 4}}), T0)
	assert_array(d["list"].map(func(m: Dictionary) -> int: return m["progress"])).is_equal([0, 0, 4])


func test_rajaz_and_big_location_missions() -> void:
	var d: Dictionary = {"day": Missions.day_of(T0), "seed": 1, "list": [
		{"id": "rajaz_win", "progress": 0, "claimed": false}, {"id": "big10", "progress": 0, "claimed": false},
		{"id": "win3", "progress": 0, "claimed": false}]}
	Missions.record(d, _win({"rajaz_used": true, "max_location_power_won": 9}), T0)
	assert_array(d["list"].map(func(m: Dictionary) -> int: return m["progress"])).is_equal([1, 0, 1])
	Missions.record(d, _win({"max_location_power_won": 10}), T0)
	assert_int(d["list"][1]["progress"]).is_equal(1)


func test_claim_once_adds_coins() -> void:
	var d: Dictionary = {"day": Missions.day_of(T0), "seed": 1, "list": [
		{"id": "win2", "progress": 1, "claimed": false}, {"id": "big10", "progress": 1, "claimed": false},
		{"id": "myth5", "progress": 0, "claimed": false}]}
	var c: Collection = Collection.new()
	assert_int(Missions.claim(d, 0, c)).is_equal(0)  # ناتمام
	assert_int(Missions.claim(d, 1, c)).is_equal(35)
	assert_int(Missions.claim(d, 1, c)).is_equal(0)  # دوباره نه
	assert_int(Missions.claim(d, 9, c)).is_equal(0)
	assert_int(c.coins).is_equal(35)


func test_day_rollover_resets_but_same_day_keeps_progress() -> void:
	var d: Dictionary = Missions.ensure({}, T0, 3)
	d["list"][0]["progress"] = 1
	Missions.ensure(d, T0 + 60000, 3)  # هنوز همان روز (T0 ساعت ۱۷:۵۳ تهران)
	assert_int(d["list"][0]["progress"]).is_equal(1)
	Missions.ensure(d, T0 + 86400, 3)
	assert_int(d["day"]).is_equal(Missions.day_of(T0) + 1)
	assert_int(d["list"][0]["progress"]).is_equal(0)


func test_record_after_midnight_starts_fresh_day() -> void:
	var d: Dictionary = Missions.ensure({}, T0, 3)
	Missions.record(d, _win(), T0 + 86400)
	assert_int(d["day"]).is_equal(Missions.day_of(T0) + 1)


func test_float_json_and_garbage_state_are_handled() -> void:
	var d: Dictionary = Missions.ensure({}, T0, 3)
	var back: Dictionary = JSON.parse_string(JSON.stringify(d))
	var list_before: Array = _ids(d)
	Missions.ensure(back, T0, 99)
	assert_array(_ids(back)).is_equal(list_before)
	assert_bool(back["list"][0]["progress"] is int).is_true()
	var bad: Dictionary = Missions.ensure({"day": "x", "list": 5, "seed": "y"}, T0, 3)
	assert_int(bad["list"].size()).is_equal(3)


func test_seconds_left() -> void:
	var midnight: int = 86400 * 5 - DayClock.TEHRAN_OFFSET # نیمه‌شب تهران
	assert_int(Missions.seconds_left(midnight)).is_equal(86400)
	assert_int(Missions.seconds_left(midnight + 86399)).is_equal(1)


func test_day_flips_at_tehran_midnight_not_utc_midnight() -> void:
	var utc_midnight: int = 20000 * 86400
	assert_int(Missions.day_of(utc_midnight)).is_equal(Missions.day_of(utc_midnight - 1)) # ۰۳:۳۰ تهران: روز عوض نمی‌شود
	var tehran_midnight: int = utc_midnight + 86400 - DayClock.TEHRAN_OFFSET
	assert_int(Missions.day_of(tehran_midnight)).is_equal(Missions.day_of(tehran_midnight - 1) + 1)


func test_summarize_final_state() -> void:
	var s: MatchState = BotSim.play(GreedyBot.new(), GreedyBot.new(), 11)
	var sum: Dictionary = Missions.summarize(s, 0, true)
	assert_bool(sum["won"]).is_equal(s.winner == 0)
	assert_bool(sum["rajaz_used"]).is_true()
	var on_board: int = 0
	for l: LocationState in s.locations:
		on_board += l.cards[0].size()
	on_board += s.players[0].graveyard.size()
	var total: int = 0
	for era: String in sum["cards_played_by_era"]:
		total += sum["cards_played_by_era"][era]
	assert_int(total).is_equal(on_board)
	assert_int(sum["kings_in_one_location"]).is_between(0, 4)
	var other: Dictionary = Missions.summarize(s, 1)
	assert_bool(other["won"]).is_equal(s.winner == 1)
	assert_bool(other["rajaz_used"]).is_false()


func test_summarize_power_of_won_location() -> void:
	var s: MatchState = BotSim.play(GreedyBot.new(), GreedyBot.new(), 5)
	var best: int = 0
	for i: int in 3:
		var mine: int = RulesEngine.location_power(s, i, 0)
		if mine > RulesEngine.location_power(s, i, 1):
			best = maxi(best, mine)
	assert_int(Missions.summarize(s, 0)["max_location_power_won"]).is_equal(best)


## کارتی که در نبرد نابود شد هم «بازی شده» بود.
func test_destroyed_cards_count_as_played() -> void:
	var s: MatchState = BotSim.play(GreedyBot.new(), GreedyBot.new(), 11)
	var before: Dictionary = Missions.summarize(s, 0)["cards_played_by_era"]
	for l: LocationState in s.locations:
		if not l.cards[0].is_empty():
			s.players[0].graveyard.append(l.cards[0].pop_back())
			break
	assert_dict(Missions.summarize(s, 0)["cards_played_by_era"]).is_equal(before)
