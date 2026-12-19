class_name MissionEmblem
extends Control
## نشان نوع مأموریت روزانه: ستاره‌ی هشت‌پر لاجوردی با نقش طلایی (شمشیرها، تاج، درفش، کارت، سپر)؛
## آماده‌ی گرفتن = ستاره‌ی طلایی، گرفته‌شده = فیروزه‌ای.

const SIDE: float = 84.0
const STAR_DARK: Color = Color(0.04, 0.06, 0.2)
const STAR_IDLE: Color = Color(0.13, 0.2, 0.5)
const STAR_READY: Color = Color(0.95, 0.68, 0.2)
const STAR_CLAIMED: Color = Color(0.18, 0.62, 0.58)
const GOLD: Color = Color(1.0, 0.86, 0.45)
const INK: Color = Color(0.05, 0.05, 0.14)
## شناسه‌ی مأموریت ← نقش؛ مأموریت ناشناخته نقش کارت می‌گیرد.
const GLYPHS: Dictionary = {
	"win2": "swords", "win3": "swords", "kings3": "crown", "rajaz_win": "banner",
	"big10": "shield", "myth5": "cards", "modern5": "cards", "play12": "cards",
}

var mission_id: String = ""
## "idle" | "ready" | "claimed"
var state: String = "idle"


func _init() -> void:
	custom_minimum_size = Vector2(SIDE, SIDE)
	size_flags_vertical = Control.SIZE_SHRINK_CENTER
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func set_mission(id: String, new_state: String) -> void:
	if id == mission_id and new_state == state:
		return
	mission_id = id
	state = new_state
	queue_redraw()


static func glyph_of(id: String) -> String:
	return GLYPHS.get(id, "cards")


func _draw() -> void:
	var c: Vector2 = size * 0.5
	var r: float = minf(size.x, size.y) * 0.5
	var face: Color = STAR_READY if state == "ready" else (STAR_CLAIMED if state == "claimed" else STAR_IDLE)
	_star(c, r, GOLD.darkened(0.35))
	_star(c, r * 0.9, STAR_DARK)
	_star(c, r * 0.8, face)
	draw_circle(c, r * 0.5, Color(STAR_DARK, 0.55))
	var ink: Color = INK if state == "ready" else GOLD
	match glyph_of(mission_id):
		"swords": _swords(c, r * 0.46, ink)
		"crown": _crown(c, r * 0.4, ink)
		"banner": _banner(c, r * 0.42, ink)
		"shield": _shield(c, r * 0.4, ink)
		_: _cards(c, r * 0.4, ink)


func _star(c: Vector2, r: float, color: Color) -> void:
	for turn: float in [0.0, PI / 4.0]:
		var pts: PackedVector2Array = PackedVector2Array()
		for i: int in 4:
			var a: float = turn + PI / 4.0 + i * PI / 2.0
			pts.append(c + Vector2(cos(a), sin(a)) * r)
		draw_colored_polygon(pts, color)


## دو شمشیر ضربدری: تیغه، قبضه‌ی کوتاه عمود و گوی دسته.
func _swords(c: Vector2, s: float, ink: Color) -> void:
	for side: float in [-1.0, 1.0]:
		var tip: Vector2 = c + Vector2(side * s, -s)
		var hilt: Vector2 = c + Vector2(-side * s * 0.62, s * 0.62)
		draw_line(tip, hilt, ink, s * 0.26, true)
		var across: Vector2 = Vector2(side, side).normalized() * s * 0.32
		draw_line(hilt - across, hilt + across, ink, s * 0.16, true)
		draw_circle(c + Vector2(-side * s * 0.92, s * 0.92), s * 0.13, ink)


func _crown(c: Vector2, s: float, ink: Color) -> void:
	var base: float = c.y + s * 0.55
	draw_colored_polygon(PackedVector2Array([
		Vector2(c.x - s, base), Vector2(c.x - s, c.y - s * 0.55), Vector2(c.x - s * 0.5, c.y),
		Vector2(c.x, c.y - s * 0.85), Vector2(c.x + s * 0.5, c.y), Vector2(c.x + s, c.y - s * 0.55),
		Vector2(c.x + s, base)]), ink)
	for x: float in [-1.0, 0.0, 1.0]:
		draw_circle(Vector2(c.x + x * s, c.y - s * (0.85 if x == 0.0 else 0.6)), s * 0.15, ink)


## درفش رجز: میله و پرچم دم‌چلچله‌ای.
func _banner(c: Vector2, s: float, ink: Color) -> void:
	var pole: float = c.x - s * 0.7
	draw_line(Vector2(pole, c.y - s), Vector2(pole, c.y + s), ink, s * 0.18, true)
	draw_colored_polygon(PackedVector2Array([
		Vector2(pole, c.y - s * 0.95), Vector2(c.x + s, c.y - s * 0.95),
		Vector2(c.x + s * 0.55, c.y - s * 0.4), Vector2(c.x + s, c.y + s * 0.15), Vector2(pole, c.y + s * 0.15)]), ink)


func _shield(c: Vector2, s: float, ink: Color) -> void:
	draw_colored_polygon(PackedVector2Array([
		Vector2(c.x - s * 0.85, c.y - s * 0.8), Vector2(c.x, c.y - s), Vector2(c.x + s * 0.85, c.y - s * 0.8),
		Vector2(c.x + s * 0.75, c.y + s * 0.2), Vector2(c.x, c.y + s), Vector2(c.x - s * 0.75, c.y + s * 0.2)]), ink)


## دو کارت بادبزنی.
func _cards(c: Vector2, s: float, ink: Color) -> void:
	for i: int in 2:
		var angle: float = -0.3 + i * 0.5
		var half: Vector2 = Vector2(s * 0.5, s * 0.72)
		var pts: PackedVector2Array = PackedVector2Array()
		for corner: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
			pts.append(c + Vector2(s * (i - 0.5) * 0.5, 0) + (corner * half).rotated(angle))
		draw_colored_polygon(pts, ink)
		draw_polyline(pts + PackedVector2Array([pts[0]]), STAR_DARK, 2.0, true)
