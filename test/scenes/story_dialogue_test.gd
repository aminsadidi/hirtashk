extends GdUnitTestSuite
## گفت‌وگوهای داستان: داده درست است، لمس جلو می‌برد، و پایان یک بار خبر می‌دهد.

const MAP: String = "res://scenes/story/story_map.tscn"
var _finished: int = 0


func _host() -> Control:
	var host: Control = auto_free(Control.new()) as Control
	host.size = Vector2(720, 1280)
	add_child(host)
	return host


func _save(khan: int) -> SaveData:
	var s: SaveData = SaveData.new()
	s.story_khan = khan
	return s


func test_every_line_has_a_known_speaker_text_and_art() -> void:
	var table: Dictionary = StoryDialogue.table()
	for khan: String in table["khans"]:
		assert_bool(int(khan) >= 1 and int(khan) <= SaveData.MAX_KHAN).is_true()
		assert_bool(ResourceLoader.exists(StoryDialogue.ART_DIR + str(table["khans"][khan]["back"]))).is_true()
		for moment: String in table["khans"][khan]:
			if moment == "back":
				continue
			assert_bool(moment in [StoryDialogue.BEFORE, StoryDialogue.AFTER]).is_true()
			for line: Array in table["khans"][khan][moment]:
				assert_bool((table["characters"] as Dictionary).has(line[0])).is_true()
				assert_int(str(line[1]).length()).is_between(2, 110 if line.size() == 2 else 150) # «نه.» هم جواب است؛ سقف برای جا شدن در کادر
				if line.size() > 2: # خط قصه نقاشی خودش را دارد
					assert_bool(ResourceLoader.exists(StoryDialogue.ART_DIR + str(line[2]))).is_true()
	for id: String in table["characters"]:
		assert_bool(ResourceLoader.exists(StoryDialogue.ART_DIR + str(table["characters"][id]["art"]))).is_true()


func test_every_khan_has_a_talk_before_it() -> void:
	for khan: int in range(1, SaveData.MAX_KHAN + 1):
		assert_array(StoryDialogue.lines_for(khan, StoryDialogue.BEFORE)).is_not_empty()


func test_every_boss_talks_before_and_after() -> void:
	for boss: int in [7, 14, 21, 28]:
		assert_array(StoryDialogue.lines_for(boss, StoryDialogue.BEFORE)).is_not_empty()
		assert_array(StoryDialogue.lines_for(boss, StoryDialogue.AFTER)).is_not_empty()


func test_tap_completes_the_text_then_moves_on_and_finishes_once() -> void:
	_finished = 0
	var d: StoryDialogue = StoryDialogue.open(_host(), 1, StoryDialogue.BEFORE)
	d.finished.connect(func() -> void: _finished += 1)
	var n: int = StoryDialogue.lines_for(1, StoryDialogue.BEFORE).size()
	for i: int in n:
		assert_int(d.index).is_equal(i)
		d.next() # متن کامل می‌شود
		assert_int(d.index).is_equal(i)
		d.next()
	assert_int(_finished).is_equal(1)
	d.finish()
	assert_int(_finished).is_equal(1)


func test_every_dialogue_fits_its_panel_on_a_short_phone() -> void:
	var table: Dictionary = StoryDialogue.table()
	for khan: String in table["khans"]:
		for moment: String in table["khans"][khan]:
			if moment == "back":
				continue
			var d: StoryDialogue = StoryDialogue.open(_host(), int(khan), moment)
			for i: int in (table["khans"][khan][moment] as Array).size():
				await await_idle_frame()
				assert_float(d._panel.position.y + d._panel.size.y).is_less_equal(1280.0)
				d.next()
				d.next()


