extends GdUnitTestSuite

const PATH: String = "user://settings_store_test.cfg"


func after_test() -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path(PATH))
	SettingsStore.new().apply()


func test_missing_file_gives_defaults() -> void:
	var store: SettingsStore = SettingsStore.load_from("user://does_not_exist.cfg")
	assert_int(store.music_volume).is_equal(80)
	assert_int(store.sfx_volume).is_equal(80)


func test_save_and_load_round_trip() -> void:
	var store: SettingsStore = SettingsStore.new()
	store.music_volume = 35
	store.sfx_volume = 0
	assert_int(store.save_to(PATH)).is_equal(OK)
	var loaded: SettingsStore = SettingsStore.load_from(PATH)
	assert_int(loaded.music_volume).is_equal(35)
	assert_int(loaded.sfx_volume).is_equal(0)


func test_bad_values_are_clamped_or_ignored() -> void:
	var file: ConfigFile = ConfigFile.new()
	file.set_value("audio", "music_volume", 250)
	file.set_value("audio", "sfx_volume", "loud")
	file.save(PATH)
	var loaded: SettingsStore = SettingsStore.load_from(PATH)
	assert_int(loaded.music_volume).is_equal(100)
	assert_int(loaded.sfx_volume).is_equal(80)


func test_apply_sets_buses() -> void:
	var music: int = AudioServer.get_bus_index("Music")
	var sfx: int = AudioServer.get_bus_index("SFX")
	assert_int(music).is_greater(0)
	assert_int(sfx).is_greater(0)
	var store: SettingsStore = SettingsStore.new()
	store.music_volume = 50
	store.sfx_volume = 0
	store.apply()
	assert_float(AudioServer.get_bus_volume_db(music)).is_equal_approx(linear_to_db(0.5), 0.01)
	assert_bool(AudioServer.is_bus_mute(music)).is_false()
	assert_bool(AudioServer.is_bus_mute(sfx)).is_true()


func test_support_info_display() -> void:
	assert_str(SupportInfo.display("")).is_equal(tr(SupportInfo.PENDING_KEY))
	assert_str(SupportInfo.display("021 123")).is_equal("۰۲۱ ۱۲۳")


func test_light_effects_round_trip_and_default_off() -> void:
	assert_bool(SettingsStore.load_from("user://does_not_exist.cfg").light_effects).is_false()
	var store: SettingsStore = SettingsStore.new()
	store.light_effects = true
	store.save_to(PATH)
	assert_bool(SettingsStore.load_from(PATH).light_effects).is_true()


func test_collection_sort_round_trips_and_rejects_unknown_values() -> void:
	var store: SettingsStore = SettingsStore.new()
	assert_str(store.collection_sort).is_equal("level_desc")
	store.collection_sort = "cost_asc"
	store.save_to(PATH)
	assert_str(SettingsStore.load_from(PATH).collection_sort).is_equal("cost_asc")
	var file: ConfigFile = ConfigFile.new()
	file.set_value("game", "collection_sort", "sideways")
	file.save(PATH)
	assert_str(SettingsStore.load_from(PATH).collection_sort).is_equal("level_desc")
