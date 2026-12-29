extends GdUnitTestSuite
## نقشه‌ی داستان: هفت گره، قفل بودن بر اساس پیشرفت، معرفی و برگشت.

const MAP: String = "res://scenes/story/story_map.tscn"


func _map(khan: int) -> GdUnitSceneRunner:
	var screen: Control = auto_free(load(MAP).instantiate())
	var save: SaveData = SaveData.new()
	save.story_khan = khan
	screen.set("save", save)
	return scene_runner(screen)


func test_map_is_rtl() -> void:
	var runner: GdUnitSceneRunner = _map(0)
	assert_int((runner.scene() as Control).layout_direction).is_equal(Control.LAYOUT_DIRECTION_RTL)


func test_seven_nodes_with_lock_state() -> void:
	var runner: GdUnitSceneRunner = _map(2)
	var buttons: Array = runner.scene().get("khan_buttons")
	assert_int(buttons.size()).is_equal(7)
	for i: int in 7:
		assert_bool((buttons[i] as Button).disabled).is_equal(i > 2) # خوان ۳ بعدی است
	assert_str((buttons[2] as Button).theme_type_variation).is_equal("PrimaryButton")
	assert_str((buttons[0] as Button).theme_type_variation).is_not_equal("PrimaryButton")


func test_boss_is_bigger_and_top() -> void:
	var runner: GdUnitSceneRunner = _map(0)
	var buttons: Array = runner.scene().get("khan_buttons")
	assert_float((buttons[6] as Button).custom_minimum_size.y).is_greater((buttons[0] as Button).custom_minimum_size.y)
	assert_int((buttons[6] as Button).get_index()).is_equal(0)


func test_tapping_unlocked_khan_opens_intro() -> void:
	var runner: GdUnitSceneRunner = _map(0)
	var overlay: Control = runner.find_child("Overlay")
	assert_bool(overlay.visible).is_false()
	(runner.scene().get("khan_buttons")[0] as Button).pressed.emit()
	assert_bool(overlay.visible).is_true()
	assert_str((runner.find_child("IntroText") as Label).text).is_not_empty()
	runner.scene().call("go_back") # ابتدا فقط معرفی بسته می‌شود
	assert_bool(overlay.visible).is_false()


func test_age_label_follows_progress() -> void:
	assert_str((_map(0).find_child("Age") as Label).text).is_equal("سن هیرتاشک: نوزاد")
	assert_str((_map(3).find_child("Age") as Label).text).is_equal("سن هیرتاشک: نوجوان")
	assert_str((_map(7).find_child("Age") as Label).text).is_equal("سن هیرتاشک: جوان")


func test_default_chapter_follows_progress() -> void:
	assert_int(_map(0).scene().get("chapter")).is_equal(0)
	assert_int(_map(6).scene().get("chapter")).is_equal(0)
	assert_int(_map(7).scene().get("chapter")).is_equal(1)
	assert_int(_map(13).scene().get("chapter")).is_equal(1)
	assert_int(_map(14).scene().get("chapter")).is_equal(2)
	assert_int(_map(27).scene().get("chapter")).is_equal(3)
	assert_int(_map(28).scene().get("chapter")).is_equal(0) # داستان تمام شده: دورِ زرین از خوان ۱


func test_chapter_2_nodes_and_lock_state() -> void:
	var runner: GdUnitSceneRunner = _map(9)
	var buttons: Array = runner.scene().get("khan_buttons")
	assert_int(buttons.size()).is_equal(7)
	for i: int in 7:
		assert_bool((buttons[i] as Button).disabled).is_equal(i > 2) # خوان کل ۱۰ بعدی است
	assert_str((buttons[2] as Button).theme_type_variation).is_equal("PrimaryButton")
	assert_str((runner.find_child("Title") as Label).text).is_equal("کاوه و فریدون")


