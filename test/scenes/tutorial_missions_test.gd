extends GdUnitTestSuite
## صحنه‌های آموزش و مأموریت‌ها و دکمه‌های تازه‌ی منو؛ همه با مسیر ذخیره‌ی موقت.

const TUTORIAL: String = "res://scenes/tutorial/tutorial.tscn"
const MISSIONS: String = "res://scenes/missions/missions_screen.tscn"
const MENU: String = "res://scenes/menu/main_menu.tscn"
const PATH: String = "user://tutorial_missions_test.json"
const SETTINGS: String = "user://tutorial_missions_test_settings.cfg"
const NOW: int = 20000 * 86400 + 5 * 3600


func after_test() -> void:
	# «رد کردن» واقعاً به منو می‌رود؛ اگر رها شود صفحه‌ی بعدی وسط تست بعدی ساخته می‌شود و گره‌ی یتیم شمرده می‌شود
	if is_instance_valid(ScreenTransition._live):
		ScreenTransition._live.free()
	ScreenTransition._live = null
	for p: String in [PATH, PATH + ".bak", PATH + ".tmp", SETTINGS]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(p)


func _save(data: SaveData) -> void:
	PlayerData.save(data, PATH)


func _menu() -> Control:
	var menu: Control = auto_free(load(MENU).instantiate())
	var settings: SettingsStore = SettingsStore.new()
	settings.tutorial_offered = true
	settings.save_to(SETTINGS)
	menu.set("save_path", PATH)
	menu.set("settings_path", SETTINGS)
	menu.set("now", NOW)
	return menu


func _tutorial() -> Control:
	var t: Control = auto_free(load(TUTORIAL).instantiate())
	t.set("save_path", PATH)
	return t


func test_screens_are_rtl() -> void:
	for path: String in [TUTORIAL, MISSIONS]:
		var root: Control = auto_free(load(path).instantiate())
		assert_int(root.layout_direction).is_equal(Control.LAYOUT_DIRECTION_RTL)


func test_tutorial_first_step_and_play_advances() -> void:
	var runner: GdUnitSceneRunner = scene_runner(_tutorial())
	await await_millis(300)
	var screen: Control = runner.scene()
	var session: MatchSession = screen.get("session")
	assert_str((runner.find_child("CoachText") as Label).text).is_equal(tr("TUTORIAL_GOAL"))
	(runner.find_child("NextButton") as Button).pressed.emit()
	(runner.find_child("NextButton") as Button).pressed.emit()
	assert_str((runner.find_child("CoachText") as Label).text).is_equal(tr("TUTORIAL_PLAY"))
	assert_bool((runner.find_child("NextButton") as Button).visible).is_false()
	var uid: int = -1
	for c: CardInstance in session.state.players[0].hand:
		if RulesEngine.card_cost(session.state, c) <= session.state.players[0].farr:
			uid = c.uid
	assert_bool(session.play(uid, 0)).is_true()
	await await_millis(100)
	assert_str((runner.find_child("CoachText") as Label).text).is_equal(tr(TutorialFlow.TEXT_KEYS[TutorialFlow.END_TURN]))


func test_tutorial_turn_has_no_timer() -> void:
	var runner: GdUnitSceneRunner = scene_runner(_tutorial())
	await await_millis(300)
	var board: Board = runner.scene().get("board")
	assert_bool(board.timed).is_false()
	board.set("_time_left", 0.05)
	await await_millis(300)
	var session: MatchSession = runner.scene().get("session")
	assert_int(session.state.turn).is_equal(1)
	assert_str(session.state.phase).is_equal(MatchState.PHASE_ACTION)
	assert_bool((board.find_child("TimerLabel", true, false) as Label).visible).is_false()


func test_tutorial_coach_is_hirtashk_and_text_types_in() -> void:
	var runner: GdUnitSceneRunner = scene_runner(_tutorial())
	var text: Label = runner.find_child("CoachText") as Label
	assert_float(text.visible_ratio).is_less(1.0)
	await await_millis(1400)
	assert_float(text.visible_ratio).is_equal(1.0)
	var medals: Array[Node] = runner.scene().find_children("*", "CommanderMedallion", true, false)
	assert_bool(medals.any(func(m: Node) -> bool: return (runner.find_child("Coach") as Node).is_ancestor_of(m))).is_true()


