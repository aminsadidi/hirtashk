extends GdUnitTestSuite
## TurnPips و FarrOrb: نوبت و فرّ نمایش داده‌شده به مقدار درست می‌رسند.


func test_turn_pips_follow_turn() -> void:
	var pips: TurnPips = auto_free(TurnPips.new(6))
	add_child(pips)
	pips.set_turn(1)
	pips.set_turn(4)
	assert_int(pips.turn).is_equal(4)
	assert_float(pips.custom_minimum_size.x).is_equal(TurnPips.STEP * 6)


func test_farr_orb_drains_to_new_fill_with_segments() -> void:
	var orb: FarrOrb = auto_free(FarrOrb.new())
	add_child(orb)
	orb.size = Vector2(100, 100)
	orb.show_farr(4, 4)
	orb.show_farr(1, 4)
	await await_millis(int((FarrOrb.REFILL_SECONDS + 0.2) * 1000.0))
	var mat: ShaderMaterial = (orb.get_child(0) as ColorRect).material as ShaderMaterial
	assert_float(float(mat.get_shader_parameter("fill"))).is_equal_approx(0.25, 0.001)
	assert_int(int(mat.get_shader_parameter("segments"))).is_equal(4)
	assert_vector(orb.scale).is_equal_approx(Vector2.ONE, Vector2(0.001, 0.001))
