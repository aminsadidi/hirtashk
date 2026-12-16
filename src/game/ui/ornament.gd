@tool
class_name Ornament
extends Control
## جداکننده‌ی تزئینی طلایی: دو خط که به یک لوزی وسط می‌رسند.

const GOLD: Color = Color(0.95, 0.71, 0.27, 1.0)


func _ready() -> void:
	custom_minimum_size = Vector2(360, 28)


func _draw() -> void:
	var middle: Vector2 = size / 2.0
	var half: float = 12.0
	var fade: Color = Color(GOLD, 0.0)
	draw_polyline_colors(
		PackedVector2Array([Vector2(0, middle.y), middle - Vector2(half + 8, 0)]),
		PackedColorArray([fade, GOLD]), 3.0, true)
	draw_polyline_colors(
		PackedVector2Array([middle + Vector2(half + 8, 0), Vector2(size.x, middle.y)]),
		PackedColorArray([GOLD, fade]), 3.0, true)
	draw_colored_polygon(PackedVector2Array([
		middle + Vector2(0, -half), middle + Vector2(half, 0),
		middle + Vector2(0, half), middle + Vector2(-half, 0)]), GOLD)
	draw_colored_polygon(PackedVector2Array([
		middle + Vector2(0, -5), middle + Vector2(5, 0),
		middle + Vector2(0, 5), middle + Vector2(-5, 0)]), Color(0.10, 0.07, 0.24))
