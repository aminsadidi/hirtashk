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
	assert_int(CardLook.figure_tier("kourosh", 2)).is_equal(1) # رده‌ی ۲ ندارد: به ۱ برمی‌گردد
	assert_int(CardLook.figure_tier("no_such_card", 4)).is_equal(0)


func test_every_card_has_its_own_art_for_the_two_top_tiers() -> void:
	for id: String in ContentDb.shared().cards:
		for tier: int in [3, 4]:
			for layer: String in ["bg", "fg"]:
				assert_str(CardLook.tier_art_path(id, tier, layer)).contains("%s_t%d_%s" % [id, tier, layer])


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


func test_hero_grows_out_of_the_card_with_every_tier() -> void:
	for head: float in [0.0, 0.07, 0.28]: # سر در نقاشی‌ها جاهای گوناگون است، بیرون‌زدگی یکی
		var top: Array[float] = []
		var wide: Array[float] = []
		for tier: int in [2, 3, 4]:
			var r: Vector4 = CardLook.figure_rect(tier, head)
			top.append(r.y + head * r.w)
			wide.append(r.z)
			assert_float(r.y + r.w).is_greater_equal(CardLook.FIGURE_FOOT - 0.01)
			assert_float(r.w / r.z).is_equal_approx(1.5, 0.001)
		assert_float(top[0]).is_between(0.0, 10.0) # از طاق رد شده، درون کارت
		assert_float(top[1]).is_less(0.0)
		assert_float(top[2]).is_less(top[1])
		assert_bool(wide[0] < wide[1] and wide[1] < wide[2]).is_true()


## کارتی که هنوز نقاشی رده‌ی بالا ندارد هم با ارتقا از قاب بیرون می‌زند.
func test_card_without_new_art_still_breaks_out() -> void:
	var low: ShaderMaterial = CardLook.face_material("common", "modern", "jangali_fighter", false, true, 1)
	var top: ShaderMaterial = CardLook.face_material("common", "modern", "jangali_fighter", false, true, 10)
	assert_float((low.get_shader_parameter("figure_rect") as Vector4).y).is_greater(0.0)
	assert_float((top.get_shader_parameter("figure_rect") as Vector4).y).is_less(-CardLook.MARGIN)
	assert_float(top.get_shader_parameter("margin")).is_equal(CardLook.BREAK_OUT_MARGIN)
