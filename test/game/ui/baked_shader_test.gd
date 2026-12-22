extends GdUnitTestSuite
## BakedShader: شیدر تمام‌صفحه به SubViewport کم‌نرخ می‌رود ولی ماده و ظاهر همان می‌ماند، با تغییر اندازه همراه می‌شود و دوبار اعمال نمی‌شود.


func _rect(size: Vector2) -> ColorRect:
	var rect: ColorRect = auto_free(ColorRect.new())
	var mat: ShaderMaterial = ShaderMaterial.new()
	mat.shader = Shader.new()
	rect.material = mat
	rect.size = size
	add_child(rect)
	return rect


func test_material_moves_into_the_viewport() -> void:
	var rect: ColorRect = _rect(Vector2(720, 1280))
	var mat: Material = rect.material
	var viewport: SubViewport = BakedShader.apply(rect)
	assert_object(viewport).is_not_null()
	assert_object(rect.material).is_null()
	assert_object(viewport.get_child(0).get("material")).is_same(mat)
	assert_bool(rect.get_child(0) is TextureRect).is_true() # زیر فرزندان قبلی (ذرات) رسم می‌شود
	assert_object(BakedShader.apply(rect)).is_null() # دوباره اعمال نمی‌شود


func test_viewport_follows_resize_and_caps_the_width() -> void:
	var rect: ColorRect = _rect(Vector2(1080, 2400))
	var viewport: SubViewport = BakedShader.apply(rect)
	assert_int(viewport.size.x).is_equal(720)
	assert_int(viewport.size.y).is_equal(1600)
	rect.size = Vector2(360, 640) # کوچک‌تر از سقف: اندازه‌ی واقعی
	assert_int(viewport.size.x).is_equal(360)
	assert_int(viewport.size.y).is_equal(640)
	assert_vector((viewport.get_child(0) as Control).size).is_equal(Vector2(360, 640))


func test_rect_without_material_is_left_alone() -> void:
	var rect: ColorRect = auto_free(ColorRect.new())
	assert_object(BakedShader.apply(rect)).is_null()
	assert_int(rect.get_child_count()).is_equal(0)
