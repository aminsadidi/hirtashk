extends GdUnitTestSuite
## جشن‌های سال: تاریخ شمسی، قانون هر جشن برای هر دو طرف و جایزه‌ها.

const HOUR: int = 3600


## ظهر تهران در روز شمسی.
static func at(year: int, month: int, day: int) -> int:
	var d: int = Jalali.ANCHOR_DAY
	while Jalali.from_day(d) != {"year": year, "month": month, "day": day}:
		d += 1
	return d * 86400 + 8 * HOUR


func _start(id: String) -> MatchSession:
	var s: MatchSession = MatchSession.start(5, BotSim.DECK, BotSim.DECK, ["hirtashk", "hirtashk"], PassiveBot.new())
	s.join_festival(id)
	return s


func test_dates() -> void:
	assert_dict(Festival.today(at(1406, 1, 1))).is_equal({"id": "nowruz", "key": "nowruz-1406", "left": 13})
	assert_dict(Festival.today(at(1406, 1, 13))).is_equal({"id": "nowruz", "key": "nowruz-1406", "left": 1})
	assert_dict(Festival.today(at(1406, 1, 14))).is_empty()
	assert_dict(Festival.today(at(1405, 4, 13))).contains_key_value("id", "tirgan")
	assert_dict(Festival.today(at(1405, 7, 16))).contains_key_value("id", "mehregan")
	assert_dict(Festival.today(at(1405, 9, 30))).contains_key_value("id", "yalda")
	assert_dict(Festival.today(at(1405, 10, 7))).is_equal({"id": "yalda", "key": "yalda-1405", "left": 1}) # از ماه می‌گذرد
	assert_dict(Festival.today(at(1405, 10, 8))).is_empty()


func test_rules_are_the_same_for_both_sides() -> void:
	var plain: MatchSession = _start("")
	var yalda: MatchSession = _start("yalda")
	var nowruz: MatchSession = _start("nowruz")
	var tirgan: MatchSession = _start("tirgan")
	var mehregan: MatchSession = _start("mehregan")
	for p: int in 2:
		assert_int(yalda.state.players[p].hand.size()).is_equal(plain.state.players[p].hand.size() + Festival.YALDA_CARDS)
		assert_int(nowruz.state.players[p].farr).is_equal(2)
		assert_int(tirgan.state.players[p].farr).is_equal(1)
		for c: CardInstance in mehregan.state.players[p].deck + mehregan.state.players[p].hand:
			var def: CardDef = mehregan.state.db.cards[c.def_id]
			assert_int(c.power()).is_equal(def.power + (1 if def.era == "myth" else 0))
	for turn: int in range(2, 7):
		for s: MatchSession in [plain, nowruz, tirgan]:
			s.end_turn()
		for p: int in 2:
			assert_int(nowruz.state.players[p].farr).is_equal(turn + 1)
			assert_int(tirgan.state.players[p].farr).is_equal(turn + (Festival.TIRGAN_FARR if turn == 6 else 0))
			assert_int(plain.state.players[p].farr).is_equal(turn)


func test_a_festival_match_always_finishes() -> void:
	for id: String in ["nowruz", "tirgan", "mehregan", "yalda"]:
		for i: int in 5:
			var s: MatchSession = MatchSession.start(100 + i, BotSim.DECK, BotSim.DECK, ["hirtashk", "zal"])
			s.join_festival(id)
			while s.state.phase != MatchState.PHASE_ENDED:
				s.pending = GreedyBot.new().choose(s.state, 0)
				assert_array(s.end_turn()).is_not_empty()


func test_prizes_come_once_per_festival() -> void:
	var p: Profile = Profile.new_profile(1, PlayerData.content())
	var m: Dictionary = {}
	var now: int = at(1405, 9, 30)
	var coins: int = p.collection.coins
	assert_dict(Festival.win(m, p, now)).is_equal({"coins": 40})
	assert_int(p.collection.coins).is_equal(coins + 40)
	assert_dict(Festival.win(m, p, now)).is_empty()
	assert_dict(Festival.win(m, p, now)).is_equal({"pack": "pack_s"})
	for i: int in 3:
		assert_dict(Festival.win(m, p, now)).is_empty()
	assert_dict(Festival.win(m, p, now)).is_equal({"gems": 5})
	assert_int(p.gems).is_equal(5)
	for i: int in 5:
		assert_dict(Festival.win(m, p, now)).is_empty()
	assert_int(m[Festival.KEY]["done"]).is_equal(1)
	assert_dict(Festival.win(m, p, at(1406, 1, 3))).is_equal({"coins": 40}) # جشن بعدی از نو
	assert_int(m[Festival.KEY]["done"]).is_equal(1)
	assert_dict(Festival.win(m, p, at(1406, 2, 3))).is_empty() # روز معمولی


func test_full_pack_slots_pay_coins_and_broken_state_is_healed() -> void:
	var p: Profile = Profile.new_profile(1, PlayerData.content())
	while p.chests.add("pack_s"):
		pass
	var now: int = at(1405, 9, 30)
	var m: Dictionary = {Festival.KEY: {"key": "yalda-1405", "wins": 2.0, "done": "x"}}
	assert_dict(Festival.win(m, p, now)).is_equal({"coins": Festival.FULL_SLOTS_COINS})
	m[Festival.KEY] = 5
	assert_int(Festival.state(m, now)["wins"]).is_equal(0)


func test_the_seventh_nowruz_win_also_gives_its_card_back_once() -> void:
	var p: Profile = Profile.new_profile(1, PlayerData.content())
	var m: Dictionary = {}
	for i: int in 6:
		Festival.win(m, p, at(1406, 1, 2))
	assert_array(p.looks).is_empty()
	assert_dict(Festival.win(m, p, at(1406, 1, 2))).is_equal({"gems": 5, "look": "back_nowruz"})
	assert_array(p.looks).is_equal(["back_nowruz"])
	for i: int in 6:
		Festival.win(m, p, at(1407, 1, 2))
	assert_dict(Festival.win(m, p, at(1407, 1, 2))).is_equal({"gems": 5}) # سال بعد دیگر دارد
