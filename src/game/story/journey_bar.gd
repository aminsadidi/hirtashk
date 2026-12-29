class_name JourneyBar
extends Button
## نوار سفر روی نقشه‌ی داستان: جان‌ها (چراغ‌های روشن و خاموش) در راست و مدال توشه‌ها در چپ. لمسش کوله‌پشتی را باز می‌کند.

const LAMP: Vector2 = Vector2(30, 38)
const COIN: float = 50.0
const COIN_STEP: float = 38.0
const LIT: Color = Color(1.0, 0.78, 0.32)
const CORE: Color = Color(1.0, 0.97, 0.8)
const OUT: Color = Color(0.42, 0.42, 0.56, 0.9)
const PLATE: Color = Color(0.05, 0.05, 0.16, 0.82)
const EDGE: Color = Color(0.95, 0.71, 0.27, 0.75)
const MARGIN: float = 20.0
const MAX_COINS: int = 5
const BUST: Vector4 = Vector4(0.12, 0.03, 0.76, 0.507)

var lives: int = 0
var full: int = 0
var _coins: Array[CommanderMedallion] = []
var _count: Label
var _beat: float = 0.0


func _init() -> void:
	name = "JourneyBar"
	flat = true
	custom_minimum_size = Vector2(0, 66)
	layout_direction = Control.LAYOUT_DIRECTION_LTR
	for state: String in ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]:
		add_theme_stylebox_override(state, StyleBoxEmpty.new())
	_count = Label.new()
	_count.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_count.add_theme_font_size_override("font_size", 27)
	_count.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	add_child(_count)
	resized.connect(_place)


func show_journey(save: SaveData) -> void:
	var j: Dictionary = Journey.state(save)
	lives = Journey.lives(save)
	full = maxi(lives, Journey.full_lives(int(j["chapter"]), Lenient.int_or(j.get("falls"), 0)))
	for c: CommanderMedallion in _coins:
		c.queue_free()
	_coins.clear()
	var ids: Array = Journey.boons(save)
	for i: int in mini(ids.size(), MAX_COINS):
		var coin: CommanderMedallion = CommanderMedallion.make(COIN)
		var id: String = str(ids[ids.size() - 1 - i])
		coin.set_portrait(BoonRow.art_of(id))
		if BoonRow.is_card(id): # نیم‌تنه، نه همه‌ی نقاشی ایستاده
			(coin.material as ShaderMaterial).set_shader_parameter("portrait_rect", BUST)
		add_child(coin)
		_coins.append(coin)
	_count.text = tr("JOURNEY_PACK_EMPTY") if ids.is_empty() else ("+" + Fa.digits(ids.size() - MAX_COINS) if ids.size() > MAX_COINS else "")
	_place()
	queue_redraw()


## چراغی که همین حالا خاموش یا روشن شد یک بار می‌تپد.
func beat() -> void:
	var t: Tween = create_tween()
	t.tween_method(func(v: float) -> void:
		_beat = v
		queue_redraw(), 1.0, 0.0, 0.9).set_ease(Tween.EASE_OUT)


func _place() -> void:
	for i: int in _coins.size():
		_coins[i].position = Vector2(MARGIN + COIN_STEP * i, (size.y - COIN) * 0.5)
	_count.position = Vector2(MARGIN + (COIN_STEP * _coins.size() + 18.0 if not _coins.is_empty() else 0.0), 0.0)
	_count.size = Vector2(0, size.y)


func _draw() -> void:
	var plate: StyleBoxFlat = StyleBoxFlat.new()
	plate.bg_color = PLATE
	plate.border_color = EDGE
	plate.set_border_width_all(2)
	plate.set_corner_radius_all(roundi(size.y * 0.5))
	plate.anti_aliasing_size = 1.2
	draw_style_box(plate, Rect2(Vector2.ZERO, size))
	for i: int in full:
		var at: Vector2 = Vector2(size.x - MARGIN - LAMP.x * (i + 0.5) - 4.0 * i, size.y * 0.5)
		var lit: bool = i < lives
		var swell: float = 1.0 + (_beat * 0.6 if i == lives else 0.0)
		_lamp(at, lit, swell)


## شعله‌ی اسلیمی: دو کمان که در نوک به هم می‌رسند، روی کاسه‌ی کوچک چراغ.
func _lamp(at: Vector2, lit: bool, swell: float) -> void:
	var h: float = LAMP.y * 0.5 * swell
	var w: float = LAMP.x * 0.34 * swell
	if lit:
		draw_circle(at + Vector2(0, -2), LAMP.x * 0.62, Color(LIT, 0.16))
		draw_colored_polygon(_flame(at, w, h), LIT)
		draw_colored_polygon(_flame(at + Vector2(0, h * 0.2), w * 0.5, h * 0.52), CORE)
	else:
		var ring: PackedVector2Array = _flame(at, w, h)
		ring.append(ring[0])
		draw_polyline(ring, OUT, 2.0, true)
	draw_arc(at + Vector2(0, h * 0.42), w * 1.35, 0.25, PI - 0.25, 12, EDGE if lit else OUT, 3.0, true)


static func _flame(at: Vector2, w: float, h: float) -> PackedVector2Array:
	var out: PackedVector2Array = []
	for i: int in 25:
		var t: float = i / 24.0
		var a: float = t * TAU - PI * 0.5
		var pinch: float = pow(0.5 + 0.5 * sin(a), 0.75) # بالا باریک، پایین پهن
		out.append(at + Vector2(cos(a) * w * pinch * 1.25, sin(a) * h * 0.78 - h * 0.1))
	out.remove_at(24)
	return out
