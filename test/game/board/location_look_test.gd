extends GdUnitTestSuite
## LocationLook: «جلوه‌های سبک» کاشی سنگر را آرام می‌کند (بی‌ستاره‌ی چرخان و هاله‌ی تپنده).


func after_test() -> void:
	SettingsStore._light_cache = -1


func test_tile_follows_light_effects_setting() -> void:
	SettingsStore._light_cache = 1
	assert_bool(LocationLook.tile_material("").get_shader_parameter("calm")).is_true()
	assert_bool(LocationLook.tile_material("damavand").get_shader_parameter("calm")).is_true()
	SettingsStore._light_cache = 0
	assert_bool(LocationLook.tile_material("").get_shader_parameter("calm")).is_false()
