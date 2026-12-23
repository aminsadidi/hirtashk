extends GdUnitTestSuite
## کارت ماه: ۳۰ روز، بی سوختن روز نیامده و بی گم شدن جم هنگام تمدید.

const DAY: int = 86400
const NOW: int = 20000 * DAY + 5 * 3600


func _profile() -> Profile:
	return Profile.new_profile(1, null)


func test_no_card_gives_nothing() -> void:
	var p: Profile = _profile()
	assert_int(MonthCard.due(p, NOW)).is_equal(0)
	assert_int(MonthCard.days_left(p, NOW)).is_equal(0)


func test_daily_claims_add_up_to_exactly_thirty_days() -> void:
	var p: Profile = _profile()
	MonthCard.add(p, NOW)
	var total: int = 0
	for d: int in 40:
		total += MonthCard.claim(p, NOW + d * DAY)
		assert_int(MonthCard.claim(p, NOW + d * DAY)).is_equal(0)
	assert_int(total).is_equal(MonthCard.DAYS * MonthCard.DAILY_GEMS)
	assert_int(p.gems).is_equal(total)


func test_missed_days_are_kept() -> void:
	var p: Profile = _profile()
	MonthCard.add(p, NOW)
	assert_int(MonthCard.claim(p, NOW + 60 * DAY)).is_equal(300)


func test_renewing_extends_and_loses_nothing() -> void:
	var p: Profile = _profile()
	MonthCard.add(p, NOW)
	MonthCard.add(p, NOW + 10 * DAY)
	assert_int(MonthCard.days_left(p, NOW + 10 * DAY)).is_equal(50)
	assert_int(MonthCard.claim(p, NOW + 100 * DAY)).is_equal(600)
	MonthCard.add(p, NOW + 200 * DAY)
	assert_int(MonthCard.days_left(p, NOW + 200 * DAY)).is_equal(30)


func test_buying_after_expiry_pays_the_unclaimed_gems() -> void:
	var p: Profile = _profile()
	MonthCard.add(p, NOW)
	MonthCard.add(p, NOW + 90 * DAY)
	assert_int(p.gems).is_equal(300)
	assert_int(MonthCard.claim(p, NOW + 90 * DAY)).is_equal(10)


func test_clock_set_back_gives_nothing_twice() -> void:
	var p: Profile = _profile()
	MonthCard.add(p, NOW)
	MonthCard.claim(p, NOW + 5 * DAY)
	assert_int(MonthCard.claim(p, NOW)).is_equal(0)
	assert_int(MonthCard.claim(p, NOW + 6 * DAY)).is_equal(10)


func test_survives_saving() -> void:
	var p: Profile = _profile()
	MonthCard.add(p, NOW)
	MonthCard.claim(p, NOW)
	var q: Profile = Profile.from_dict(JSON.parse_string(JSON.stringify(p.to_dict())), null)
	assert_int(q.card_until).is_equal(p.card_until)
	assert_int(q.card_claimed).is_equal(p.card_claimed)


func test_card_bought_with_a_clock_ahead_still_pays_every_day() -> void:
	var p: Profile = Profile.new()
	var today: int = 20000 * 86400
	MonthCard.add(p, today + 300 * 86400)
	assert_bool(MonthCard.sync_day(p, today)).is_true()
	assert_bool(MonthCard.sync_day(p, today)).is_false()
	for d: int in 40:
		MonthCard.claim(p, today + d * 86400)
	assert_int(p.gems).is_equal(MonthCard.DAYS * MonthCard.DAILY_GEMS)
