extends GdUnitTestSuite
## مقدمه‌ی داستان: همه‌ی نماها ساخته می‌شوند، لمس جلو می‌برد، و مقصد پس از پایان درست است.

const SCENE: PackedScene = preload("res://scenes/prologue/prologue.tscn")
const SAVE: String = "user://test_prologue_save.json"


func before_test() -> void:
	DirAccess.remove_absolute(SAVE)


func after_test() -> void:
	DirAccess.remove_absolute(SAVE)


func _open() -> Prologue:
	var p: Prologue = auto_free(SCENE.instantiate()) as Prologue
	p.save_path = SAVE
	add_child(p)
	p.set_process(false)
	return p


func test_every_shot_builds() -> void:
	var p: Prologue = _open()
	for i: int in PrologueStage.STARTS.size():
		var from: float = PrologueStage.STARTS[i]
		var to: float = PrologueStage.STARTS[i + 1] if i + 1 < PrologueStage.STARTS.size() else PrologueStage.ENDS
		for k: int in 8:
			p._show(from + (to - from) * k / 8.0)
			assert_int(p.stage.shot).is_equal(i)


func test_every_line_has_text_and_a_known_speaker_and_waits_inside_its_shot() -> void:
	var p: Prologue = _open()
	for i: int in Prologue.LINES.size():
		p._go_to(i)
		assert_str((p.get_node("%Caption") as Label).text).is_not_equal("PROLOGUE_%d" % (i + 1))
		assert_int(p.stage.shot).is_equal(Prologue.LINES[i][0])
		assert_bool((p.get_node("%SpeakerName") as Label).visible).is_equal(Prologue.LINES[i][1] != "")
		if i + 1 < Prologue.LINES.size():
			assert_int(PrologueStage.shot_at(p.hold_time())).is_equal(Prologue.LINES[i][0])


func test_nothing_moves_on_until_the_player_taps() -> void:
	var p: Prologue = _open()
	for i: int in 300:
		p._process(0.1)
	assert_int(p.line).is_equal(0)
	assert_float(p.time).is_equal_approx(p.hold_time(), 0.05) # نرم می‌ایستد


func test_first_tap_completes_the_text_and_the_next_one_moves_on() -> void:
	var p: Prologue = _open()
	p.advance()
	assert_int(p.line).is_equal(0)
	assert_float((p.get_node("%Caption") as Label).visible_ratio).is_equal(1.0)
	p.advance()
	assert_int(p.line).is_equal(1)


func test_taps_reach_the_title_and_stop_there() -> void:
	var p: Prologue = _open()
	for i: int in Prologue.LINES.size() * 2 + 4:
		p.advance()
	assert_int(p.stage.shot).is_equal(PrologueStage.Shot.TITLE)
	assert_bool((p.get_node("%SkipButton") as Button).visible).is_false()
	p._show(PrologueStage.STARTS[-1] + 3.0)
	assert_bool((p.get_node("%StartButton") as Button).visible).is_true()


func test_goes_to_the_tutorial_first_and_back_to_the_map_on_replay() -> void:
	var p: Prologue = _open()
	assert_str(p.next_scene()).is_equal(Prologue.TUTORIAL_SCENE)
	var save: SaveData = SaveStore.load_from(SAVE)
	save.tutorial_done = true
	SaveStore.save(save, SAVE)
	assert_str(p.next_scene()).is_equal(Prologue.STORY_SCENE)


func test_story_time_never_runs_past_its_line_and_never_goes_back() -> void:
	var p: Prologue = _open()
	for i: int in Prologue.LINES.size() - 1:
		p._go_to(i)
		var before: float = p.time
		for k: int in 40:
			p._process(0.05)
			assert_float(p.time).is_greater_equal(before)
			assert_float(p.time).is_less_equal(p.hold_time() + 0.001)
			before = p.time


func test_music_covers_every_shot() -> void:
	var track: AudioStream = load(Music.path_for(Prologue.TRACK)) as AudioStream
	for l: Array in Prologue.LINES: # موسیقی از خط زمان تصویر جداست؛ هر خط بخش خودش را دارد
		assert_float(float(l[5])).is_less_equal(track.get_length() + 0.1)
		assert_float(float(l[4])).is_less(float(l[5]))
	assert_str(Music.track_for_scene("res://scenes/prologue/prologue.tscn")).is_empty()


func test_light_effects_have_no_particles_or_shake() -> void:
	var s: PrologueStage = auto_free(PrologueStage.new())
	s.light = true
	s.size = Vector2(720, 1280)
	add_child(s)
	for at: float in PrologueStage.STARTS:
		s.show_at(at + 0.1)
		assert_array(s.find_children("*", "CPUParticles2D", true, false)).is_empty()
	assert_vector(s._shake(0.1, 0.5, 0.02)).is_equal(Vector2.ZERO)


func test_every_commander_has_a_portrait() -> void:
	for id: String in PlayerData.content().commanders:
		assert_bool(ResourceLoader.exists(CommanderMedallion.PORTRAIT_DIR + id + ".webp")).is_true()


## کسی که بازی را دوباره نصب کرده، همان اول راه ورود دارد؛ بعد از چند خط جایش خالی می‌شود.
func test_have_account_button_only_at_the_start_of_a_first_run() -> void:
	var path: String = "user://prologue_account_test.json"
	DirAccess.remove_absolute(path)
	var p: Control = auto_free((load("res://scenes/prologue/prologue.tscn") as PackedScene).instantiate())
	p.set("save_path", path)
	add_child(p)
	var b: Button = p.find_child("HaveAccountButton", true, false)
	assert_bool(b.visible).is_true()
	p.call("_go_to", p.get("ACCOUNT_LINES"))
	p.call("_show", p.get("time"))
	assert_bool(b.visible).is_false()
