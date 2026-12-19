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