func test_chapter_2_is_locked_until_chapter_1_is_done() -> void:
	var runner: GdUnitSceneRunner = _map(3)
	var map: Control = runner.scene()
	assert_bool((runner.find_child("NextButton") as Button).disabled).is_false()
	(runner.find_child("NextButton") as Button).pressed.emit()
	assert_int(map.get("chapter")).is_equal(1)
	assert_str((runner.find_child("ChapterLabel") as Label).text).is_equal(map.tr("STORY_CHAPTER_LOCKED"))
	for b: Button in map.get("khan_buttons"):
		assert_bool(b.disabled).is_true()
	assert_bool((runner.find_child("NextButton") as Button).disabled).is_false() # فصل ۳ بعدی است
	(runner.find_child("NextButton") as Button).pressed.emit()
	(runner.find_child("NextButton") as Button).pressed.emit()
	assert_int(map.get("chapter")).is_equal(3)
	assert_bool((runner.find_child("NextButton") as Button).disabled).is_true()
	(runner.find_child("PrevButton") as Button).pressed.emit()
	(runner.find_child("PrevButton") as Button).pressed.emit()
	(runner.find_child("PrevButton") as Button).pressed.emit()
	assert_int(map.get("chapter")).is_equal(0)
	assert_bool((runner.find_child("PrevButton") as Button).disabled).is_true()
	assert_float((runner.find_child("PrevButton") as Button).modulate.a).is_equal(0.0) # بی‌کار پنهان، جایش می‌ماند
	assert_float((runner.find_child("NextButton") as Button).modulate.a).is_equal(1.0)
	assert_bool((map.get("khan_buttons")[3] as Button).disabled).is_false()


func test_opened_chapter_2_fight_uses_global_khan() -> void:
	var runner: GdUnitSceneRunner = _map(7)
	(runner.scene().get("khan_buttons")[0] as Button).pressed.emit()
	assert_str((runner.find_child("IntroTitle") as Label).text).contains("سپاه ضحاک")


func test_khan_nodes_show_location_art_with_state() -> void:
	var runner: GdUnitSceneRunner = _map(1)
	await await_idle_frame()
	var buttons: Array = runner.scene().get("khan_buttons")
	var states: Array = buttons.map(func(b: Button) -> int:
		var art: ColorRect = b.get_node_or_null("KhanArt") as ColorRect
		return -1 if art == null else int((art.material as ShaderMaterial).get_shader_parameter("state")))
	assert_array(states.slice(0, 3)).is_equal([2, 1, 0]) # گذشته، جاری، بسته


func test_current_khan_has_hirtashk_marker_on_the_free_side() -> void:
	for khan: int in 6: # خوان‌های ۱ تا ۶ جاری؛ مدال روی صفحه و بیرون از دکمه
		var runner: GdUnitSceneRunner = _map(khan)
		await await_idle_frame()
		await await_idle_frame()
		var buttons: Array = runner.scene().get("khan_buttons")
		var current: Button = buttons[khan]
		var marker: Control = current.get_node_or_null("HereMarker")
		assert_object(marker).is_not_null()
		var rect: Rect2 = marker.get_global_rect()
		assert_bool(Rect2(Vector2.ZERO, Vector2(720, 1280)).encloses(rect)).is_true()
		assert_bool(rect.intersects(current.get_global_rect())).is_false()
		for i: int in 7:
			if i != khan:
				assert_object((buttons[i] as Button).get_node_or_null("HereMarker")).is_null()


func test_boss_has_no_marker() -> void:
	var runner: GdUnitSceneRunner = _map(6)
	await await_idle_frame()
	var buttons: Array = runner.scene().get("khan_buttons")
	assert_object((buttons[6] as Button).get_node_or_null("HereMarker")).is_null()


func test_intro_shows_khan_art_with_badge_on_its_edge_and_fits() -> void:
	var runner: GdUnitSceneRunner = _map(7) # فصل ۱ تمام: متن پیروزی هم دیده می‌شود (بلندترین حالت)
	await await_idle_frame()
	var screen: Node = runner.scene()
	screen.set("chapter", 0)
	screen.call("_show_chapter", 0)
	await await_idle_frame()
	var seen: int = 0
	for n: int in range(1, 8):
		screen.call("_open_intro", n)
		await await_idle_frame()
		var art: Control = runner.find_child("IntroArt")
		if art == null:
			continue # این خوان نقاشی ندارد
		seen += 1
		assert_object(screen.get("_intro_badge").get_parent()).is_same(art)
		var panel: Control = runner.find_child("Panel")
		assert_float(panel.get_combined_minimum_size().y).is_less_equal(1280.0)
	assert_int(seen).is_greater(0)


