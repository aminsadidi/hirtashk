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
	assert_object(BakedShader.material_of(rect)).is_same(mat)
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
	assert_vector((rect.get_meta("baked_inner") as Control).size).is_equal(Vector2(360, 640))


func test_rect_without_material_is_left_alone() -> void:
	var rect: ColorRect = auto_free(ColorRect.new())
	assert_object(BakedShader.apply(rect)).is_null()
	assert_int(rect.get_child_count()).is_equal(0)


## هر فریم فقط یک نوار رسم می‌شود و پس از یک دور، همه‌ی صفحه پوشیده شده.
func test_strips_cover_the_whole_picture() -> void:
	var rect: ColorRect = _rect(Vector2(720, 1601))
	var viewport: SubViewport = BakedShader.apply(rect)
	var baker: BakedShader = rect.get_meta("baker") as BakedShader
	baker.set_process(false)
	baker.set("_full_until", 0)
	var clip: Control = viewport.get_child(0) as Control
	var covered: float = 0.0
	for i: int in BakedShader.STRIPS:
		baker._process(1.0 / BakedShader.STRIPS_PER_SECOND + 0.0001)
		assert_float(clip.position.y).is_less_equal(covered)
		assert_float(clip.size.y).is_less(1601.0 / BakedShader.STRIPS + 2.0)
		covered = clip.position.y + clip.size.y
	assert_float(covered).is_equal(1601.0)


## برگشتن از پس‌زمینه یا باز شدن صفحه: فریم اول هرچقدر هم کند باشد، رسم کامل را یک نوار جایگزین نمی‌کند (نیمه‌ی خاکستری).
func test_a_slow_first_frame_keeps_the_full_picture() -> void:
	var rect: ColorRect = _rect(Vector2(720, 1600))
	var viewport: SubViewport = BakedShader.apply(rect)
	var baker: BakedShader = rect.get_meta("baker") as BakedShader
	baker.set_process(false)
	var clip: Control = viewport.get_child(0) as Control
	baker._notification(Node.NOTIFICATION_APPLICATION_RESUMED)
	baker._process(2.0)
	assert_vector(clip.size).is_equal(Vector2(720, 1600))
	assert_vector(clip.position).is_equal(Vector2.ZERO)
	baker.set("_full_until", 0) # رسم شد
	baker._process(2.0)
	assert_float(clip.size.y).is_less(300.0)
