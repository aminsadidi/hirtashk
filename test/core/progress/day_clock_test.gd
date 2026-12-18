extends GdUnitTestSuite
## DayClock: مرز روز و هفته نیمه‌شب تهران (UTC+3:30) است، نه نیمه‌شب UTC.

const DAY: int = 86400
const BASE: int = 20000 * DAY


func test_day_changes_exactly_at_tehran_midnight() -> void:
	var midnight: int = BASE + DAY - DayClock.TEHRAN_OFFSET # ۲۰:۳۰ UTC
	assert_int(DayClock.day_of(midnight - 1)).is_equal(20000)
	assert_int(DayClock.day_of(midnight)).is_equal(20001)
	assert_int(DayClock.day_of(midnight + DAY - 1)).is_equal(20001)
	assert_int(DayClock.day_of(midnight + DAY)).is_equal(20002)


func test_utc_midnight_is_not_a_boundary() -> void:
	assert_int(DayClock.day_of(BASE - 1)).is_equal(DayClock.day_of(BASE))


func test_seconds_left_counts_to_tehran_midnight() -> void:
	var midnight: int = BASE + DAY - DayClock.TEHRAN_OFFSET
	assert_int(DayClock.seconds_left(midnight)).is_equal(DAY)
	assert_int(DayClock.seconds_left(midnight - 1)).is_equal(1)
	assert_int(DayClock.seconds_left(midnight + 3600)).is_equal(DAY - 3600)


func test_weekly_event_week_flips_at_tehran_midnight() -> void:
	var start: int = BASE + DAY - DayClock.TEHRAN_OFFSET
	while (DayClock.day_of(start) + 3) % 7 != 0:
		start += DAY
	assert_int(WeeklyEvent.week_of(start)).is_equal(WeeklyEvent.week_of(start - 1) + 1)
