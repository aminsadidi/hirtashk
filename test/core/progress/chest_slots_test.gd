extends GdUnitTestSuite
## M3-d: چرخه‌ی عمر جایگاه‌های صندوق.


func test_add_until_full() -> void:
	var s: ChestSlots = ChestSlots.new()
	for i: int in 4:
		assert_bool(s.add("pack_s")).is_true()
	assert_bool(s.is_full()).is_true()
	assert_bool(s.add("pack_l")).is_false()


func test_unlock_lifecycle() -> void:
	var s: ChestSlots = ChestSlots.new()
	s.add("pack_s")
	assert_str(s.status(0, 100)).is_equal("locked")
	assert_str(s.start_unlock(0, 1000)).is_equal("")
	assert_str(s.status(0, 1899)).is_equal("unlocking")
	assert_int(s.seconds_left(0, 1000)).is_equal(900)
	assert_int(s.seconds_left(0, 1899)).is_equal(1)
	assert_str(s.status(0, 1900)).is_equal("ready")
	assert_int(s.seconds_left(0, 5000)).is_equal(0)
	assert_str(s.start_unlock(0, 5000)).is_equal("not_locked")


func test_busy_and_not_locked() -> void:
	var s: ChestSlots = ChestSlots.new()
	s.add("pouch_m")
	s.add("pack_l")
	assert_str(s.start_unlock(0, 0)).is_equal("")
	assert_str(s.start_unlock(1, 10)).is_equal("busy")
	assert_str(s.start_unlock(0, 10)).is_equal("busy")
	assert_str(s.start_unlock(1, 10800)).is_equal("")
	assert_int(s.seconds_left(1, 10800)).is_equal(28800)


func test_take_and_round_trip() -> void:
	var s: ChestSlots = ChestSlots.new()
	s.add("pack_s")
	s.add("pack_l")
	s.start_unlock(1, 50)
	s.take(0)
	var r: ChestSlots = ChestSlots.from_dict(s.to_dict())
	assert_dict(r.to_dict()).is_equal(s.to_dict())
	assert_bool(r.slots[0] == null).is_true()
	assert_int(r.seconds_left(1, 50)).is_equal(28800)
