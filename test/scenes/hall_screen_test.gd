extends GdUnitTestSuite
## «تالار پهلوان»: کارت دلخواه، لقب‌ها و نبردهای ضبط‌شده.

const SAVE: String = "user://hall_test_save.json"

var _went: Array[String] = []


func before_test() -> void:
	_went.clear()
	ReplayStore.path = "user://hall_replays.dat"
	_clean()


func after_test() -> void:
	_clean()
	ReplayStore.path = "user://replays.dat"
	ReplaySession.next = {}
	ReplaySession.back_to = ""


func _clean() -> void:
	for f: String in [SAVE, SAVE + ".bak", SAVE + ".tmp", ReplayStore.path]:
		if FileAccess.file_exists(f):
			DirAccess.remove_absolute(f)


func _open() -> HallScreen:
	var screen: HallScreen = auto_free(load(HallScreen.PATH).instantiate())
	screen.save_path = SAVE
	screen.account_path = "user://hall_no_account.json"
	screen.on_open = func(path: String) -> void: _went.append(path)
	add_child(screen)
	return screen


func _win(times: int) -> void:
	for i: int in times:
		PlayerData.record_missions({"won": true, "cards": ["arash"]}, SAVE, 1000)


func test_every_honour_has_texts_and_a_real_painting() -> void:
	var now: Dictionary = Honours.stats(PlayerData.load(SAVE))
	for h: Dictionary in Honours.ALL:
		assert_bool(now.has(h["stat"])).is_true()
		for key: String in ["HALL_TITLE_" + String(h["id"]).to_upper(), "HALL_HOW_" + String(h["stat"]).to_upper()]:
			assert_str(tr(key)).is_not_equal(key)
		assert_bool(ResourceLoader.exists(CardLook.tier_art_path(h["art"], 1, "fg"))).is_true()


func test_a_title_is_worn_only_after_it_is_earned() -> void:
	var screen: HallScreen = _open()
	var line: Label = screen.find_child("TitleLine", true, false)
	assert_str(line.text).is_equal(tr("HALL_NO_TITLE"))
	(screen.badges["novice"] as Button).pressed.emit()
	assert_str(line.text).is_equal(tr("HALL_NO_TITLE"))
	_win(3)
	screen = _open()
	line = screen.find_child("TitleLine", true, false)
	assert_str(line.text).is_equal(tr("HALL_TITLE_SWIFT")) # خودکار: بالاترین
	(screen.badges["novice"] as Button).pressed.emit()
	assert_str(line.text).is_equal(tr("HALL_TITLE_NOVICE"))
	assert_str((_open().find_child("TitleLine", true, false) as Label).text).is_equal(tr("HALL_TITLE_NOVICE"))


func test_choice_survives_the_next_day_and_a_broken_save() -> void:
	_win(3)
	var data: SaveData = PlayerData.load(SAVE)
	assert_bool(Honours.set_title(data, "novice")).is_true()
	assert_bool(Honours.set_fav(data, "kaveh")).is_true()
	assert_bool(Honours.set_fav(data, "nobody")).is_false()
	PlayerData.save(data, SAVE)
	PlayerData.record_missions({"won": false, "cards": []}, SAVE, 1000 + 86400 * 3)
	assert_dict(Honours.state(PlayerData.load(SAVE))).is_equal({"fav": "kaveh", "title": "novice"})
	data.missions[Honours.KEY] = {"fav": 7, "title": "guardian"}
	var healed: Dictionary = Honours.state(data)
	assert_str(healed["title"]).is_equal("swift")
	assert_bool(data.player.collection.owns(healed["fav"])).is_true()


func test_turning_pages_goes_through_every_owned_card() -> void:
	var screen: HallScreen = _open()
	var seen: Dictionary = {}
	for i: int in Honours.owned(screen.save.player).size():
		(screen.find_child("Next", true, false) as Button).pressed.emit()
		seen[Honours.state(PlayerData.load(SAVE))["fav"]] = true
	assert_int(seen.size()).is_equal(Profile.STARTER.size())


func test_a_kept_battle_can_be_watched() -> void:
	assert_object(_open().find_child("Watch", true, false)).is_null()
	var session: MatchSession = MatchSession.start(3, BotSim.DECK, BotSim.DECK, ["hirtashk", "zal"])
	var tape: ReplayTape = ReplayTape.new()
	tape.before(session)
	tape.after(session.end_turn())
	session.retreat()
	ReplayStore.add(tape.finish(session, "گردآفرید", "", 1000))
	var screen: HallScreen = _open()
	(screen.find_child("Watch", true, false) as Button).pressed.emit()
	assert_array(_went).is_equal([HallScreen.BOARD_SCENE])
	assert_str(ReplaySession.next["opponent"]).is_equal("گردآفرید")
	assert_str(ReplaySession.back_to).is_equal(HallScreen.PATH)


func test_a_legendary_win_hangs_in_the_hall_and_back_closes_its_poster() -> void:
	var save: SaveData = PlayerData.load(SAVE)
	LegendWin.add(save.missions, {"at": 1798482600, "why": "comeback", "hero": "arash", "power": 14, "foe": "دیو سپید", "score": [["damavand", 9, 2], ["", 8, 3], ["tabriz", 1, 5]]})
	PlayerData.save(save, SAVE)
	var screen: HallScreen = _open()
	(screen.find_child("Legend", true, false) as Button).pressed.emit()
	var poster: LegendPoster = screen.get_node("LegendPoster")
	var texts: Array = poster.find_children("*", "Label", true, false).map(func(l: Label) -> String: return l.text)
	assert_array(texts).contains([tr("LEGEND_WHY_COMEBACK"), "۷ دی ۱۴۰۵", tr("LEGEND_FOE_FMT") % "دیو سپید"])
	screen.go_back()
	assert_bool(poster.is_queued_for_deletion()).is_true()
	assert_array(_went).is_empty()


func test_an_empty_legend_shelf_says_how_rare_they_are() -> void:
	var texts: Array = _open().find_children("*", "Label", true, false).map(func(l: Label) -> String: return l.text)
	assert_array(texts).contains([tr("LEGEND_HALL_EMPTY")])


func test_a_painting_shared_by_a_badge_and_a_poster_reaches_both() -> void:
	var save: SaveData = PlayerData.load(SAVE)
	LegendWin.add(save.missions, {"at": 1798482600, "why": "hair", "hero": "arash", "power": 9, "foe": "", "score": []}) # آرش روی یک نشان هم هست
	PlayerData.save(save, SAVE)
	var screen: HallScreen = _open()
	var path: String = CardLook.tier_art_path("arash", 1, "fg")
	assert_int((screen.get("_faces")[path] as Array).size()).is_equal(2)
