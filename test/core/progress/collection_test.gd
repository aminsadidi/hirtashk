extends GdUnitTestSuite
## M3-d: سطح کارت و کلکسیون.


func _col(copies: int, coins: int) -> Collection:
	var c: Collection = Collection.new()
	c.add_card("kaveh", copies)
	c.coins = coins
	return c


func test_level_up_costs() -> void:
	var c: Collection = _col(2, 10)
	assert_bool(c.can_level_up("kaveh")).is_true()
	assert_str(c.level_up("kaveh")).is_equal("")
	assert_int(c.level_of("kaveh")).is_equal(2)
	assert_int(c.cards["kaveh"]["copies"]).is_equal(0)
	assert_int(c.coins).is_equal(0)


func test_error_codes() -> void:
	assert_str(_col(0, 0).level_up("nope")).is_equal("not_owned")
	assert_str(_col(1, 99).level_up("kaveh")).is_equal("not_enough_copies")
	assert_str(_col(2, 9).level_up("kaveh")).is_equal("not_enough_coins")
	var c: Collection = _col(0, 0)
	c.cards["kaveh"]["level"] = 10
	assert_str(c.level_up("kaveh")).is_equal("max_level")


func test_full_ladder_to_max() -> void:
	var c: Collection = _col(1000, 10000)
	for i: int in 9:
		assert_str(c.level_up("kaveh")).is_equal("")
	assert_int(c.level_of("kaveh")).is_equal(10)
	assert_int(c.coins).is_equal(10000 - 6085)
	assert_int(c.cards["kaveh"]["copies"]).is_equal(1000 - 510)


func test_round_trip() -> void:
	var c: Collection = _col(5, 7)
	assert_dict(Collection.from_dict(c.to_dict()).to_dict()).is_equal(c.to_dict())
