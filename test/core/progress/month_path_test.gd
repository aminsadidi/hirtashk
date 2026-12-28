extends GdUnitTestSuite
## راه هفت‌خوان ماهانه و تقویم شمسی.

const DAY: int = 86400
## ۱ دی ۱۴۰۵ = ۲۲ دسامبر ۲۰۲۶.
const DEY_1: int = 20809 * DAY


func _profile() -> Profile:
	return Profile.new_profile(1, null)


## روزها از تقویم میلادی حساب شده‌اند: نوروز ۱۴۰۳ = ۲۰ مارس ۲۰۲۴، نوروز ۱۴۰۴ = ۲۱ مارس ۲۰۲۵، نوروز ۱۴۰۹ = ۲۱ مارس ۲۰۳۰.
func test_jalali_matches_known_dates() -> void:
	for row: Array in [[18707, 1400, 1, 1], [19802, 1403, 1, 1], [20167, 1403, 12, 30], [20168, 1404, 1, 1],
			[20533, 1405, 1, 1], [20809, 1405, 10, 1], [21993, 1408, 12, 30], [21994, 1409, 1, 1]]:
		assert_dict(Jalali.from_day(row[0])).is_equal({"year": row[1], "month": row[2], "day": row[3]})


func test_points_open_the_steps_in_order() -> void:
	var p: Profile = _profile()
	var s: Dictionary = MonthPath.state({}, p, DEY_1)
	assert_str(MonthPath.claim(s, 0, p)).is_equal("not_ready")
	assert_int(MonthPath.earn(s, true, 1)).is_equal(MonthPath.WIN + MonthPath.MISSION)
	while MonthPath.reached(s) < 1:
		MonthPath.earn(s, false, 0)
	assert_int(s["points"]).is_equal(MonthPath.STEP)
	var coins: int = p.collection.coins
	assert_str(MonthPath.claim(s, 0, p)).is_equal("")
	assert_int(p.collection.coins - coins).is_equal(int(MonthPath.REWARDS[0]["coins"]))
	assert_str(MonthPath.claim(s, 0, p)).is_equal("claimed")
	assert_str(MonthPath.claim(s, 1, p)).is_equal("not_ready")


func test_full_slots_keep_the_pack_waiting() -> void:
	var p: Profile = _profile()
	while p.chests.add("pack_s"):
		pass
	var s: Dictionary = MonthPath.state({}, p, DEY_1)
	s["points"] = 9999
	assert_str(MonthPath.claim(s, 20, p)).is_equal("no_slot")
	assert_str(MonthPath.status(s, 20)).is_equal("ready")
	p.chests.take(0)
	assert_str(MonthPath.claim(s, 20, p)).is_equal("")


func test_new_month_pays_what_was_left_and_starts_over() -> void:
	var p: Profile = _profile()
	while p.chests.add("pack_s"):
		pass
	var missions: Dictionary = {}
	var s: Dictionary = MonthPath.state(missions, p, DEY_1)
	s["points"] = MonthPath.STEP * 6 # تا بسته‌ی فیروزه‌ی پله‌ی ششم
	MonthPath.claim(s, 0, p)
	var coins: int = p.collection.coins
	var gems: int = p.gems
	s = MonthPath.state(missions, p, DEY_1 + 30 * DAY)
	assert_int(s["points"]).is_equal(0)
	assert_array(s["claimed"]).is_empty()
	var bag: Dictionary = ChestRoll.POUCHES["pouch_s"] # کیسه‌ی پله‌ی پنجم همان‌جا باز می‌شود: سکه‌ی خودش یا به‌ندرت زمرد
	var extra: int = p.collection.coins - coins - (30 + 30 + 20)
	if extra == 0:
		assert_int(p.gems - gems).is_equal(2 + int(bag["gems"]))
	else:
		assert_int(p.gems - gems).is_equal(2)
		assert_int(extra).is_between(int(bag["min"]), int(bag["max"]))
	gems = p.gems - 2
	MonthPath.state(missions, p, DEY_1 + 30 * DAY)
	assert_int(p.gems - gems).is_equal(2) # دوباره داده نمی‌شود


func test_clock_set_back_does_not_restart_the_month() -> void:
	var p: Profile = _profile()
	var missions: Dictionary = {}
	MonthPath.earn(MonthPath.state(missions, p, DEY_1), true, 0)
	var s: Dictionary = MonthPath.state(missions, p, DEY_1 - 40 * DAY)
	assert_int(s["points"]).is_equal(MonthPath.WIN)
	assert_int(MonthPath.state(missions, p, DEY_1)["points"]).is_equal(MonthPath.WIN)


func test_state_survives_saving_and_drops_garbage() -> void:
	var p: Profile = _profile()
	var missions: Dictionary = {}
	var s: Dictionary = MonthPath.state(missions, p, DEY_1)
	s["points"] = 60
	MonthPath.claim(s, 1, p)
	var loaded: Dictionary = JSON.parse_string(JSON.stringify(missions))
	assert_dict(MonthPath.state(loaded, p, DEY_1)).is_equal(s)
	loaded["path"]["claimed"] = [1, 1, "x", 99, -3, null]
	assert_array(MonthPath.state(loaded, p, DEY_1)["claimed"]).is_equal([1])
	loaded["path"] = "broken"
	assert_int(MonthPath.state(loaded, p, DEY_1)["points"]).is_equal(0)


func test_days_left_counts_today() -> void:
	assert_int(MonthPath.days_left(DEY_1)).is_equal(30)
	assert_int(MonthPath.days_left(DEY_1 + 29 * DAY)).is_equal(1)


## گزارش بازیکن: کیسه‌ی خوان دوم با چهار جای پر گرفته نمی‌شد.
func test_a_pouch_is_paid_at_once_even_with_full_slots() -> void:
	var p: Profile = _profile()
	while p.chests.add("pack_s"):
		pass
	var s: Dictionary = MonthPath.state({}, p, DEY_1)
	s["points"] = 9999
	for step: int in MonthPath.REWARDS.size():
		if not ChestRoll.POUCHES.has(MonthPath.REWARDS[step].get("chest", "")):
			continue
		var coins: int = p.collection.coins
		var gems: int = p.gems
		assert_str(MonthPath.claim(s, step, p)).is_equal("")
		assert_bool(p.collection.coins > coins or p.gems > gems).is_true()
		assert_str(MonthPath.status(s, step)).is_equal("claimed")
