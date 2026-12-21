extends GdUnitTestSuite
## Sfx بدون فایل بی‌صدا و بی‌خطاست؛ لرزش فقط روی اندروید و با تنظیم روشن.


const ALL_IDS: Array[String] = [
	"card_place", "card_move", "card_return", "card_hide", "card_reveal", "power_up", "power_down", "destroy", "rajaz",
	"farman", "retreat", "end_turn", "turn_start", "timer_tick", "invalid", "zoom", "match_found", "opponent_away",
	"opponent_back", "win", "lose", "reward", "mission", "coins", "purchase", "tier_up", "select", "tab", "toggle", "back",
	"error", "button", "chest_shake", "chest_open",
]


func test_missing_sfx_files_are_skipped_silently() -> void:
	assert_str(Sfx.path_for("no_such_id")).is_equal("")
	Sfx.play("no_such_id")
	assert_int(get_tree().root.get_children().filter(func(n: Node) -> bool: return n is AudioStreamPlayer).size()).is_equal(0)


func test_every_used_sfx_file_exists() -> void:
	for id: String in ALL_IDS:
		assert_str(Sfx.path_for(id)).is_not_empty()
		assert_object(load(Sfx.path_for(id))).is_instanceof(AudioStream)


func test_every_sfx_file_is_small_and_short() -> void:
	var total: int = 0
	for id: String in ALL_IDS:
		var stream: AudioStream = load(Sfx.path_for(id)) as AudioStream
		var limit: float = 2.5 if id in ["win", "lose", "match_found", "chest_open"] else 1.7
		assert_float(stream.get_length()).is_less(limit)
		total += FileAccess.get_file_as_bytes(Sfx.path_for(id)).size()
	assert_int(total).is_less(600_000)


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
