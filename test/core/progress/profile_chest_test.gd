extends GdUnitTestSuite
## M3-d: دراپ، باز کردن صندوق، pity و تعیین‌پذیری.


func _p(seed_value: int = 7) -> Profile:
	return Profile.new_profile(seed_value, TestFixture.db())


func _open(p: Profile, type: String) -> Dictionary:
	return ChestRoll.open(p, type, p.rng)


func test_new_profile_has_starter() -> void:
	var p: Profile = _p()
	assert_int(p.collection.cards.size()).is_equal(12)
	assert_int(p.collection.level_of("topchi")).is_equal(1)


func test_drop_cycle_order() -> void:
	var p: Profile = _p()
	var got: Array[String] = []
	for i: int in 12:
		got.append(Profile.on_win(p))
		p.chests.take(0)
		for j: int in 4:
			p.chests.take(j)
	assert_array(got).is_equal(Profile.CYCLE)
	assert_str(Profile.on_win(p)).is_equal("wood")


func test_no_advance_when_full() -> void:
	var p: Profile = _p()
	for i: int in 4:
		Profile.on_win(p)
	assert_int(p.cycle_pos).is_equal(4)
	assert_str(Profile.on_win(p)).is_equal("")
	assert_int(p.cycle_pos).is_equal(4)


func test_coin_ranges_and_copies() -> void:
	var p: Profile = _p()
	for type: String in ["wood", "silver", "gold"]:
		var cfg: Dictionary = ChestRoll.CHESTS[type]
		for i: int in 40:
			var r: Dictionary = _open(p, type)
			assert_int(r["coins"]).is_between(cfg["min"], cfg["max"])
			assert_int(r["cards"].size()).is_equal(cfg["picks"])
			var total: int = 0
			for c: Dictionary in r["cards"]:
				total += c["copies"]
			assert_int(total).is_equal(cfg["copies"])


func test_copies_split_remainder_to_first() -> void:
	var r: Dictionary = _open(_p(), "gold")
	assert_array([r["cards"][0]["copies"], r["cards"][1]["copies"], r["cards"][2]["copies"]]).is_equal([8, 6, 6])
	r = _open(_p(), "silver")
	assert_int(r["cards"][0]["copies"]).is_equal(4)


func test_same_seed_same_rewards() -> void:
	var a: Profile = _p(99)
	var b: Profile = _p(99)
	for t: String in ["wood", "gold", "silver", "gold"]:
		assert_dict(_open(a, t)).is_equal(_open(b, t))
	assert_dict(a.to_dict()).is_equal(b.to_dict())


func test_round_trip_mid_way_same_next_rewards() -> void:
	var a: Profile = _p(5)
	_open(a, "gold")
	_open(a, "silver")
	var b: Profile = Profile.from_dict(a.to_dict(), TestFixture.db())
	for t: String in ["gold", "wood", "silver"]:
		assert_dict(_open(a, t)).is_equal(_open(b, t))
	assert_dict(a.to_dict()).is_equal(b.to_dict())


func test_pity_forces_legendary_and_resets() -> void:
	var p: Profile = _p()
	p.pity = 30
	var r: Dictionary = _open(p, "wood")
	assert_str(TestFixture.db().cards[r["cards"][0]["id"]].rarity).is_equal("legendary")
	assert_int(p.pity).is_equal(0)


func test_pity_counts_up_without_legendary() -> void:
	var p: Profile = _p()
	var streak: int = 0
	for i: int in 60:
		var had: bool = false
		var r: Dictionary = _open(p, "wood")
		for c: Dictionary in r["cards"]:
			had = had or TestFixture.db().cards[c["id"]].rarity == "legendary"
		streak = 0 if had else streak + 1
		assert_int(p.pity).is_equal(streak)
		assert_int(p.pity).is_less(31)


func test_new_cards_become_owned() -> void:
	var p: Profile = _p()
	var owned_before: int = p.collection.cards.size()
	var seen_new: bool = false
	for i: int in 30:
		for c: Dictionary in _open(p, "gold")["cards"]:
			assert_bool(p.collection.owns(c["id"])).is_true()
			seen_new = seen_new or c["new"]
	assert_bool(seen_new).is_true()
	assert_int(p.collection.cards.size()).is_greater(owned_before)


func test_open_ready() -> void:
	var p: Profile = _p()
	Profile.on_win(p)
	assert_dict(Profile.open_ready(p, 0, 0)).is_empty()
	p.chests.start_unlock(0, 100)
	assert_dict(Profile.open_ready(p, 0, 999)).is_empty()
	var r: Dictionary = Profile.open_ready(p, 0, 1000)
	assert_int(r["coins"]).is_between(10, 20)
	assert_bool(p.chests.slots[0] == null).is_true()
	assert_int(p.collection.coins).is_equal(r["coins"])