func test_first_tutorial_leads_to_the_story_and_a_replay_leads_home() -> void:
	var first: Control = _tutorial()
	add_child(first)
	assert_str((first.get("board") as Board).continue_to).is_equal(StoryRun.MAP_SCENE)
	var data: SaveData = SaveStore.load_from(PATH)
	data.tutorial_done = true
	_save(data)
	var again: Control = _tutorial()
	add_child(again)
	assert_str((again.get("board") as Board).continue_to).is_equal("res://scenes/menu/main_menu.tscn")


func test_tutorial_skip_marks_done() -> void:
	var runner: GdUnitSceneRunner = scene_runner(_tutorial())
	await await_millis(200)
	assert_bool(SaveStore.load_from(PATH).tutorial_done).is_false()
	(runner.find_child("SkipButton") as Button).pressed.emit()
	assert_bool(SaveStore.load_from(PATH).tutorial_done).is_true()
	assert_str(ScreenTransition._live.target).is_equal(MENU)


func test_tutorial_info_steps_finish_and_mark_done() -> void:
	var runner: GdUnitSceneRunner = scene_runner(_tutorial())
	await await_millis(200)
	var screen: Control = runner.scene()
	var flow: TutorialFlow = screen.get("flow")
	flow.step = TutorialFlow.RAJAZ
	screen.call("_on_next")
	assert_bool(flow.finished()).is_true()
	assert_bool(SaveStore.load_from(PATH).tutorial_done).is_true()
	assert_str((runner.find_child("CoachText") as Label).text).is_equal(tr("TUTORIAL_FINISH"))


func test_missions_screen_shows_three_rows_and_countdown() -> void:
	var data: SaveData = PlayerData.load(PATH)
	var screen: Control = auto_free(load(MISSIONS).instantiate())
	screen.set("save", data)
	screen.set("save_path", PATH)
	screen.set("now", NOW)
	var runner: GdUnitSceneRunner = scene_runner(screen)
	await await_millis(100)
	var rows: Array = screen.get("rows")
	assert_int(rows.size()).is_equal(3)
	assert_str((runner.find_child("RefreshLabel") as Label).text).is_equal("تازه شدن در ۱۵:۳۰:۰۰") # NOW = ۰۸:۳۰ تهران؛ نیمه‌شب تهران ۱۵:۳۰ بعد
	for row: Dictionary in rows:
		assert_bool((row["button"] as Button).disabled).is_true()
		assert_str((row["emblem"] as MissionEmblem).state).is_equal("idle")
	assert_int(data.missions["list"].size()).is_equal(3)
	assert_bool(SaveStore.load_from(PATH).missions.has("list")).is_true()


func test_mission_title_gets_full_row_width() -> void:
	var data: SaveData = PlayerData.load(PATH)
	var screen: Control = auto_free(load(MISSIONS).instantiate())
	screen.set("save", data)
	screen.set("save_path", PATH)
	screen.set("now", NOW)
	scene_runner(screen)
	await await_millis(100)
	for row: Dictionary in screen.get("rows"):
		var button: Button = row["button"]
		assert_object(button.get_parent()).is_same((row["bar"] as ProgressBar).get_parent())
		assert_int((row["text"] as Label).get_line_count()).is_equal(1)


func test_mission_list_sits_centred_on_tall_screens() -> void:
	var list: VBoxContainer = (load(MISSIONS).instantiate() as Control).find_child("List")
	auto_free(list.owner)
	assert_int(list.alignment).is_equal(BoxContainer.ALIGNMENT_CENTER)
	assert_bool(list.size_flags_vertical & Control.SIZE_EXPAND != 0).is_true()


func test_missions_claim_button_gives_coins_once() -> void:
	var data: SaveData = PlayerData.load(PATH)
	Missions.ensure(data.missions, NOW, 1)
	data.missions["list"][0]["progress"] = 99
	var reward: int = Missions.def_of(data.missions["list"][0]["id"])["reward"]
	var coins: int = data.player.collection.coins
	_save(data)
	var screen: Control = auto_free(load(MISSIONS).instantiate())
	screen.set("save_path", PATH)
	screen.set("now", NOW)
	var runner: GdUnitSceneRunner = scene_runner(screen)
	await await_millis(100)
	var button: Button = (screen.get("rows") as Array)[0]["button"]
	var emblem: MissionEmblem = (screen.get("rows") as Array)[0]["emblem"]
	assert_bool(button.disabled).is_false()
	assert_str(emblem.state).is_equal("ready")
	button.pressed.emit()
	assert_bool(button.disabled).is_true()
	assert_str(emblem.state).is_equal("claimed")
	button.pressed.emit()
	var saved: SaveData = PlayerData.load(PATH)
	assert_int(saved.player.collection.coins).is_equal(coins + reward)
	assert_bool(saved.missions["list"][0]["claimed"]).is_true()
	assert_object(runner).is_not_null()


