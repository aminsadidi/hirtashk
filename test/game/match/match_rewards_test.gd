extends GdUnitTestSuite
## پاداش پایان مسابقه: صندوق، مأموریت‌ها و جایزه‌ی رویداد هفته روی یک فایل ذخیره‌ی موقت.

const PATH: String = "user://test_match_rewards.json"


func before_test() -> void:
	_clean()


func after_test() -> void:
	_clean()


## فایل پشتیبان (.bak) را هم پاک می‌کنیم؛ SaveStore وقتی فایل اصلی نیست از آن می‌خواند.
func _clean() -> void:
	for p: String in [PATH, PATH + ".bak"]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(p))


func _finished(won: bool) -> MatchSession:
	var s: MatchSession = MatchSession.start(5, BotSim.DECK.duplicate(), BotSim.DECK.duplicate(), ["hirtashk", "hirtashk"])
	s.retreat() # بازیکن ۰ می‌بازد
	if won:
		s.state.winner = 0
	return s


func test_win_drops_chest_and_records_missions() -> void:
	var now: int = 1_800_000_000
	var chest: String = MatchRewards.apply(_finished(true), true, PATH, now)
	assert_str(chest).is_not_empty()
	var data: SaveData = PlayerData.load(PATH)
	assert_int(data.player.chests.slots.count(null)).is_less(data.player.chests.slots.size())
	assert_bool(data.missions.is_empty()).is_false()


func test_loss_drops_nothing() -> void:
	assert_str(MatchRewards.apply(_finished(false), true, PATH, 1_800_000_000)).is_empty()


## سرور مسابقه را بدون نتیجه بست (winner = -1): هیچ صندوق، مأموریت یا جایزه‌ای ثبت نمی‌شود.
func test_no_result_records_nothing() -> void:
	var s: MatchSession = _finished(false)
	s.state.winner = -1
	assert_str(MatchRewards.apply(s, false, PATH, 1_800_000_000)).is_empty()
	var data: SaveData = PlayerData.load(PATH)
	assert_bool(data.missions.is_empty()).is_true()
	assert_str(ResultScreen.outcome(s.state)).is_equal("draw")
