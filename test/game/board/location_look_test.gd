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


func test_every_location_has_rule_text() -> void:
	for file: String in DirAccess.get_files_at("res://data/locations"):
		if file.ends_with(".json"):
			assert_str(LocationLook.rule_text(file.get_basename())).override_failure_message(file).is_not_empty()
			var short: String = LocationLook.tile_text(file.get_basename())
			assert_int(short.length()).override_failure_message(file).is_between(4, 27) # روی کاشی درشت در دو خط جا شود
	assert_str(LocationLook.rule_text("")).is_empty()
	assert_str(LocationLook.rule_text("no_such_place")).is_empty()
