extends GdUnitTestSuite
## باز کردن فوری با جم: قیمت، دو برابر شدن در همان روز و برگشت در روز بعد.

const NOW: int = 1790000000
const DAY: int = 86400


func _p(gems: int = 100000) -> Profile:
	var p: Profile = Profile.new_profile(1, PlayerData.content())
	p.gems = gems
	return p


## صندوق بزرگ تازه‌ای در جایگاه ۰ شروع می‌کند.
func _start(p: Profile, now: int) -> void:
	p.chests.take(0)
	p.chests.add("pack_l")
	p.chests.start_unlock(0, now)


func test_price_doubles_with_every_use_in_a_day() -> void:
	var p: Profile = _p()
	var spent: int = 0
	for price: int in [48, 96, 192, 384, 768]:
		_start(p, NOW)
		assert_int(GemSkip.cost(p, 0, NOW)).is_equal(price)
		assert_str(GemSkip.apply(p, 0, NOW)).is_equal("")
		assert_str(p.chests.status(0, NOW)).is_equal("ready")
		spent += price
	assert_int(p.gems).is_equal(100000 - spent)


func test_price_returns_to_normal_next_day_but_not_when_clock_goes_back() -> void:
	var p: Profile = _p()
	_start(p, NOW)
	GemSkip.apply(p, 0, NOW)
	_start(p, NOW - DAY)
	assert_int(GemSkip.cost(p, 0, NOW - DAY)).is_equal(96)
	_start(p, NOW + DAY)
	assert_int(GemSkip.cost(p, 0, NOW + DAY)).is_equal(48)


func test_price_falls_as_time_passes_and_never_reaches_zero() -> void:
	var p: Profile = _p()
	_start(p, NOW)
	assert_int(GemSkip.cost(p, 0, NOW + 14400)).is_equal(24)
	assert_int(GemSkip.cost(p, 0, NOW + 28799)).is_equal(1)


func test_refused_without_changes() -> void:
	var p: Profile = _p(47)
	assert_str(GemSkip.apply(p, 0, NOW)).is_equal("not_unlocking")
	_start(p, NOW)
	assert_str(GemSkip.apply(p, 0, NOW)).is_equal("no_gems")
	assert_int(p.gems).is_equal(47)
	assert_int(GemSkip.used_today(p, NOW)).is_equal(0)
	assert_str(p.chests.status(0, NOW)).is_equal("unlocking")


func test_survives_save_and_old_saves_start_with_zero() -> void:
	var p: Profile = _p(500)
	_start(p, NOW)
	GemSkip.apply(p, 0, NOW)
	var again: Profile = Profile.from_dict(p.to_dict(), PlayerData.content())
	assert_int(again.gems).is_equal(452)
	assert_int(GemSkip.multiplier(again, NOW)).is_equal(2)
	var old: Dictionary = p.to_dict()
	for key: String in ["gems", "skip_day", "skip_count"]:
		old.erase(key)
	var loaded: Profile = Profile.from_dict(old, PlayerData.content())
	assert_int(loaded.gems).is_equal(0)
	assert_int(GemSkip.multiplier(loaded, NOW)).is_equal(1)


func test_story_pays_gems_only_for_the_first_boss_win() -> void:
	var save: SaveData = SaveData.new()
	save.player = _p(0)
	assert_int(StoryRun.apply_result(save, 1, false)).is_equal(0)
	assert_int(StoryRun.apply_result(save, 1, true)).is_equal(0)
	assert_int(StoryRun.apply_result(save, 2, true, 0, true)).is_equal(StoryRun.BOSS_GEMS)
	assert_int(StoryRun.apply_result(save, 2, true, 0, true)).is_equal(0)
	assert_int(save.player.gems).is_equal(StoryRun.BOSS_GEMS)


## جم در کیسه کمیاب است و جای سکه می‌آید، نه کنارش.
func test_pouches_rarely_hold_gems_instead_of_coins() -> void:
	for type: String in ChestRoll.POUCHES:
		var p: Profile = _p(0)
		var hits: int = 0
		for i: int in 4000:
			var got: Dictionary = ChestRoll.open(p, type, p.rng)
			if got["gems"] > 0:
				hits += 1
				assert_int(got["coins"]).is_equal(0)
		var odds: float = ChestRoll.POUCHES[type]["gem_odds"] / 1000.0
		assert_float(hits / 4000.0).is_equal_approx(odds, 0.015)
		assert_int(p.gems).is_equal(hits * int(ChestRoll.POUCHES[type]["gems"]))


func test_wrong_future_clock_does_not_keep_the_price_high() -> void:
	var p: Profile = _p()
	_start(p, NOW + 400 * DAY)
	GemSkip.apply(p, 0, NOW + 400 * DAY)
	assert_bool(GemSkip.sync_day(p, NOW)).is_true()
	assert_int(GemSkip.multiplier(p, NOW)).is_equal(2) # همان روز هنوز دو برابر
	assert_int(GemSkip.multiplier(p, NOW + DAY)).is_equal(1)
	assert_bool(GemSkip.sync_day(p, NOW)).is_false()


func test_price_resets_exactly_at_tehran_midnight() -> void:
	var p: Profile = _p()
	_start(p, NOW)
	GemSkip.apply(p, 0, NOW)
	var midnight: int = NOW + DayClock.seconds_left(NOW)
	assert_int(GemSkip.multiplier(p, midnight - 1)).is_equal(2)
	assert_int(GemSkip.multiplier(p, midnight)).is_equal(1)
