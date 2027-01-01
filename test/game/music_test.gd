extends GdUnitTestSuite
## موسیقی: آهنگ هر صحنه، جابه‌جایی منو/نبرد، تکرار بی‌درز و اعمال بلندی تنظیمات.


func _music() -> Music:
	var music: Music = Music.new()
	add_child(music)
	return auto_free(music)


func test_autoload_is_registered() -> void:
	assert_object(get_tree().root.get_node_or_null("MusicPlayer")).is_instanceof(Music)


func test_scene_paths_pick_the_track() -> void:
	assert_str(Music.track_for_scene("res://scenes/board/board.tscn")).is_equal("battle")
	assert_str(Music.track_for_scene("res://scenes/tutorial/tutorial.tscn")).is_equal("battle")
	for other: String in ["res://scenes/menu/main_menu.tscn", "res://scenes/shop/shop_screen.tscn", ""]:
		assert_str(Music.track_for_scene(other)).is_equal(Music.home_track())


func test_music_files_exist_and_loop() -> void:
	for id: String in ["menu", "battle", "battle_high", "battle_b", "battle_b_high", "boss", "story", "yalda"]:
		assert_str(Music.path_for(id)).is_not_empty()
		assert_object(load(Music.path_for(id))).is_instanceof(AudioStreamOggVorbis)
		assert_int(FileAccess.get_file_as_bytes(Music.path_for(id)).size()).is_less(1_600_000)


func test_play_switches_between_menu_and_battle() -> void:
	var music: Music = _music()
	music.play("menu")
	assert_str(music.current).is_equal("menu")
	var menu_player: AudioStreamPlayer = music.active_player()
	assert_bool(menu_player.playing).is_true()
	assert_bool((menu_player.stream as AudioStreamOggVorbis).loop).is_true()
	assert_str(menu_player.stream.resource_path).is_equal(Music.path_for("menu"))
	music.play("battle")
	assert_str(music.current).is_equal("battle")
	var battle_player: AudioStreamPlayer = music.active_player()
	assert_object(battle_player).is_not_same(menu_player)
	assert_object(battle_player.stream).is_instanceof(AudioStreamSynchronized)
	music.play("battle") # همان آهنگ: بازیکن عوض نمی‌شود
	assert_object(music.active_player()).is_same(battle_player)
	music.play("menu")
	assert_str(music.active_player().stream.resource_path).is_equal(Music.path_for("menu"))


func test_music_uses_music_bus_and_pauses_in_background() -> void:
	var music: Music = _music()
	music.play("menu")
	var player: AudioStreamPlayer = music.active_player()
	assert_str(String(player.bus)).is_equal("Music")
	music.notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	assert_bool(player.stream_paused).is_true()
	music.notification(Node.NOTIFICATION_APPLICATION_RESUMED)
	assert_bool(player.stream_paused).is_false()


func test_music_volume_setting_applies_to_the_music_bus() -> void:
	var index: int = AudioServer.get_bus_index("Music")
	assert_int(index).is_greater_equal(0)
	var store: SettingsStore = SettingsStore.new()
	store.music_volume = 50
	store.apply()
	assert_float(AudioServer.get_bus_volume_db(index)).is_equal_approx(linear_to_db(0.5), 0.01)
	assert_bool(AudioServer.is_bus_mute(index)).is_false()
	store.music_volume = 0
	store.apply()
	assert_bool(AudioServer.is_bus_mute(index)).is_true()
	SettingsStore.new().apply()


func test_battle_layers_have_the_same_length() -> void:
	for id: String in Music.HIGH_LAYER:
		var base: float = (load(Music.path_for(id)) as AudioStream).get_length()
		assert_float((load(Music.path_for(Music.HIGH_LAYER[id])) as AudioStream).get_length()).is_equal_approx(base, 0.0001)


func test_quiet_openings_play_only_once() -> void:
	for id: String in Music.LOOP_FROM:
		var stream: AudioStreamOggVorbis = Music._looped(id) as AudioStreamOggVorbis
		assert_bool(stream.loop).is_true()
		assert_float(stream.loop_offset).is_equal_approx(Music.LOOP_FROM[id], 0.0001)
		assert_float(stream.loop_offset).is_less(stream.get_length())
	assert_float(Music.LOOP_FROM["battle"]).is_equal(Music.LOOP_FROM["battle_high"]) # دو لایه با هم برمی‌گردند
	assert_float((Music._looped("boss") as AudioStreamOggVorbis).loop_offset).is_equal(0.0)