func test_a_tale_line_shows_its_painting_and_hides_the_faces() -> void:
	var d: StoryDialogue = StoryDialogue.open(_host(), 1, StoryDialogue.BEFORE)
	assert_str(d._scene).is_equal(str(d._lines[0][2]))
	assert_bool((d._scenes[d._scene] as CinemaLayer).visible).is_true()
	while (d._lines[d.index] as Array).size() > 2:
		d.next()
		d.next()
	assert_str(d._scene).is_empty()
	assert_bool(d._on_side.is_empty()).is_false()


func test_every_khan_of_the_seven_labours_is_told_before_and_after() -> void:
	for khan: int in range(1, 8):
		for moment: String in [StoryDialogue.BEFORE, StoryDialogue.AFTER]:
			assert_bool(StoryDialogue.lines_for(khan, moment).any(func(l: Array) -> bool: return l.size() > 2)).is_true()


## شال سهراب در نقاشی نصفه است؛ لبه‌ی بریده باید بیرون صفحه بیفتد، نه وسط آن.
func test_cut_side_of_a_painting_never_faces_the_middle() -> void:
	var table: Dictionary = StoryDialogue.table()
	for id: String in table["characters"]:
		var img: Image = (load(StoryDialogue.ART_DIR + str(table["characters"][id]["art"])) as Texture2D).get_image()
		if img.is_compressed():
			img.decompress()
		var cut: String = str(table["characters"][id].get("cut", ""))
		for side: String in ["left", "right"]:
			var x: int = 2 if side == "left" else img.get_width() - 3
			var solid: int = 0
			for y: int in range(0, int(img.get_height() * 0.75), 4):
				solid += int(img.get_pixel(x, y).a > 0.3)
			if solid * 4.0 / (img.get_height() * 0.75) > 0.08:
				assert_str(cut).override_failure_message("%s: %s" % [id, side]).is_equal(side)
	var host: Control = auto_free(Control.new()) as Control
	add_child(host)
	host.size = Vector2(720, 1280)
	for khan: int in range(1, 29):
		var d: StoryDialogue = StoryDialogue.open(host, khan, StoryDialogue.BEFORE)
		for id: String in d._figures:
			var c: String = str(table["characters"][id].get("cut", ""))
			var inner: String = "right" if d._sides[id] < 0 else "left"
			assert_bool((d._figures[id] as CinemaLayer).flip_h).is_equal(c == inner)
		d.free()


## گرز گاوسر در خوان ۱۲ ساخته می‌شود؛ پیش از آن چهره‌ی گرزدار فریدون نباید بیاید. کاوه هم تا درفشش را نساخته، نیزه ندارد.
func test_heroes_do_not_hold_what_they_do_not_have_yet() -> void:
	for khan: int in range(1, 13):
		for moment: String in [StoryDialogue.BEFORE, StoryDialogue.AFTER]:
			for line: Array in StoryDialogue.lines_for(khan, moment):
				if line[0] == "fereydun":
					assert_int(line.size()).is_equal(3)
				if khan < 10:
					assert_str(line[0]).is_not_equal("kaveh")


func test_khan_without_dialogue_opens_nothing() -> void:
	assert_object(StoryDialogue.open(_host(), SaveData.MAX_KHAN + 1, StoryDialogue.BEFORE)).is_null()


func test_map_plays_the_ending_after_a_first_win_only() -> void:
	StoryRun.just_won = 0
	var save: SaveData = _save(6)
	StoryRun.apply_result(save, 7, true)
	assert_int(StoryRun.just_won).is_equal(7)
	var map: Control = auto_free((load(MAP) as PackedScene).instantiate()) as Control
	map.set("save", save)
	add_child(map)
	await await_idle_frame()
	await await_idle_frame()
	assert_object(StoryDialogue.current(map)).is_not_null()
	assert_int(StoryRun.just_won).is_equal(0)
	map.call("go_back") # برگشت، گفت‌وگو را می‌بندد نه نقشه را
	assert_object(StoryDialogue.current(map)).is_null()
	StoryRun.apply_result(save, 3, true)
	assert_int(StoryRun.just_won).is_equal(0)