func test_record_missions_persists() -> void:
	PlayerData.record_missions({"won": true, "rajaz_used": false, "cards_played_by_era": {"myth": 2, "kings": 0, "modern": 0},
		"max_location_power_won": 0, "kings_in_one_location": 0}, PATH, NOW)
	var data: SaveData = PlayerData.load(PATH)
	assert_int(data.missions["list"].size()).is_equal(3)
	assert_int(int(data.missions["day"])).is_equal(Missions.day_of(NOW))


func test_save_data_fields_round_trip_and_lenient() -> void:
	var d: SaveData = SaveData.new()
	d.tutorial_done = true
	d.missions = {"day": 5}
	var back: SaveData = SaveData.from_dict(JSON.parse_string(JSON.stringify(d.to_dict())))
	assert_bool(back.tutorial_done).is_true()
	assert_int(int(back.missions["day"])).is_equal(5)
	var bad: SaveData = SaveData.from_dict({"tutorial_done": "yes", "missions": 3})
	assert_bool(bad.tutorial_done).is_false()
	assert_dict(bad.missions).is_empty()


func test_menu_missions_entry_and_event_banner() -> void:
	var menu: Control = _menu()
	var day: int = NOW + 86400 * 30 # روزی بی جشن؛ در جشن، بنر مال جشن است
	assert_dict(Festival.today(day)).is_empty()
	assert_dict(Occasion.today(day)).is_empty()
	menu.set("now", day)
	var runner: GdUnitSceneRunner = scene_runner(menu)
	var b: Button = runner.find_child("MissionsButton")
	assert_bool(b.disabled).is_false()
	assert_int(b.pressed.get_connections().size()).is_equal(1)
	var db: ContentDb = PlayerData.content()
	var name_fa: String = db.locations[WeeklyEvent.location_for(day, db)].name_fa
	assert_str((runner.find_child("EventLabel") as Label).text).is_equal(name_fa)
	assert_str((menu.get("info_row") as HomeInfoRow).event_title.text).is_equal("رویداد هفته")
	assert_str((menu.get("info_row") as HomeInfoRow).event_sub.text).contains("۲۰ سکه")
	for key: String in ["MISSIONS_SCENE", "TUTORIAL_SCENE"]:
		assert_bool(ResourceLoader.exists(menu.get_script().get_script_constant_map()[key])).is_true()


func test_story_button_opens_tutorial_until_done() -> void:
	var menu: Control = _menu()
	var runner: GdUnitSceneRunner = scene_runner(menu)
	assert_bool(SaveStore.load_from(PATH).tutorial_done).is_false()
	# منطق انتخاب: بدون ذخیره = آموزش، با tutorial_done = نقشه
	assert_str(menu.call("_story_target")).is_equal(menu.get("TUTORIAL_SCENE"))
	var d: SaveData = SaveData.new()
	d.tutorial_done = true
	SaveStore.save(d, PATH)
	assert_str(menu.call("_story_target")).is_equal(menu.get("STORY_SCENE"))
	assert_object(runner).is_not_null()


## بازگشت در آموزش فقط بیرون می‌رود؛ پنجره‌ی «عقب‌نشینی؟» تخته نباید روی آن باز شود.
func test_back_key_in_the_tutorial_does_not_ask_to_retreat() -> void:
	var tutorial: Control = _tutorial()
	tutorial.set("_leaving", true) # خودِ رفتن به خانه اینجا آزمایش نمی‌شود
	var runner: GdUnitSceneRunner = scene_runner(tutorial)
	await await_millis(300)
	BackGuard.reset()
	tutorial.propagate_notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	assert_bool((runner.find_child("RetreatDialog") as Window).visible).is_false()
