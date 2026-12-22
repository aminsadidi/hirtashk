extends GdUnitTestSuite
## آسمان بازی: مالکیت، خرید با جم، قفل داستان و خواندن ذخیره‌ی خراب.


func _profile(gems: int = 0) -> Profile:
	var p: Profile = Profile.new_profile(1, null)
	p.gems = gems
	return p


func test_night_is_free_and_story_skies_open_with_the_story() -> void:
	var p: Profile = _profile(999)
	assert_str(Skies.current(p, 0)).is_equal("night")
	assert_str(Skies.pick(p, 6, "dawn")).is_equal("locked")
	assert_str(Skies.pick(p, 7, "dawn")).is_equal("")
	assert_int(p.gems).is_equal(999)
	assert_str(Skies.current(p, 7)).is_equal("dawn")


func test_gem_sky_is_paid_once() -> void:
	var p: Profile = _profile(70)
	assert_str(Skies.pick(p, 0, "golden")).is_equal("no_gems")
	assert_str(Skies.pick(p, 0, "yalda")).is_equal("")
	assert_int(p.gems).is_equal(10)
	Skies.pick(p, 0, "night")
	assert_str(Skies.pick(p, 0, "yalda")).is_equal("")
	assert_int(p.gems).is_equal(10)


func test_choice_survives_saving_and_garbage_is_dropped() -> void:
	var p: Profile = _profile(200)
	Skies.pick(p, 0, "gulf")
	var d: Dictionary = JSON.parse_string(JSON.stringify(p.to_dict()))
	assert_str(Skies.current(Profile.from_dict(d, null), 0)).is_equal("gulf")
	d["skies"] = ["gulf", "gulf", 4, "nope"]
	d["sky"] = "golden" # انتخاب بدون مالکیت
	var q: Profile = Profile.from_dict(d, null)
	assert_array(q.skies).is_equal(["gulf"])
	assert_str(Skies.current(q, 0)).is_equal("night")


func test_every_sky_has_dark_colours_and_a_name() -> void:
	for id: String in Skies.ALL:
		assert_array(SkyLook.COLORS[id]).has_size(SkyLook.PARAMS.size())
		assert_float((SkyLook.COLORS[id][0] as Color).get_luminance()).is_less(0.15)
		assert_float((SkyLook.COLORS[id][1] as Color).get_luminance()).is_less(0.3)
		assert_str(tr("SKY_%s" % id.to_upper())).is_not_equal("SKY_%s" % id.to_upper())
