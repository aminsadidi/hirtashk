extends GdUnitTestSuite
## LocationColumn: عدد قدرت هنگام تغییر می‌پرد و آرام سر جایش برمی‌گردد.

const COLUMN: PackedScene = preload("res://scenes/board/location_column.tscn")


func test_power_change_pops_then_settles() -> void:
	var column: LocationColumn = auto_free(COLUMN.instantiate())
	add_child(column)
	column.show_totals(3, 2)
	await await_millis(600)
	column.show_totals(7, 2)
	assert_float(column.player_power.scale.x).is_greater(1.0)
	assert_float(column.opponent_power.scale.x).is_equal(1.0) # عدد حریف عوض نشد
	await await_millis(600)
	assert_vector(column.player_power.scale).is_equal_approx(Vector2.ONE, Vector2(0.001, 0.001))
	assert_object(column.player_power.modulate).is_equal(Color.WHITE)
	assert_str(column.player_power.text).is_equal("۷")


func test_revealed_tile_keeps_the_current_lead() -> void:
	var column: LocationColumn = auto_free(COLUMN.instantiate())
	add_child(column)
	column.show_totals(2, 9)
	column.set_location_name("تخت جمشید", "takht_jamshid")
	await await_millis(1500) # پس از برگشتن کاشی، ماده‌ی تازه جای پنهان را گرفته است
	var art: ColorRect = column.find_child("TileArt", true, false)
	assert_float((art.material as ShaderMaterial).get_shader_parameter("lead")).is_equal(-1.0)


func test_revealed_location_shows_its_rule_and_hidden_does_not() -> void:
	var column: LocationColumn = auto_free(COLUMN.instantiate())
	add_child(column)
	column.set_location_name("نوبت ۲ رو می‌شود", "")
	var rule: Label = column.find_child("RuleLabel", true, false)
	assert_bool(rule.visible).is_false()
	column.set_location_name("دماوند", "damavand")
	assert_bool(rule.visible).is_false() # تا برگشتن کاشی پنهان
	await await_millis(1000)
	assert_bool(rule.visible).is_true()
	assert_str(rule.text).is_equal(LocationLook.tile_text("damavand"))


func test_tall_tile_grows_with_bigger_rule_and_moves_my_power() -> void:
	var column: LocationColumn = auto_free(COLUMN.instantiate())
	add_child(column)
	column.set_location_name("دماوند", "damavand")
	var rule: Label = column.find_child("RuleLabel", true, false)
	var before: float = column.player_power.offset_top
	column.set_tile_extra(999.0)
	assert_float(column.player_power.offset_top).is_equal(before + LocationColumn.TILE_EXTRA_MAX)
	assert_int(rule.get_theme_font_size("font_size")).is_equal(LocationColumn.RULE_FONT_TALL)
	assert_float(rule.position.x + rule.size.x * 0.5).is_equal_approx(LocationLook.TILE_SIZE.x * 0.5, 1.0) # وسط کاشی، نه بیرون از لبه
	column.set_tile_extra(0.0)
	assert_float(column.player_power.offset_top).is_equal(before)
	assert_int(rule.get_theme_font_size("font_size")).is_equal(LocationColumn.RULE_FONT)


func test_every_rule_fits_its_tile() -> void:
	var column: LocationColumn = auto_free(COLUMN.instantiate())
	add_child(column)
	column.set_tile_extra(LocationColumn.TILE_EXTRA_MAX)
	var rule: Label = column.find_child("RuleLabel", true, false)
	for file: String in DirAccess.get_files_at("res://data/locations"):
		column.set_location_name("سنگر", file.get_basename())
		await get_tree().process_frame
		rule = column.find_child("RuleLabel", true, false)
		assert_int(rule.get_line_count()).override_failure_message(file).is_less_equal(3)


func test_tap_on_a_revealed_tile_asks_for_the_big_view() -> void:
	var column: LocationColumn = auto_free(COLUMN.instantiate())
	add_child(column)
	var seen: Array[String] = []
	column.tile_tapped.connect(func(id: String, _name: String) -> void: seen.append(id))
	var tile: Control = (column.find_child("TileArt", true, false) as Control).get_parent() as Control
	var tap: InputEventMouseButton = InputEventMouseButton.new()
	tap.button_index = MOUSE_BUTTON_LEFT
	tile.gui_input.emit(tap)
	assert_array(seen).is_empty() # سنگر پنهان چیزی برای نشان دادن ندارد
	column.set_location_name("دماوند", "damavand")
	await await_millis(1000)
	tile.gui_input.emit(tap)
	assert_array(seen).is_equal(["damavand"])


func test_big_view_shows_the_rule_and_closes() -> void:
	var host: Control = auto_free(Control.new())
	add_child(host)
	var zoom: LocationZoom = LocationZoom.open(host, "damavand", "دماوند")
	assert_str((zoom.find_child("ZoomRule", true, false) as Label).text).is_equal(LocationLook.rule_text("damavand"))
	assert_object(LocationZoom.open(host, "damavand", "دماوند")).is_null()
	assert_bool(LocationZoom.close_open(get_tree())).is_true()
	assert_bool(LocationZoom.close_open(get_tree())).is_false()
