extends GdUnitTestSuite
## آزمون دود: مطمئن می‌شود صفحه شروع و فونت‌ها بار می‌شوند.


func test_main_scene_loads() -> void:
	var scene: PackedScene = load("res://scenes/boot/main.tscn")
	assert_object(scene).is_not_null()
	var main: Control = auto_free(scene.instantiate())
	assert_int(main.layout_direction).is_equal(Control.LAYOUT_DIRECTION_RTL)


func test_persian_fonts_load() -> void:
	for path in [
		"res://assets/fonts/vazirmatn/Vazirmatn-Regular.ttf",
		"res://assets/fonts/lalezar/Lalezar-Regular.ttf",
		"res://assets/fonts/estedad/Estedad-Regular.ttf",
	]:
		var font: FontFile = load(path)
		assert_object(font).is_not_null()
		assert_bool(font.has_char("ه".unicode_at(0))).is_true()
