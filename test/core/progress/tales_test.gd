extends GdUnitTestSuite
## قصه‌های شب: روزی یک شب با دو مأموریت باز می‌شود و هیچ حالت خرابی بازی را نمی‌خواباند.


func _missions(day: int, done: int) -> Dictionary:
	var list: Array = []
	for i: int in Missions.COUNT:
		var def: Dictionary = Missions.POOL[i]
		list.append({"id": def["id"], "progress": def["goal"] if i < done else 0, "claimed": false})
	return {"day": day, "seed": 1, "list": list}


func test_first_night_is_open_from_the_start() -> void:
	var m: Dictionary = {}
	assert_int(Tales.state(m)["open"]).is_equal(1)
	assert_bool(Tales.has_unread(m, 21)).is_true()


func test_two_missions_open_one_night_and_only_one_a_day() -> void:
	var m: Dictionary = _missions(100, 1)
	assert_bool(Tales.earn(m, 21)).is_false()
	assert_int(Tales.left_today(m)).is_equal(1)
	var kept: Dictionary = m[Tales.KEY]
	m = _missions(100, 2)
	m[Tales.KEY] = kept
	assert_bool(Tales.earn(m, 21)).is_true()
	assert_int(Tales.state(m)["open"]).is_equal(2)
	assert_int(Tales.left_today(m)).is_equal(-1)
	assert_bool(Tales.earn(m, 21)).is_false()
	m["day"] = 101
	assert_bool(Tales.earn(m, 21)).is_true()
	assert_int(Tales.state(m)["open"]).is_equal(3)


func test_stops_at_the_last_night() -> void:
	var m: Dictionary = _missions(100, 3)
	m[Tales.KEY] = {"open": 21, "day": 5, "read": 21}
	assert_bool(Tales.earn(m, 21)).is_false()
	assert_bool(Tales.has_unread(m, 21)).is_false()


func test_reading_never_moves_back_or_past_the_open_nights() -> void:
	var m: Dictionary = {Tales.KEY: {"open": 3, "day": 5, "read": 2}}
	Tales.mark_read(m, 0)
	assert_int(Tales.state(m)["read"]).is_equal(2)
	Tales.mark_read(m, 9)
	assert_int(Tales.state(m)["read"]).is_equal(3)


func test_broken_state_is_repaired() -> void:
	for bad: Variant in [null, "x", [], {"open": "a", "read": 900, "day": null}, {"open": -4.0}]:
		var s: Dictionary = Tales.state({Tales.KEY: bad})
		assert_int(s["open"]).is_equal(1)
		assert_int(s["read"]).is_between(0, 1)


func test_new_day_keeps_the_tale() -> void:
	var m: Dictionary = _missions(100, 2)
	Tales.earn(m, 21)
	Missions.ensure(m, 101 * 86400 + 5 * 3600)
	assert_int(Tales.state(m)["open"]).is_equal(2)


func test_gems_open_the_next_night_at_once() -> void:
	var p: Profile = Profile.new_profile(1, null)
	var m: Dictionary = {}
	assert_str(Tales.buy_next(m, p, 21)).is_equal("no_gems")
	p.gems = Tales.NIGHT_GEMS + 3
	assert_str(Tales.buy_next(m, p, 21)).is_equal("")
	assert_int(p.gems).is_equal(3)
	assert_int(Tales.state(m)["open"]).is_equal(2)
	m[Tales.KEY]["open"] = 21
	p.gems = 100
	assert_str(Tales.buy_next(m, p, 21)).is_equal("no_more")
	assert_int(p.gems).is_equal(100)
