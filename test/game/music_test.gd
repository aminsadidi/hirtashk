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
	assert_str(Music.track_for_scene("res://scenes/menu/main_menu.tscn")).is_equal("menu")
	assert_str(Music.track_for_scene("res://scenes/shop/shop_screen.tscn")).is_equal("menu")
	assert_str(Music.track_for_scene("")).is_equal("menu")


func test_music_files_exist_and_loop() -> void:
	for id: String in ["menu", "battle"]:
		assert_str(Music.path_for(id)).is_not_empty()
		assert_object(load(Music.path_for(id))).is_instanceof(AudioStreamOggVorbis)
		assert_int(FileAccess.get_file_as_bytes(Music.path_for(id)).size()).is_less(800_000)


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
	assert_str(battle_player.stream.resource_path).is_equal(Music.path_for("battle"))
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
