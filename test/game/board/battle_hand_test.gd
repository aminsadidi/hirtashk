extends GdUnitTestSuite


func test_small_hand_uses_full_scale_and_clear_gap() -> void:
	assert_float(BattleHand.scale_for(4)).is_equal(BattleHand.SCALE_MAX)
	assert_float(BattleHand.step_for(4)).is_equal_approx(BattleHand.SLOT_WIDTH * BattleHand.SCALE_MAX, 0.01)


func test_hand_never_wider_than_screen() -> void:
	for count: int in range(1, 8):
		var slot: float = BattleHand.SLOT_WIDTH * BattleHand.scale_for(count)
		var width: float = BattleHand.step_for(count) * (count - 1) + slot
		assert_float(width).is_less_equal(BattleHand.USABLE_WIDTH + 0.01)


func test_full_hand_shrinks_but_stays_readable() -> void:
	assert_float(BattleHand.scale_for(7)).is_equal(BattleHand.SCALE_MIN)
