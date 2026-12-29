extends GdUnitTestSuite
## «پیروزی ماندگار» باید کم‌یاب، راست و پایدار باشد.

const SAVE: String = "user://legend_test_save.json"
const NOW: int = 1800000000


func before_test() -> void:
	_clean()


func after_test() -> void:
	_clean()


func _clean() -> void:
	for f: String in [SAVE, SAVE + ".bak", SAVE + ".tmp"]:
		if FileAccess.file_exists(f):
			DirAccess.remove_absolute(f)


## powers: برای هر سنگر [ما، حریف].
func _state(powers: Array, stake: int = 2, reason: String = "locations") -> MatchState:
	var s: MatchState = MatchState.new()
	s.db = ContentDb.shared()
	s.winner = 0
	s.end_reason = reason
	s.stake = stake
	s.turn = 6
	var uid: int = 1
	for i: int in 3:
		var loc: LocationState = LocationState.new()
		loc.def_id = ["damavand", "bisotun", "tabriz"][i]
		loc.revealed = true
		for p: int in 2:
			var c: CardInstance = CardInstance.new()
			c.uid = uid
			c.owner = p
			c.def_id = ["rostam", "arash", "kaveh"][i]
			c.power_base = powers[i][p]
			loc.cards[p].append(c)
			uid += 1
		s.locations.append(loc)
	return s


func test_a_normal_win_and_a_retreat_are_not_legends() -> void:
	var even: Dictionary = {"behind": 1, "gap": -2, "cards": []}
	assert_str(LegendWin.why(even, _state([[9, 2], [8, 3], [1, 5]]), false)).is_empty()
	assert_str(LegendWin.why({"behind": 3, "gap": -40}, _state([[9, 2], [8, 3], [1, 5]], 8, "retreat"), true)).is_empty()
	var lost: MatchState = _state([[1, 9], [1, 9], [1, 9]])
	lost.winner = 1
	assert_str(LegendWin.why({"behind": 3, "gap": -40}, lost, true)).is_empty()


func test_each_reason_needs_its_own_deed() -> void:
	var s: MatchState = _state([[9, 2], [8, 3], [1, 5]])
	assert_str(LegendWin.why({}, s, true)).is_equal("boss")
	assert_str(LegendWin.why({}, s, false, LegendWin.GIANT_RATING)).is_equal("giant")
	assert_str(LegendWin.why({"behind": 2, "gap": -LegendWin.COMEBACK_BEHIND}, s, false)).is_equal("comeback")
	assert_str(LegendWin.why({"behind": 1, "gap": -LegendWin.COMEBACK_BEHIND}, s, false)).is_empty()
	assert_str(LegendWin.why({"behind": 2, "gap": 1 - LegendWin.COMEBACK_BEHIND}, s, false)).is_empty()
	assert_str(LegendWin.why({}, _state([[9, 8], [6, 5], [1, 5]], LegendWin.HAIR_STAKE), false)).is_equal("hair")
	assert_str(LegendWin.why({}, _state([[9, 8], [6, 5], [1, 5]], LegendWin.HAIR_STAKE - 1), false)).is_empty()
	assert_str(LegendWin.why({}, _state([[9, 8], [7, 5], [1, 5]], LegendWin.HAIR_STAKE), false)).is_empty()


func test_the_hero_is_the_last_card_that_won_a_place() -> void:
	var s: MatchState = _state([[9, 2], [8, 3], [20, 25]])
	assert_str(LegendWin.hero(s, {"cards": [1, 5]}).def_id).is_equal("arash") # رستم از قبل بود؛ کاوه سنگرش را نبرد
	assert_str(LegendWin.hero(s, {"cards": [1, 3, 5]}).def_id).is_equal("rostam")


func test_at_most_one_in_seven_days_even_when_the_clock_goes_back() -> void:
	var m: Dictionary = {}
	assert_bool(LegendWin.due(m, NOW)).is_true()
	var s: MatchState = _state([[9, 2], [8, 3], [1, 5]])
	LegendWin.add(m, LegendWin.entry(s, {}, "boss", "دیو", NOW))
	assert_bool(LegendWin.due(m, NOW + 7 * 86400 - 1)).is_false()
	assert_bool(LegendWin.due(m, NOW - 90 * 86400)).is_false()
	assert_bool(LegendWin.due(m, NOW + 7 * 86400)).is_true()
	for i: int in 20:
		LegendWin.add(m, LegendWin.entry(s, {}, "boss", "دیو", NOW + i))
	assert_int(LegendWin.list(m).size()).is_equal(LegendWin.KEEP)
	assert_int(LegendWin.list(m)[0]["at"]).is_equal(NOW + 19)


func test_damaged_entries_are_dropped() -> void:
	assert_array(LegendWin.list({"legends": 3})).is_empty()
	assert_array(LegendWin.list({"legends": {"list": [1, {"hero": 2, "why": "boss"}, {"hero": "rostam", "why": "x"}]}})).is_empty()
	var ok: Array[Dictionary] = LegendWin.list({"legends": {"list": [{"hero": "rostam", "why": "hair", "at": "x", "score": [[1, 2], ["tabriz", 3.0, 4.0]]}]}})
	assert_int(ok.size()).is_equal(1)
	assert_int(ok[0]["at"]).is_equal(0)
	assert_array(ok[0]["score"]).is_equal([["tabriz", 3, 4]])


func test_it_is_kept_in_the_save_and_beginners_wait() -> void:
	var s: MatchState = _state([[9, 2], [8, 3], [1, 5]])
	var before: Dictionary = {"behind": 2, "gap": -30, "cards": []}
	assert_dict(LegendKeeper.keep(s, before, false, 0, "دیو", NOW, SAVE)).is_empty() # هنوز پنج برد ندارد
	for i: int in LegendKeeper.MIN_WINS:
		PlayerData.record_missions({"won": true, "cards": ["arash"]}, SAVE, NOW)
	var kept: Dictionary = LegendKeeper.keep(s, before, false, 0, "دیو", NOW, SAVE)
	assert_str(kept["why"]).is_equal("comeback")
	assert_dict(LegendWin.list(PlayerData.load(SAVE).missions)[0]).is_equal(kept)
	assert_dict(LegendKeeper.keep(s, before, true, 0, "دیو", NOW + 86400, SAVE)).is_empty()


func test_every_reason_and_the_date_have_words() -> void:
	for why: String in LegendWin.WHYS:
		assert_str(tr("LEGEND_WHY_" + why.to_upper())).is_not_equal("LEGEND_WHY_" + why.to_upper())
	assert_str(LegendPoster.date_text(1798482600)).is_equal("۷ دی ۱۴۰۵")
