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


func test_every_shot_builds_and_has_a_caption() -> void:
	var p: Prologue = _open()
	for i: int in PrologueStage.STARTS.size():
		var from: float = PrologueStage.STARTS[i]
		var to: float = PrologueStage.STARTS[i + 1] if i + 1 < PrologueStage.STARTS.size() else PrologueStage.ENDS
		for k: int in 8:
			p._show(from + (to - from) * k / 8.0)
			assert_int(p.stage.shot).is_equal(i)
		assert_str((p.get_node("%Caption") as Label).text).is_not_empty()
		assert_str((p.get_node("%Caption") as Label).text).is_not_equal("PROLOGUE_%d" % (i + 1))


func test_tap_goes_to_the_next_shot_and_stops_at_the_title() -> void:
	var p: Prologue = _open()
	for i: int in 12:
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


func test_music_covers_every_shot() -> void:
	var track: AudioStream = load(Music.path_for(Prologue.TRACK)) as AudioStream
	assert_float(track.get_length()).is_greater_equal(PrologueStage.ENDS - 0.1)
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
