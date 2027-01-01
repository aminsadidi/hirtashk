extends GdUnitTestSuite
## نقاشی‌های دانلودی: فهرست تازه است، نبودنشان بازی را نمی‌شکند، و فایل خراب هیچ‌وقت سوار نمی‌شود.

const DIR: String = "user://art_test/"
const LIST: String = "user://art_test.json"


func before_test() -> void:
	ArtPacks.dir = DIR
	DirAccess.make_dir_recursive_absolute(DIR)


func after_test() -> void:
	for file: String in DirAccess.get_files_at(DIR):
		DirAccess.remove_absolute(DIR + file)
	DirAccess.remove_absolute(DIR)
	ArtPacks.dir = ArtPacks.DEFAULT_DIR
	_use(ArtPacks.DEFAULT_MANIFEST)


func _use(path: String) -> void:
	ArtPacks.manifest = path
	ArtPacks.forget()


func _list(bytes: int, sha: String) -> void:
	var f: FileAccess = FileAccess.open(LIST, FileAccess.WRITE)
	f.store_string(JSON.stringify({"parts": [{"file": "a.pck", "bytes": bytes, "sha": sha, "probe": "res://assets/art/nothing.webp"}]}))
	f.close()
	_use(LIST)


func _write(file: String, text: String) -> void:
	var f: FileAccess = FileAccess.open(DIR + file, FileAccess.WRITE)
	f.store_string(text)
	f.close()


func test_manifest_matches_the_paintings() -> void:
	var list: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(ArtPacks.DEFAULT_MANIFEST))
	assert_int(list["files"].size()).is_greater(100)
	for path: String in list["files"]:
		assert_str(FileAccess.get_md5("res://" + path)).override_failure_message("%s changed: run tools/art_packs/build.sh" % path).is_equal(list["files"][path])


func test_every_left_out_painting_has_a_stand_in() -> void:
	var list: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(ArtPacks.DEFAULT_MANIFEST))
	for path: String in list["files"]:
		var other: String = ArtPacks.stand_in("res://" + path)
		if path.contains("/occasion/"):
			assert_str(other).is_empty()
		else:
			assert_bool(ResourceLoader.exists(other)).override_failure_message(path).is_true()
	assert_bool(list["files"].has(ArtPacks.SCENERY.trim_prefix("res://"))).is_false()


func test_first_chapter_and_prologue_stay_in_the_game() -> void:
	var files: Dictionary = (JSON.parse_string(FileAccess.get_file_as_string(ArtPacks.DEFAULT_MANIFEST)) as Dictionary)["files"]
	for path: String in files:
		assert_bool(path.contains("/story/c1_") or path.contains("/story/c2_") or path.contains("/prologue/")).is_false()
	assert_bool(files.has("assets/art/tales/worm_village_house.webp")).is_false()


func test_missing_painting_falls_back() -> void:
	assert_object(ArtPacks.texture("res://assets/art/tales/not_there.webp")).is_not_null()
	assert_object(ArtPacks.texture("res://assets/art/occasion/not_there_back.webp")).is_null()
	assert_str(ArtPacks.stand_in("res://assets/art/cards/arash_t9_bg.jpg")).is_empty()


func test_broken_file_is_thrown_away() -> void:
	_list(5, "hello".sha256_text())
	_write("part.tmp", "hellp")
	assert_bool(ArtPacks.take(ArtPacks.parts()[0], DIR + "part.tmp")).is_false()
	_write("part.tmp", "hell")
	assert_bool(ArtPacks.take(ArtPacks.parts()[0], DIR + "part.tmp")).is_false()
	assert_array(Array(DirAccess.get_files_at(DIR))).is_empty()


func test_start_cleans_old_and_half_files() -> void:
	_list(5, "hello".sha256_text())
	_write("old.pck", "x")
	_write("a.pck", "hel")
	_write("part.tmp", "he")
	ArtPacks.mount_all()
	assert_array(Array(DirAccess.get_files_at(DIR))).is_empty()


func test_sizes_and_address() -> void:
	_list(4100000, "")
	assert_int(ArtPacks.megabytes(ArtPacks.bytes_of(ArtPacks.missing()))).is_equal(5)
	assert_str(ArtDownload.address("wss://play.example.ir/ws", "01-a.pck")).is_equal("https://play.example.ir/art/01-a.pck")


func test_download_gives_up_quietly_without_a_server() -> void:
	_list(5, "")
	var loader: ArtDownload = auto_free(ArtDownload.new())
	loader.server = ""
	assert_bool(loader.wanted()).is_false()
	loader.start()
	assert_bool(loader.running).is_false()
	loader.server = "ws://127.0.0.1:1"
	assert_bool(loader.wanted()).is_true()


func test_offer_waits_for_a_win_and_some_days() -> void:
	_list(5, "")
	var loader: ArtDownload = ArtDownload.instance()
	var before: String = loader.server
	loader.server = "ws://127.0.0.1:1"
	var settings: SettingsStore = SettingsStore.new()
	var save: SaveData = SaveData.new()
	assert_bool(ArtOffer.due(settings, save, 100)).is_false()
	save.wins = 1
	assert_bool(ArtOffer.due(settings, save, 100)).is_true()
	settings.art_asked_day = 99
	assert_bool(ArtOffer.due(settings, save, 100)).is_false()
	assert_bool(ArtOffer.due(settings, save, 102)).is_true()
	settings.art_wanted = true
	assert_bool(ArtOffer.due(settings, save, 102)).is_false()
	loader.server = before


func test_wish_is_kept_in_settings() -> void:
	var store: SettingsStore = SettingsStore.new()
	store.art_wanted = true
	store.art_asked_day = 7
	store.save_to("user://art_settings_test.cfg")
	var back: SettingsStore = SettingsStore.load_from("user://art_settings_test.cfg")
	assert_bool(back.art_wanted).is_true()
	assert_int(back.art_asked_day).is_equal(7)
	DirAccess.remove_absolute("user://art_settings_test.cfg")
