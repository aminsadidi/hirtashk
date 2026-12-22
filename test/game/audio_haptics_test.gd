extends GdUnitTestSuite
## Sfx بدون فایل بی‌صدا و بی‌خطاست؛ لرزش فقط روی اندروید و با تنظیم روشن.


const ALL_IDS: Array[String] = [
	"card_place", "card_move", "card_return", "card_hide", "card_reveal", "card_slam", "power_up", "power_down", "destroy", "rajaz",
	"farman", "farman_fizzled", "retreat", "end_turn", "turn_start", "climax", "timer_tick", "invalid", "zoom", "match_found", "opponent_away",
	"opponent_back", "verdict_win", "verdict_lose", "win", "lose", "reward", "mission", "coins", "gem", "purchase", "tier_up", "legendary",
	"select", "tab", "toggle", "back", "error", "button", "chest_shake", "pack_tear", "chest_open",
]


func test_missing_sfx_files_are_skipped_silently() -> void:
	assert_str(Sfx.path_for("no_such_id")).is_equal("")
	var before: int = get_tree().root.get_children().filter(func(n: Node) -> bool: return n is AudioStreamPlayer).size() # شاید صدای تست قبلی هنوز می‌زند
	Sfx.play("no_such_id")
	assert_int(get_tree().root.get_children().filter(func(n: Node) -> bool: return n is AudioStreamPlayer).size()).is_equal(before)


func test_every_used_sfx_file_exists() -> void:
	for id: String in ALL_IDS:
		assert_str(Sfx.path_for(id)).is_not_empty()
		assert_object(load(Sfx.path_for(id))).is_instanceof(AudioStream)


func test_every_sfx_file_is_small_and_short() -> void:
	var total: int = 0
	for file: String in ResourceLoader.list_directory(Sfx.DIR):
		if not file.ends_with(".ogg"):
			continue
		var stream: AudioStream = load(Sfx.DIR + file) as AudioStream
		assert_float(stream.get_length()).is_less(7.5 if file in ["win.ogg", "lose.ogg"] else 3.0)
		total += FileAccess.get_file_as_bytes(Sfx.DIR + file).size()
	assert_int(total).is_between(1, 2_500_000)


func test_every_legendary_card_has_its_own_entrance() -> void:
	var db: ContentDb = PlayerData.content()
	for id: String in db.cards:
		var legendary: bool = (db.cards[id] as CardDef).rarity == "legendary"
		assert_bool(Sfx.hero_id(id) != "").is_equal(legendary)
		assert_bool(EventAnimator.HERO_COLORS.has(id)).is_equal(legendary)


func test_variants_do_not_repeat_and_steps_climb() -> void:
	assert_int(Sfx.variants("card_place")).is_equal(3)
	assert_int(Sfx.variants("rajaz")).is_equal(1)
	assert_int(Sfx.variants("no_such_id")).is_equal(0)
	var last: int = -1
	for i: int in 20:
		var pick: int = Sfx._pick_variant("card_place", 3, -1)
		assert_int(pick).is_not_equal(last)
		last = pick
	assert_int(Sfx._pick_variant("power_up", 3, 1)).is_equal(1)
	assert_int(Sfx._pick_variant("power_up", 3, 9)).is_equal(2)


func test_own_sound_of_a_button_replaces_the_tap() -> void:
	await await_millis(80)
	Sfx.play("button")
	var tap: AudioStreamPlayer = Sfx._tap.get_ref()
	assert_object(tap).is_not_null()
	Sfx.play("end_turn")
	assert_bool(tap.is_queued_for_deletion()).is_true()


func test_repeated_sfx_inside_the_gap_is_throttled() -> void:
	var before: int = get_tree().root.get_children().filter(func(n: Node) -> bool: return n is AudioStreamPlayer).size()
	Sfx.play("power_up")
	Sfx.play("power_up")
	Sfx.play("power_up")
	var after: int = get_tree().root.get_children().filter(func(n: Node) -> bool: return n is AudioStreamPlayer).size()
	assert_int(after - before).is_less_equal(1)


func test_vibration_setting_defaults_on_and_round_trips() -> void:
	var path: String = "user://vibration_test.cfg"
	assert_bool(SettingsStore.new().vibration).is_true()
	var store: SettingsStore = SettingsStore.new()
	store.vibration = false
	store.save_to(path)
	assert_bool(SettingsStore.load_from(path).vibration).is_false()
	var file: ConfigFile = ConfigFile.new()
	file.set_value("game", "vibration", "maybe")
	file.save(path)
	assert_bool(SettingsStore.load_from(path).vibration).is_true()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))


func test_haptics_only_on_android_with_setting_on() -> void:
	var store: SettingsStore = SettingsStore.new()
	assert_bool(Haptics.allowed("Android", store)).is_true()
	assert_bool(Haptics.allowed("Linux", store)).is_false()
	store.vibration = false
	assert_bool(Haptics.allowed("Android", store)).is_false()
	Haptics.buzz(10) # روی دسکتاپ بی‌اثر


func test_lifted_legendary_card_stays_on_screen() -> void:
	var size: Vector2 = Vector2(100, 140)
	for left: float in [4.0, 310.0, 616.0]:
		var pivot: Vector2 = EventAnimator.inside_pivot(left, size, EventAnimator.HERO_LIFT, 720.0)
		var x: float = left + pivot.x * (1.0 - EventAnimator.HERO_LIFT)
		assert_float(x).is_greater_equal(EventAnimator.HERO_EDGE - 0.01)
		assert_float(x + size.x * EventAnimator.HERO_LIFT).is_less_equal(720.0 - EventAnimator.HERO_EDGE + 0.01)
