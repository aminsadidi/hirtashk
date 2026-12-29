class_name DeckPile
extends Control
## چند کارت باقی‌مانده در دسته‌ی بازیکن: سه پشت کارت روی هم و شمار با رقم فارسی.
## دسته که خالی شد پشت‌ها محو می‌شوند و رقم سرخ.

const CARD: Vector2 = Vector2(30, 42)
const BACK: Color = Color(0.12, 0.17, 0.42)
const EDGE: Color = Color(1.0, 0.8, 0.4)
const EMPTY: Color = Color(1.0, 0.45, 0.4)
const FONT: Font = preload("res://assets/fonts/lalezar/Lalezar-Regular.ttf")
const FONT_SIZE: int = 30

var count: int = -1
## پشت کارتی که بازیکن گذاشته؛ null = ساده.
var look: Texture2D = LookArt.texture(LookArt.worn("back"))


func _init() -> void:
	custom_minimum_size = Vector2(96, 52)
	size = custom_minimum_size
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func set_count(value: int) -> void:
	if value == count:
		return
	var drew: bool = count >= 0 and value < count
	count = value
	queue_redraw()
	if drew:
		pivot_offset = size * 0.5
		scale = Vector2(1.15, 1.15)
		create_tween().tween_property(self, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _draw() -> void:
	var layers: int = clampi(count, 0, 3)
	var base: Vector2 = Vector2(4.0, size.y - CARD.y - 4.0)
	if layers == 0:
		draw_rect(Rect2(base, CARD), Color(EDGE, 0.35), false, 2.0)
	for i: int in layers:
		var r: Rect2 = Rect2(base + Vector2(i * 4.0, -i * 4.0), CARD)
		draw_rect(r.grow(1.5), Color(0.03, 0.03, 0.1))
		if look != null:
			draw_texture_rect(look, r, false)
			draw_rect(r, EDGE, false, 1.0)
			continue
		draw_rect(r, BACK)
		draw_rect(r, EDGE, false, 1.5)
		draw_rect(r.grow(-6.0), Color(EDGE, 0.35), false, 1.0)
	var text: String = Fa.digits(maxi(count, 0))
	var at: Vector2 = Vector2(base.x + CARD.x + 18.0, size.y - 10.0)
	draw_string_outline(FONT, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE, 6, Color(0.03, 0.03, 0.1))
	draw_string(FONT, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE, EMPTY if count == 0 else EDGE)
