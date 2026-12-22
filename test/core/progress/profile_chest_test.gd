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
	assert_str(Profile.on_win(p)).is_equal(Profile.CYCLE[0])


func test_no_advance_when_full() -> void:
	var p: Profile = _p()
	for i: int in 4:
		Profile.on_win(p)
	assert_int(p.cycle_pos).is_equal(4)
	assert_str(Profile.on_win(p)).is_equal("")
	assert_int(p.cycle_pos).is_equal(4)


func test_packs_give_only_different_cards() -> void:
	var p: Profile = _p()
	for type: String in ChestRoll.PACKS:
		var cfg: Dictionary = ChestRoll.PACKS[type]
		for i: int in 40:
			var coins: int = p.collection.coins
			var r: Dictionary = _open(p, type)
			assert_int(r["coins"]).is_equal(0)
			assert_int(p.collection.coins).is_equal(coins)
			assert_int(r["cards"].size()).is_equal(cfg["picks"])
			var total: int = 0
			var ids: Dictionary = {}
			for c: Dictionary in r["cards"]:
				total += c["copies"]
				ids[c["id"]] = true
			assert_int(total).is_equal(cfg["copies"])
			assert_int(ids.size()).is_equal(cfg["picks"])


func test_pouches_give_only_coins_and_leave_pity_alone() -> void:
	var p: Profile = _p()
	p.pity = 12
	for type: String in ChestRoll.POUCHES:
		var cfg: Dictionary = ChestRoll.POUCHES[type]
		for i: int in 40:
			var before: int = p.collection.coins
			var r: Dictionary = _open(p, type)
			assert_array(r["cards"]).is_empty()
			assert_int(r["coins"]).is_between(cfg["min"], cfg["max"])
			assert_int(p.collection.coins).is_equal(before + r["coins"])
	assert_int(p.pity).is_equal(12)


## جدا شدن کارت و سکه اقتصاد را عوض نمی‌کند: میانگین یک چرخه‌ی کامل نزدیک صندوق‌های قدیم است.
func test_a_full_cycle_pays_like_the_old_chests() -> void:
	var old: Vector2 = Vector2.ZERO
	for type: String in BotCollection.CYCLE:
		var c: Dictionary = ChestRoll.CHESTS[type]
		old += Vector2((c["min"] + c["max"]) / 2.0, c["copies"])
	var fresh: Vector2 = Vector2.ZERO
	for type: String in Profile.CYCLE:
		if ChestRoll.PACKS.has(type):
			fresh.y += ChestRoll.PACKS[type]["copies"]
		else:
			fresh.x += (ChestRoll.POUCHES[type]["min"] + ChestRoll.POUCHES[type]["max"]) / 2.0
	assert_float(fresh.x / old.x).is_between(0.9, 1.1)
	assert_float(fresh.y / old.y).is_between(0.9, 1.1)


func test_copies_split_remainder_to_first() -> void:
	var r: Dictionary = _open(_p(), "pack_m")
	assert_array(r["cards"].map(func(c: Dictionary) -> int: return c["copies"])).is_equal([3, 3, 3, 3])


func test_same_seed_same_rewards() -> void:
	var a: Profile = _p(99)
	var b: Profile = _p(99)
	for t: String in ["pack_s", "pouch_m", "pack_m", "pack_l"]:
		assert_dict(_open(a, t)).is_equal(_open(b, t))
	assert_dict(a.to_dict()).is_equal(b.to_dict())


func test_round_trip_mid_way_same_next_rewards() -> void:
	var a: Profile = _p(5)
	_open(a, "pack_l")
	_open(a, "pouch_m")
	var b: Profile = Profile.from_dict(a.to_dict(), TestFixture.db())
	for t: String in ["pack_l", "pouch_s", "pack_m"]:
		assert_dict(_open(a, t)).is_equal(_open(b, t))
	assert_dict(a.to_dict()).is_equal(b.to_dict())


func test_pity_forces_legendary_and_resets() -> void:
	var p: Profile = _p()
	p.pity = 30
	var r: Dictionary = _open(p, "pack_s")
	assert_str(TestFixture.db().cards[r["cards"][0]["id"]].rarity).is_equal("legendary")
	assert_int(p.pity).is_equal(0)


func test_pity_counts_up_without_legendary() -> void:
	var p: Profile = _p()
	var streak: int = 0
	for i: int in 60:
		var had: bool = false
		var r: Dictionary = _open(p, "pack_s")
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
		for c: Dictionary in _open(p, "pack_l")["cards"]:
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
	assert_int(r["cards"].size()).is_equal(3)
	assert_bool(p.chests.slots[0] == null).is_true()
	assert_int(p.collection.coins).is_equal(r["coins"])
