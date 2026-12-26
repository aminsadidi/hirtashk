extends GdUnitTestSuite
## بسته‌ی داده‌ی سرور: نصب، نگه‌داری، و رد کردن هر چیز خراب.

const PATH: String = "user://content_files_test.txt"
const Revision: GDScript = preload("res://tools/data_revision.gd")
const PIXEL: String = "iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGAWjR9awAAAABJRU5ErkJggg=="


func before_test() -> void:
	ContentFiles.reset()
	ContentFiles.store_path = PATH


func after_test() -> void:
	if FileAccess.file_exists(PATH):
		DirAccess.remove_absolute(PATH)
	ContentFiles.reset()
	ContentFiles.store_path = "user://content_pack.txt"
	ContentUpdate.forget_caches()


func _pack(rev: int, rostam_power: int = 12) -> Dictionary:
	var files: Dictionary = {}
	for path: String in Revision.call("_files", "res://data"):
		files[path.trim_prefix("res://")] = FileAccess.get_file_as_string(path)
	var rostam: Dictionary = JSON.parse_string(files["data/cards/rostam.json"])
	rostam["power"] = rostam_power
	files["data/cards/rostam.json"] = JSON.stringify(rostam)
	return {"format": 1, "rev": rev, "files": files}


func _install(pack: Dictionary) -> ContentFiles.Result:
	var text: String = JSON.stringify(pack)
	return ContentFiles.install(text, text.sha256_text())


func test_revision_file_matches_the_data() -> void:
	var now: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(ContentFiles.REVISION_PATH))
	assert_str(now["sha"]).override_failure_message("داده عوض شده؛ tools/data_revision.gd را اجرا کن").is_equal(Revision.call("data_sha"))
	assert_int(ContentFiles.rev()).is_equal(int(now["rev"]))


func test_a_newer_pack_changes_the_game_at_once_and_after_a_restart() -> void:
	var rev: int = ContentFiles.builtin_rev() + 1
	assert_int((ContentDb.shared().cards["rostam"] as CardDef).power).is_not_equal(12)
	assert_int(_install(_pack(rev))).is_equal(ContentFiles.Result.OK)
	assert_int((PlayerData.content().cards["rostam"] as CardDef).power).is_equal(12)
	assert_int(ContentFiles.rev()).is_equal(rev)
	ContentFiles.reset() # بستن و باز کردن بازی
	assert_int((ContentDb.shared().cards["rostam"] as CardDef).power).is_equal(12)


func test_wrong_hash_and_malformed_packs_are_refused() -> void:
	assert_int(ContentFiles.install(JSON.stringify(_pack(99)), "nope")).is_equal(ContentFiles.Result.BROKEN)
	for bad: Dictionary in [{"format": 1, "rev": 99}, {"format": 1, "rev": 99, "files": {"src/x.gd": "1"}},
			{"format": 1, "rev": 99, "files": {"data/cards/a.json": "{"}},
			{"format": 1, "rev": 99, "files": {}, "art": {"assets/art/cards/a_fg.webp": "AAAA"}}]:
		assert_int(_install(bad)).is_equal(ContentFiles.Result.BROKEN)
	assert_bool(FileAccess.file_exists(PATH)).is_false()
	assert_int(ContentFiles.rev()).is_equal(ContentFiles.builtin_rev())


func test_rules_this_app_does_not_know_ask_for_an_app_update() -> void:
	var pack: Dictionary = _pack(99)
	pack["files"]["data/cards/rostam.json"] = '{"id": "rostam", "name_fa": "x", "kind": "dragon"}'
	assert_int(_install(pack)).is_equal(ContentFiles.Result.NEEDS_APP)
	pack = _pack(99)
	pack["format"] = 2
	assert_int(_install(pack)).is_equal(ContentFiles.Result.NEEDS_APP)
	assert_int((ContentDb.shared().cards["rostam"] as CardDef).power).is_not_equal(12)


func test_a_newer_app_drops_the_old_pack() -> void:
	var text: String = JSON.stringify(_pack(ContentFiles.builtin_rev()))
	var file: FileAccess = FileAccess.open(PATH, FileAccess.WRITE)
	file.store_string(text.sha256_text() + "\n" + text)
	file.close()
	assert_int((ContentDb.shared().cards["rostam"] as CardDef).power).is_not_equal(12)
	assert_bool(FileAccess.file_exists(PATH)).is_false()


func test_a_damaged_stored_pack_falls_back_to_the_built_in_data() -> void:
	var file: FileAccess = FileAccess.open(PATH, FileAccess.WRITE)
	file.store_string("abc\n{half")
	file.close()
	assert_int(ContentDb.shared().cards.size()).is_greater(30)
	assert_bool(FileAccess.file_exists(PATH)).is_false()


func test_new_card_with_its_picture() -> void:
	var pack: Dictionary = _pack(99)
	var card: Dictionary = JSON.parse_string(pack["files"]["data/cards/rostam.json"])
	card["id"] = "new_hero"
	pack["files"]["data/cards/new_hero.json"] = JSON.stringify(card)
	pack["art"] = {"assets/art/cards/new_hero_fg.png": PIXEL}
	assert_int(_install(pack)).is_equal(ContentFiles.Result.OK)
	assert_bool(ContentDb.shared().cards.has("new_hero")).is_true()
	assert_object(CardLook.tier_art("new_hero", 1, "fg")).is_not_null()


func test_address_and_need() -> void:
	assert_str(ContentUpdate.address("wss://play.example.test", 7)).is_equal("https://play.example.test/content?rev=7")
	assert_str(ContentUpdate.address("ws://127.0.0.1:8787/ws", 7)).is_equal("http://127.0.0.1:8787/content?rev=7")
	assert_bool(ContentUpdate.needed({})).is_false()
	assert_bool(ContentUpdate.needed({"rev": ContentFiles.rev(), "sha": "a"})).is_false()
	assert_bool(ContentUpdate.needed({"rev": ContentFiles.rev() + 1, "sha": "a"})).is_true()
