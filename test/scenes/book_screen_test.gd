extends GdUnitTestSuite
## صفحه‌ی دفتر یاد: گرفتن پاداش با لمس صفحه و ذخیره شدنش.

const SAVE: String = "user://book_screen_test_save.json"


func after_test() -> void:
	for suffix: String in ["", ".bak", ".tmp"]:
		if FileAccess.file_exists(SAVE + suffix):
			DirAccess.remove_absolute(SAVE + suffix)


func test_a_living_page_pays_once_and_is_saved() -> void:
	for i: int in HeroBook.NEED:
		PlayerData.record_missions({"won": true, "cards": ["arash"]}, SAVE, 1000)
	var screen: BookScreen = auto_free(load(BookScreen.PATH).instantiate())
	screen.save_path = SAVE
	add_child(screen)
	assert_int(screen.pages.size()).is_equal(BookScreen.heroes().size())
	assert_bool((screen.pages["rostam"] as Button).disabled).is_true()
	var before: int = PlayerData.load(SAVE).player.collection.coins
	(screen.pages["arash"] as Button).pressed.emit()
	assert_bool((screen.pages["arash"] as Button).disabled).is_true()
	assert_int(PlayerData.load(SAVE).player.collection.coins - before).is_equal(HeroBook.COINS)


func test_paintings_arrive_after_opening() -> void:
	var screen: BookScreen = auto_free(load(BookScreen.PATH).instantiate())
	screen.save_path = SAVE
	add_child(screen)
	var picture: TextureRect = (screen.pages["arash"] as Button).get_child(0)
	for i: int in 900:
		if picture.texture != null:
			break
		await get_tree().process_frame
	assert_object(picture.texture).is_not_null()
