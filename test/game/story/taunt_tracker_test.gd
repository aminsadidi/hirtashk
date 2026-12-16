extends GdUnitTestSuite
## تیکه‌های حریف: خط شروع، و هر خط برتری/عقب‌ماندگی فقط یک بار.

const LINES: Dictionary = {"start": "سلام", "losing": "آخ", "winning": "هه"}


func _state(mine: int, theirs: int) -> MatchState:
	var s: MatchState = TestFixture.plain_board(3)
	var a: CardInstance = TestFixture.to_board(s, 0, "chapar", 0)
	a.power_base = mine
	var b: CardInstance = TestFixture.to_board(s, 1, "chapar", 0)
	b.power_base = theirs
	return s


func test_start_line() -> void:
	assert_str(TauntTracker.new(LINES).start_line()).is_equal("سلام")
	assert_str(TauntTracker.new({}).start_line()).is_equal("")


func test_lead_changes_fire_once_each() -> void:
	var t: TauntTracker = TauntTracker.new(LINES)
	assert_str(t.check(_state(3, 3))).is_equal("")
	assert_str(t.check(_state(5, 2))).is_equal("آخ")
	assert_str(t.check(_state(6, 2))).is_equal("")
	assert_str(t.check(_state(1, 4))).is_equal("هه")
	assert_str(t.check(_state(5, 2))).is_equal("")
	assert_str(t.check(_state(1, 4))).is_equal("")
