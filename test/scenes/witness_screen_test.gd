extends GdUnitTestSuite
## صفحه‌ی رمز شاهد: زدن نشان‌ها، باز شدن قصه، پاک کردن و کلید خاموش.

const SAVE: String = "user://witness_screen_test_save.json"


func before_test() -> void:
	_clean()
	Witness.forget()


func after_test() -> void:
	_clean()
	Witness.forget()


func _clean() -> void:
	for suffix: String in ["", ".bak", ".tmp"]:
		if FileAccess.file_exists(SAVE + suffix):
			DirAccess.remove_absolute(SAVE + suffix)


func _screen() -> WitnessScreen:
	var screen: WitnessScreen = auto_free(load(WitnessScreen.PATH).instantiate())
	screen.save_path = SAVE
	add_child(screen)
	return screen


func test_a_right_code_opens_the_page_and_the_story() -> void:
	(Witness.book()["witnesses"] as Array)[4]["hash"] = Witness.digest([1, 1, 1, 1] as Array[int])
	var screen: WitnessScreen = _screen()
	assert_int(screen.pages.size()).is_equal(Witness.all().size())
	for i: int in Witness.LENGTH:
		screen.keys[1].pressed.emit()
	await get_tree().create_timer(2.2).timeout
	assert_object(screen.reader).is_not_null()
	var id: String = Witness.all()[4]["id"]
	assert_array(Witness.found(PlayerData.load(SAVE).missions)).is_equal([id])
	assert_bool(screen.pages[id].disabled).is_false()
	screen.go_back()
	assert_object(screen.reader).is_null()


func test_a_wrong_code_clears_and_changes_nothing() -> void:
	(Witness.book()["witnesses"] as Array).clear()
	var screen: WitnessScreen = _screen()
	screen.press(2)
	screen.press(3)
	screen.undo()
	assert_array(screen.marks).is_equal([2])
	for i: int in 3:
		screen.press(0)
	await get_tree().create_timer(1.6).timeout
	assert_array(screen.marks).is_empty()
	assert_bool(screen.busy).is_false()