func test_intensity_brings_in_the_high_layer() -> void:
	var music: Music = _music()
	music.set_process(false)
	music.play("battle")
	var layers: AudioStreamSynchronized = music.active_player().stream
	music._mix(1.0)
	assert_float(layers.get_sync_stream_volume(1)).is_equal(Music.SILENT_DB)
	music.set_intensity(1.0)
	music._mix(Music.INTENSITY_SECONDS)
	assert_float(layers.get_sync_stream_volume(1)).is_equal_approx(0.0, 0.01)
	music.play("menu") # نبرد بعدی دوباره آرام شروع می‌شود
	assert_float(music.intensity).is_equal(0.0)


func test_big_sounds_duck_the_music_and_it_comes_back() -> void:
	var music: Music = _music()
	music.set_process(false)
	music.play("menu")
	music._mix(5.0)
	assert_float(music.active_player().volume_db).is_equal_approx(0.0, 0.01)
	music.duck(0.5)
	music._mix(0.1)
	assert_float(music.active_player().volume_db).is_equal_approx(Music.DUCK_DB, 0.01)
	for i: int in 30:
		music._mix(0.1)
	assert_float(music.active_player().volume_db).is_equal_approx(0.0, 0.01)


func test_finale_silences_the_music_then_the_menu_returns() -> void:
	var music: Music = _music()
	music.set_process(false)
	music.play("battle")
	music._mix(5.0)
	music.finale()
	music._mix(5.0)
	assert_bool(music.active_player().playing).is_false()
	music._scene = get_tree().current_scene
	music._process(Music.AFTER_FINALE_SECONDS + 0.1)
	assert_str(music.current).is_equal(Music.home_track())


func test_battle_music_heats_up_towards_the_end() -> void:
	assert_float(Board.music_heat(1, 1)).is_equal(0.0)
	assert_float(Board.music_heat(4, 1)).is_equal(0.5)
	assert_float(Board.music_heat(6, 1)).is_equal(1.0)
	assert_float(Board.music_heat(2, Board.HOT_STAKE)).is_equal(1.0)


func test_story_pages_have_their_own_track() -> void:
	assert_str(Music.track_for_scene("res://scenes/story/story_map.tscn")).is_equal("story")
	assert_str(Music.track_for_scene("res://scenes/story/tales_screen.tscn")).is_equal("story")


func test_battles_take_turns_and_the_boss_keeps_its_own() -> void:
	var first: String = Music.next_battle(false)
	assert_str(Music.next_battle(true)).is_equal("boss")
	var second: String = Music.next_battle(false)
	assert_array([first, second]).contains_exactly_in_any_order(Music.BATTLES)
	assert_str(Music.next_battle(false)).is_equal(first)


func test_the_board_choice_survives_the_scene_change() -> void:
	var music: Music = _music()
	music.set_process(false)
	for id: String in ["boss", "battle_b", "battle"]:
		music.play(id)
		music._enter("battle")
		assert_str(music.current).is_equal(id)
	music._enter("story")
	assert_str(music.current).is_equal("story")
	music._enter("battle")
	assert_str(music.current).is_equal("battle")


func test_story_music_returns_after_a_story_battle() -> void:
	var music: Music = _music()
	music.set_process(false)
	music.play("boss")
	music.finale(true)
	music._scene = get_tree().current_scene
	music._process(Music.AFTER_FINALE_SECONDS + 0.1)
	assert_str(music.current).is_equal("story")


func test_yalda_sky_and_yalda_days_bring_the_yalda_track() -> void:
	GameClock.now()
	var base: int = GameClock._base
	SkyLook.set_current("yalda")
	assert_str(Music.home_track()).is_equal("yalda")
	assert_str(Music.track_for_scene("res://scenes/menu/main_menu.tscn")).is_equal("yalda")
	SkyLook.set_current("night")
	GameClock._base = int(Time.get_unix_time_from_datetime_string("2027-12-21T12:00:00"))
	assert_str(Music.home_track()).is_equal("yalda")
	GameClock._base = int(Time.get_unix_time_from_datetime_string("2027-06-10T12:00:00"))
	assert_str(Music.home_track()).is_equal("menu")
	GameClock._base = base
	SkyLook.set_current("")
