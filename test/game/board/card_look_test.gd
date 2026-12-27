extends GdUnitTestSuite


func test_art_tier_follows_card_level() -> void:
	assert_int(CardLook.art_tier(1)).is_equal(1)
	assert_int(CardLook.art_tier(3)).is_equal(1)
	assert_int(CardLook.art_tier(4)).is_equal(2)
	assert_int(CardLook.art_tier(6)).is_equal(2)
	assert_int(CardLook.art_tier(7)).is_equal(3)
	assert_int(CardLook.art_tier(9)).is_equal(3)
	assert_int(CardLook.art_tier(10)).is_equal(4)


func test_art_tier_is_clamped() -> void:
	assert_int(CardLook.art_tier(0)).is_equal(1)
	assert_int(CardLook.art_tier(25)).is_equal(CardLook.MAX_TIER)


func test_missing_tier_art_falls_back_to_null_without_files() -> void:
	assert_object(CardLook.tier_art("no_such_card", 4, "fg")).is_null()
	assert_object(CardLook.tier_art("", 1, "bg")).is_null()


func test_face_material_accepts_level() -> void:
	var mat: ShaderMaterial = CardLook.face_material("legendary", "myth", "rostam", false, true, 10)
	assert_object(mat).is_not_null()


func test_only_high_tiers_break_out_of_frame() -> void:
	assert_bool(CardLook.breaks_out(1)).is_false()
	assert_bool(CardLook.breaks_out(2)).is_false()
	assert_bool(CardLook.breaks_out(3)).is_true()
	assert_bool(CardLook.breaks_out(4)).is_true()


func test_figure_tier_is_zero_without_files() -> void:
	assert_int(CardLook.figure_tier("no_such_card", 4)).is_equal(0)


func test_imported_art_is_found_in_any_format() -> void:
	assert_object(CardLook.art_for("rostam", "_bg")).is_not_null() # jpg
	assert_object(CardLook.art_for("rostam", "_fg")).is_not_null() # webp
	assert_int(CardLook.figure_tier("rostam", 4)).is_equal(4)
	assert_int(CardLook.figure_tier("kourosh", 4)).is_equal(3) # رده‌ی ۴ ندارد: به ۳ برمی‌گردد
	assert_int(CardLook.figure_tier("jangali_fighter", 4)).is_equal(1) # فقط رده‌ی ۱


func test_location_art_and_near_layer() -> void:
	var mat: ShaderMaterial = LocationLook.tile_material("damavand")
	assert_bool(mat.get_shader_parameter("has_art")).is_true()
	assert_bool(mat.get_shader_parameter("has_near")).is_true()
	assert_bool(LocationLook.tile_material("no_such_location").get_shader_parameter("has_art")).is_false()


func test_lane_backdrop_only_for_painted_locations() -> void:
	var column: LocationColumn = auto_free(load("res://scenes/board/location_column.tscn").instantiate())
	add_child(column)
	var backdrop: ColorRect = column.get_node("Backdrop")
	column.set_location_name("ناشناخته", "no_such_location")
	assert_object((backdrop.material as ShaderMaterial).get_shader_parameter("art")).is_null()
	column.set_location_name("دماوند", "damavand")
	assert_object((backdrop.material as ShaderMaterial).get_shader_parameter("art")).is_not_null()


func test_tier_marks_follow_level_and_light_mode() -> void:
	assert_int(CardLook.face_material("common", "myth", "kaveh", false, false, 1).get_shader_parameter("tier")).is_equal(1)
	var top: ShaderMaterial = CardLook.face_material("common", "myth", "kaveh", false, false, 10)
	assert_int(top.get_shader_parameter("tier")).is_equal(4)
	assert_bool(top.get_shader_parameter("tier_fx")).is_true()
	assert_bool(CardLook.face_material("common", "myth", "kaveh", false, true, 10).get_shader_parameter("tier_fx")).is_false()


func test_board_passes_player_card_levels() -> void:
	var col: Collection = Collection.new()
	col.add_card("rostam")
	col.cards["rostam"]["level"] = 7
	col.add_card("kaveh")
	assert_dict(Board.card_levels(col)).is_equal({"rostam": 7, "kaveh": 1})


## پشت کارت نقاشی نشان نمی‌دهد، پس نباید آن را در حافظه بیاورد.
func test_the_back_of_a_card_holds_no_painting() -> void:
	var back: ShaderMaterial = CardLook.face_material("legendary", "myth", "rostam", true)
	assert_object(back.get_shader_parameter("art_texture")).is_null()
	assert_object(back.get_shader_parameter("figure_texture")).is_null()
	assert_object(CardLook.face_material("legendary", "myth", "rostam").get_shader_parameter("art_texture")).is_not_null()
