extends GdUnitTestSuite
## M3-d: سطح کارت و کلکسیون.


func _col(copies: int, coins: int) -> Collection:
	var c: Collection = Collection.new()
	c.add_card("kaveh", copies)
	c.coins = coins
	return c


func test_level_up_costs() -> void:
	var c: Collection = _col(2, 20)
	assert_bool(c.can_level_up("kaveh")).is_true()
	assert_str(c.level_up("kaveh")).is_equal("")
	assert_int(c.level_of("kaveh")).is_equal(2)
	assert_int(c.cards["kaveh"]["copies"]).is_equal(0)
	assert_int(c.coins).is_equal(0)


func test_error_codes() -> void:
	assert_str(_col(0, 0).level_up("nope")).is_equal("not_owned")
	assert_str(_col(0, 99).level_up("kaveh")).is_equal("not_enough_copies")
	assert_str(_col(2, 19).level_up("kaveh")).is_equal("not_enough_coins")
	var c: Collection = _col(0, 0)
	c.cards["kaveh"]["level"] = 10
	assert_str(c.level_up("kaveh")).is_equal("max_level")


func test_full_ladder_to_max() -> void:
	var c: Collection = _col(2000, 10000)
	for i: int in 9:
		assert_str(c.level_up("kaveh")).is_equal("")
	assert_int(c.level_of("kaveh")).is_equal(10)
	assert_int(c.coins).is_equal(10000 - 7900)
	assert_int(c.cards["kaveh"]["copies"]).is_equal(2000 - 1125)


func test_round_trip() -> void:
	var c: Collection = _col(5, 7)
	assert_dict(Collection.from_dict(c.to_dict()).to_dict()).is_equal(c.to_dict())


## کارت کمیاب‌تر نسخه‌ی کمتری می‌خواهد و هر سطح از قبلی سخت‌تر یا برابر است.
func test_rarer_cards_need_fewer_copies_and_costs_only_grow() -> void:
	var previous: int = 1 << 30
	for rarity: String in ChestRoll.RARITIES:
		var total: int = 0
		for lv: int in range(1, Collection.MAX_LEVEL):
			total += Collection.copies_for(rarity, lv)
			if lv > 1:
				assert_int(Collection.copies_for(rarity, lv)).is_greater_equal(Collection.copies_for(rarity, lv - 1))
		assert_int(total).is_less(previous)
		previous = total
	assert_int(Collection.copies_for("common", Collection.MAX_LEVEL)).is_equal(0)


func test_cost_follows_the_card_rarity() -> void:
	var p: Profile = Profile.new_profile(1, PlayerData.content())
	p.collection.cards["rostam"]["level"] = 9
	p.collection.cards["chapar"]["level"] = 9
	assert_int(p.collection.copies_needed("rostam")).is_equal(12)
	assert_int(p.collection.copies_needed("chapar")).is_equal(520)
