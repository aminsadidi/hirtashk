extends GdUnitTestSuite
## قصه‌های شب: متن کامل است، هر شب در کادر جا می‌شود، و خواندن ذخیره می‌شود.

const SAVE: String = "user://tales_test.json"
const NOW: int = 20000 * 86400 + 5 * 3600


func after_test() -> void:
	for p: String in [SAVE, SAVE + ".bak", SAVE + ".tmp"]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(p)


func _screen(open: int = 1) -> TalesScreen:
	var data: SaveData = PlayerData.load(SAVE)
	data.missions[Tales.KEY] = {"open": open, "day": 1, "read": 0}
	PlayerData.save(data, SAVE)
	var s: TalesScreen = auto_free(load(TalesScreen.PATH).instantiate()) as TalesScreen
	s.save_path = SAVE
	s.now = NOW
	add_child(s)
	return s


func test_every_page_has_text_or_a_verse_and_its_painting() -> void:
	assert_int(TaleBook.total()).is_equal(21)
	for tale: Dictionary in TaleBook.tales():
		assert_bool(ResourceLoader.exists(TaleReader.ART_DIR + str(tale["cover"]))).is_true()
		for night: Dictionary in tale["nights"]:
			assert_int((night["pages"] as Array).size()).is_between(8, 16)
			assert_bool((night["pages"][-1] as Dictionary).has("back")).is_true()
			for p: Dictionary in night["pages"]:
				assert_bool(p.has("text") != p.has("verse")).is_true()
				assert_bool(ResourceLoader.exists(TaleReader.ART_DIR + str(p["back"]))).is_true()
				if p.has("who"):
					assert_bool(ResourceLoader.exists(TaleReader.ART_DIR + str(p["who"]))).is_true()


func test_every_page_fits_on_a_short_phone() -> void:
	var host: Control = auto_free(Control.new())
	add_child(host)
	host.size = Vector2(720, 1280)
	for n: int in TaleBook.total():
		var r: TaleReader = TaleReader.open(host, n, false, "۲ مأموریت دیگر تا شبِ بعد")
		for i: int in r._pages.size() + 1:
			await get_tree().process_frame
			assert_float(r._panel.size.y).is_less_equal(560.0)
			assert_float(r._panel.position.y + r._panel.size.y).is_less_equal(1280.0)
			r._typing.kill()
			r.advance()
		assert_object(r.find_child("EndButton", true, false)).is_not_null()
		r.free()


func test_reading_to_the_end_is_saved_and_closing_early_is_not() -> void:
	var s: TalesScreen = _screen()
	s.read_night(0)
	s.reader.finish(false)
	assert_int(Tales.state(PlayerData.load(SAVE).missions)["read"]).is_equal(0)
	await await_millis(350)
	s.read_night(0)
	for i: int in 60:
		s.reader.advance()
	(s.reader.find_child("EndButton", true, false) as Button).pressed.emit()
	assert_int(Tales.state(PlayerData.load(SAVE).missions)["read"]).is_equal(1)


func test_an_open_next_night_continues_without_leaving() -> void:
	var s: TalesScreen = _screen(3)
	s.read_night(0)
	for i: int in 60:
		s.reader.advance()
	(s.reader.find_child("EndButton", true, false) as Button).pressed.emit()
	assert_int(s.reader.index).is_equal(1)


func test_only_one_closed_night_is_listed_and_it_cannot_be_opened() -> void:
	var s: TalesScreen = _screen(2)
	assert_bool((s.find_child("Night1", true, false) as Button).disabled).is_false()
	assert_bool((s.find_child("Night2", true, false) as Button).disabled).is_true()
	assert_object(s.find_child("Night3", true, false)).is_null()


func test_two_missions_done_in_matches_open_the_next_night() -> void:
	var data: SaveData = PlayerData.load(SAVE)
	Missions.ensure(data.missions, NOW, 7)
	for i: int in 2:
		data.missions["list"][i]["progress"] = Missions.def_of(data.missions["list"][i]["id"])["goal"]
	PlayerData.save(data, SAVE)
	PlayerData.record_missions({}, SAVE, NOW)
	assert_int(Tales.state(PlayerData.load(SAVE).missions)["open"]).is_equal(2)


## شبی که تا صفحه‌ی پایان خوانده شده، با دکمه‌ی برگشت هم خوانده‌شده می‌ماند.
func test_leaving_from_the_end_page_counts_as_read() -> void:
	var s: TalesScreen = _screen()
	s.read_night(0)
	for i: int in s.reader._pages.size():
		s.reader._typing.kill()
		s.reader.advance()
	assert_int(Tales.state(PlayerData.load(SAVE).missions)["read"]).is_equal(0)
	s.go_back()
	assert_int(Tales.state(PlayerData.load(SAVE).missions)["read"]).is_equal(1)
	await await_millis(350)


## پس از نیمه‌شب، پایان خواندن وضعیت امروز را نشان می‌دهد نه «فردا»ی دیروز را.
func test_a_new_day_is_seen_after_reading() -> void:
	var data: SaveData = PlayerData.load(SAVE)
	Missions.ensure(data.missions, NOW - 86400)
	data.missions[Tales.KEY] = {"open": 1, "day": DayClock.day_of(NOW - 86400), "read": 0}
	PlayerData.save(data, SAVE)
	var s: TalesScreen = auto_free(load(TalesScreen.PATH).instantiate()) as TalesScreen
	s.save_path = SAVE
	s.now = NOW
	add_child(s)
	s.read_night(0)
	s.reader.finish(true)
	assert_str((s.get_node("%StatusLabel") as Label).text).is_equal(tr("TALES_LEFT_FMT") % Fa.digits(Tales.NEED))
	await await_millis(350)
