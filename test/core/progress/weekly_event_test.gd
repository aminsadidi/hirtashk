extends GdUnitTestSuite
## رویداد هفته: انتخاب قطعی سنگر، تغییر با هفته، عنوان و استخر سه‌سنگری.

const DAY: int = 86400
var _db: ContentDb


func before_test() -> void:
	_db = PlayerData.content()


func _week_start_day(day: int) -> int:
	return WeeklyEvent.week_of(day * DAY) * 7 - 3


func test_same_week_same_location() -> void:
	var start: int = _week_start_day(20000)
	var a: String = WeeklyEvent.location_for(start * DAY, _db)
	for d: int in 7:
		assert_str(WeeklyEvent.location_for((start + d) * DAY + 5, _db)).is_equal(a)
	assert_bool(_db.locations.has(a)).is_true()


func test_week_changes_location() -> void:
	var start: int = _week_start_day(20000)
	assert_str(WeeklyEvent.location_for(start * DAY, _db)).is_not_equal(WeeklyEvent.location_for((start + 7) * DAY, _db))
	assert_int(WeeklyEvent.week_of((start + 7) * DAY)).is_equal(WeeklyEvent.week_of(start * DAY) + 1)


func test_cycles_through_all_locations() -> void:
	var seen: Dictionary = {}
	for w: int in WeeklyEvent.candidates(_db).size():
		seen[WeeklyEvent.location_for((20000 + w * 7) * DAY, _db)] = true
	assert_int(seen.size()).is_equal(WeeklyEvent.candidates(_db).size())


func test_title() -> void:
	var t: int = 20000 * DAY
	var id: String = WeeklyEvent.location_for(t, _db)
	assert_str(WeeklyEvent.title_fa(t, _db)).is_equal("هفته‌ی " + _db.locations[id].name_fa)


func test_candidates_are_sorted_location_ids() -> void:
	var c: Array[String] = WeeklyEvent.candidates(_db)
	assert_int(c.size()).is_equal(_db.locations.size() - 1) # بدون غار دیو سپید (فقط داستان)
	assert_array(c).contains(["damavand"])
	assert_array(c).not_contains(["white_div_cave"])


func test_event_pool_has_three_and_contains_event() -> void:
	for w: int in 12:
		var t: int = (20000 + w * 7) * DAY
		var pool: Array[String] = WeeklyEvent.event_pool(t, _db)
		assert_int(pool.size()).is_equal(3)
		assert_array(pool).contains([WeeklyEvent.location_for(t, _db)])
		assert_int(Dictionary({pool[0]: 1, pool[1]: 1, pool[2]: 1}).size()).is_equal(3)
	assert_array(WeeklyEvent.event_pool(20000 * DAY, _db)).is_equal(WeeklyEvent.event_pool(20000 * DAY + 99, _db))


func test_pool_makes_a_valid_match_with_event_location() -> void:
	var t: int = 20003 * DAY
	var s: MatchSession = MatchSession.start(1, BotSim.DECK, BotSim.DECK, ["hirtashk", "hirtashk"], null, WeeklyEvent.event_pool(t, _db))
	assert_object(s).is_not_null()
	var ids: Array = s.state.locations.map(func(l: LocationState) -> String: return l.def_id)
	assert_array(ids).contains([WeeklyEvent.location_for(t, _db)])
	assert_int(WeeklyEvent.bonus_for(s.state, true, t, _db)).is_equal(20)
	assert_int(WeeklyEvent.bonus_for(s.state, false, t, _db)).is_equal(0)
	assert_int(WeeklyEvent.bonus_for(s.state, true, t + 7 * DAY, _db)).is_equal(
		20 if ids.has(WeeklyEvent.location_for(t + 7 * DAY, _db)) else 0)
