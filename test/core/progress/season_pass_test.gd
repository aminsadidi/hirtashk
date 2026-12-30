extends GdUnitTestSuite
## بازوبند پهلوانی: ردیف دوم جایزه‌ها، خرید دیرهنگام، پایان ماه، ساعت جلو و ذخیره؛ و ظاهرها.

const DAY: int = 86400
const DEY_1: int = 20809 * DAY


func _profile() -> Profile:
	return Profile.new_profile(1, PlayerData.content())


func _path(p: Profile, points: int, now: int = DEY_1) -> Dictionary:
	var s: Dictionary = MonthPath.state({}, p, now)
	s["points"] = points
	return s


func _copies(p: Profile, card: String) -> int:
	return int(p.collection.cards[card]["copies"]) if p.collection.owns(card) else 0


func test_every_reward_is_valid_and_every_hero_is_a_card_with_seven_parts() -> void:
	assert_int(SeasonPass.REWARDS.size()).is_equal(MonthPath.REWARDS.size())
	for month: int in 12:
		var hero: String = SeasonPass.hero(month)
		assert_bool(PlayerData.content().cards.has(hero)).override_failure_message(hero).is_true()
		assert_str(SeasonStory.all()[month]["card"]).is_equal(hero)
		assert_array(SeasonStory.parts(month)).has_size(7)
		assert_int(SeasonPass.copies_of(month, PlayerData.content())).is_greater(0)
		for kind: String in Looks.KINDS:
			var id: String = Looks.of_month(kind, month + 1)
			assert_bool(Looks.known(id)).is_true()
			assert_object(LookArt.texture(id)).override_failure_message(id).is_not_null()
			assert_str(LookArt.title(id)).is_not_equal("LOOK_" + id.to_upper())


func test_without_the_pass_nothing_is_given() -> void:
	var p: Profile = _profile()
	var s: Dictionary = _path(p, 9999)
	assert_str(SeasonPass.status(p, s, 0)).is_equal("none")
	assert_str(SeasonPass.claim(s, 0, p)).is_equal("not_ready")
	assert_array(p.looks).is_empty()


func test_buying_late_opens_the_steps_already_reached() -> void:
	var p: Profile = _profile()
	var s: Dictionary = _path(p, MonthPath.STEP * 5)
	SeasonPass.add(p, DEY_1)
	assert_int(SeasonPass.ready_count(p, s)).is_equal(5)
	assert_str(SeasonPass.claim(s, 0, p)).is_equal("")
	assert_array(p.looks).is_equal(["back_10"])
	assert_str(SeasonPass.claim(s, 0, p)).is_equal("claimed")
	assert_str(SeasonPass.claim(s, 5, p)).is_equal("not_ready")
	var hero: String = SeasonPass.hero(int(s["month"]))
	var had: int = _copies(p, hero)
	assert_str(SeasonPass.claim(s, 4, p)).is_equal("")
	assert_int(_copies(p, hero) - had).is_equal(SeasonPass.copies_of(int(s["month"]), p.db))


func test_the_end_of_the_month_pays_what_was_reached_only() -> void:
	var p: Profile = _profile()
	var missions: Dictionary = {}
	MonthPath.state(missions, p, DEY_1)["points"] = MonthPath.STEP * 3
	SeasonPass.add(p, DEY_1)
	var gems: int = p.gems
	var s: Dictionary = MonthPath.state(missions, p, DEY_1 + 31 * DAY)
	assert_array(p.looks).is_equal(["back_10"])
	assert_int(p.gems - gems).is_equal(12) # ۲ رایگان و ۱۰ زرین
	assert_str(SeasonPass.status(p, s, 0)).is_equal("none")
	assert_array(s["gold"]).is_empty()


func test_a_second_purchase_in_one_month_is_for_the_next() -> void:
	var p: Profile = _profile()
	SeasonPass.add(p, DEY_1)
	SeasonPass.add(p, DEY_1)
	var month: int = MonthPath.month_of(DEY_1)
	assert_array(p.pass_months).is_equal([month, month + 1])
	assert_bool(SeasonPass.sync_month(p, DEY_1)).is_false()


func test_a_pass_bought_with_a_fast_clock_comes_back_to_today() -> void:
	var p: Profile = _profile()
	SeasonPass.add(p, DEY_1 + 400 * DAY)
	assert_bool(SeasonPass.active(p, MonthPath.month_of(DEY_1))).is_false()
	assert_bool(SeasonPass.sync_month(p, DEY_1)).is_true()
	assert_bool(SeasonPass.active(p, MonthPath.month_of(DEY_1))).is_true()


func test_looks_are_worn_only_when_owned_and_survive_saving() -> void:
	var p: Profile = _profile()
	assert_bool(Looks.wear(p, "back", "back_3")).is_false()
	assert_bool(Looks.give(p, "back_3")).is_true()
	assert_bool(Looks.give(p, "back_3")).is_false()
	for bad: String in ["back_0", "back_13", "back_03", "hat_1", "", "board"]:
		assert_bool(Looks.give(p, bad)).override_failure_message(bad).is_false()
	assert_bool(Looks.wear(p, "board", "back_3")).is_false()
	assert_bool(Looks.wear(p, "back", "back_3")).is_true()
	SeasonPass.add(p, DEY_1)
	var data: Dictionary = JSON.parse_string(JSON.stringify(p.to_dict()))
	var again: Profile = Profile.from_dict(data, PlayerData.content())
	assert_str(Looks.worn(again, "back")).is_equal("back_3")
	assert_bool(SeasonPass.active(again, MonthPath.month_of(DEY_1))).is_true()
	data["looks"] = ["x", 4]
	data["pass_months"] = "bad"
	again = Profile.from_dict(data, PlayerData.content())
	assert_str(Looks.worn(again, "back")).is_equal("")
	assert_array(again.pass_months).is_empty()