func test_every_khan_of_every_chapter_shows_its_own_picture() -> void:
	var runner: GdUnitSceneRunner = _map(20) # همه‌ی فصل‌ها باز
	await await_idle_frame()
	var screen: Node = runner.scene()
	for ch: int in 3:
		screen.call("_show_chapter", ch)
		for n: int in range(1, 8):
			var art: Texture2D = screen.call("khan_art", n)
			assert_str(art.resource_path).is_equal("res://assets/art/story/c%d_khan_%d.jpg" % [ch + 1, n])


func test_portrait_khan_art_is_cropped_around_faces_not_sky() -> void:
	var runner: GdUnitSceneRunner = _map(1)
	await await_idle_frame()
	var art: Texture2D = runner.scene().call("khan_art", 1)
	var r: Vector4 = runner.scene().call("_art_rect", art, Vector2(300, 110))
	assert_float(r.y + r.w * 0.5).is_equal_approx(0.36, 0.001) # مرکز برش در یک‌سوم بالا
	assert_float(r.z).is_equal(1.0) # تمام پهنا


## همه‌ی کنترل‌های دیدنی باید درون صفحه بمانند و روی هم نیفتند.
func _assert_layout_valid(runner: GdUnitSceneRunner) -> void:
	await await_idle_frame()
	await await_idle_frame()
	var screen: Rect2 = Rect2(Vector2.ZERO, runner.scene().get_viewport_rect().size)
	var row: Control = runner.find_child("ChapterRow")
	var column: Control = row.get_parent()
	assert_bool(screen.encloses(column.get_global_rect().grow(-1.0))).is_true()
	assert_bool(column.get_global_rect().encloses(row.get_global_rect().grow(-1.0))).is_true()
	for name: String in ["PrevButton", "ReplayButton", "ChapterLabel", "NextButton"]:
		var c: Control = runner.find_child(name, true, false)
		if not c.visible: # در فصل اول «تماشای داستان» جای «فصل قبل» است
			continue
		assert_bool(row.get_global_rect().grow(1.0).encloses(c.get_global_rect())).is_true()
	var prev_end: float = -1.0
	var buttons: Array = runner.scene().get("khan_buttons")
	for i: int in range(buttons.size() - 1, -1, -1): # از بالا (۷) به پایین (۱)
		var r: Rect2 = (buttons[i] as Button).get_global_rect()
		assert_bool(screen.encloses(r.grow(-1.0))).is_true()
		assert_float(r.position.y).is_greater_equal(prev_end) # بدون هم‌پوشانی
		prev_end = r.end.y
	var back: Rect2 = (runner.find_child("BackButton") as Control).get_global_rect()
	assert_float(prev_end).is_less_equal(back.position.y + 1.0)
	assert_float(runner.find_child("ChapterLabel").get_global_rect().end.y).is_less_equal((runner.find_child("Path") as Control).get_global_rect().position.y)


func test_switching_chapters_keeps_a_valid_layout_and_khan_list() -> void:
	var runner: GdUnitSceneRunner = _map(3) # فصل ۲ و ۳ قفل‌اند: پیام قفل بلند است
	var map: Control = runner.scene()
	var next: Button = runner.find_child("NextButton")
	var prev: Button = runner.find_child("PrevButton")
	for step: Array in [[next, 1], [next, 2], [prev, 1], [prev, 0]]:
		(step[0] as Button).pressed.emit()
		await _assert_layout_valid(runner)
		assert_int(map.get("chapter")).is_equal(step[1])
		var story: StoryData = StoryData.load_index(step[1])
		var buttons: Array = map.get("khan_buttons")
		assert_int(buttons.size()).is_equal(7)
		assert_int((runner.find_child("Path") as Node).get_child_count()).is_equal(7)
		for i: int in 7:
			assert_str((buttons[i] as Button).text).is_equal(str(story.khans[i]["title_fa"]))
		assert_str((runner.find_child("Title") as Label).text).is_equal(story.title_fa)


func test_quick_chapter_switching_does_not_decorate_removed_buttons() -> void:
	var runner: GdUnitSceneRunner = _map(7)
	var next: Button = runner.find_child("NextButton")
	var prev: Button = runner.find_child("PrevButton")
	next.pressed.emit()
	prev.pressed.emit()
	next.pressed.emit()
	await await_idle_frame()
	await await_idle_frame()
	for b: Button in runner.scene().get("khan_buttons"):
		assert_int(b.find_children("KhanArt", "", true, false).size()).is_less_equal(1)
		assert_int(b.get_children().filter(func(c: Node) -> bool: return c is KhanBadge).size()).is_equal(1)


## جلوه‌های سبک نقاشی خوان‌ها را نگه می‌دارد و فقط برق متحرک را خاموش می‌کند.
func test_light_effects_keep_the_khan_pictures() -> void:
	SettingsStore._light_cache = 1
	var runner: GdUnitSceneRunner = _map(3)
	await await_idle_frame()
	await await_idle_frame()
	for b: Button in runner.scene().get("khan_buttons"):
		var art: ColorRect = b.get_node_or_null("KhanArt")
		assert_object(art).is_not_null()
		assert_bool((art.material as ShaderMaterial).get_shader_parameter("still")).is_true()
	SettingsStore._light_cache = -1


## برگشت وسط گفت‌وگوی پیش از نبرد به نقشه می‌رسد، نه به نبرد.
func test_back_during_the_talk_does_not_start_the_battle() -> void:
	var runner: GdUnitSceneRunner = _map(0)
	var map: Node = runner.scene()
	(map.get("khan_buttons")[0] as Button).pressed.emit()
	map.get("_heard").clear()
	map.call("_start_khan")
	assert_object(StoryDialogue.current(map)).is_not_null()
	map.call("go_back")
	assert_object(StoryDialogue.current(map)).is_null()
	assert_bool(StoryRun.active()).is_false()
	assert_bool(map.get("_starting")).is_false()
	map.call("_start_khan") # دوباره همان گفت‌وگو می‌آید
	assert_object(StoryDialogue.current(map)).is_not_null()
	map.call("go_back")


## حریفی که فرّ بیشتری دارد پیش از نبرد اعلام می‌شود، نه پنهانی.
func test_intro_tells_when_the_foe_has_more_farr() -> void:
	var runner: GdUnitSceneRunner = _map(21)
	await await_idle_frame()
	var screen: Node = runner.scene()
	screen.call("_show_chapter", 0)
	screen.call("_open_intro", 1)
	assert_bool((runner.find_child("EdgeText") as Label).visible).is_false()
	screen.call("_show_chapter", 3)
	(screen.get("save") as SaveData).story_stage = 2 # برتری فقط برای حریف اصلی (میدان آخر) است
	screen.call("_open_intro", 1)
	await await_idle_frame()
	assert_bool((runner.find_child("EdgeText") as Label).visible).is_true()
	assert_float((runner.find_child("Panel") as Control).get_combined_minimum_size().y).is_less_equal(1280.0)


func test_intro_shows_the_stage_and_its_foe() -> void:
	var screen: Control = auto_free(load(MAP).instantiate())
	var save: SaveData = SaveData.new()
	save.story_khan = 14
	save.story_stage = 1
	screen.set("save", save)
	StoryRun.just_stage = 15
	var runner: GdUnitSceneRunner = scene_runner(screen)
	await await_idle_frame()
	await await_idle_frame()
	assert_bool((runner.find_child("Overlay") as Control).visible).is_true() # پس از بردِ یک میدان، میدان بعد خودش باز می‌شود
	assert_int(StoryRun.just_stage).is_equal(0)
	assert_str((runner.find_child("StageText") as Label).text).is_equal("میدان ۲ از ۳، حریف: نگهبانانِ راه")
	assert_float((runner.find_child("Panel") as Control).get_combined_minimum_size().y).is_less_equal(1280.0)
	screen.call("_open_intro", 2) # هنوز نوبتش نشده
	assert_bool((runner.find_child("StageText") as Label).visible).is_false()


func test_a_finished_story_opens_the_golden_round() -> void:
	var runner: GdUnitSceneRunner = _map(28)
	await await_idle_frame()
	var buttons: Array = runner.scene().get("khan_buttons")
	assert_str((buttons[0] as Button).theme_type_variation).is_equal("PrimaryButton")
	runner.scene().call("_open_intro", 1)
	assert_str((runner.find_child("StageText") as Label).text).contains("دورِ زرین")
	assert_bool((runner.find_child("EdgeText") as Label).visible).is_true()
	runner.scene().call("_open_intro", 2)
	assert_bool((runner.find_child("StageText") as Label).visible).is_false()
