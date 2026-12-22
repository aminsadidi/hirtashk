class_name RewardArt
extends Control
## تصویر جایزه‌ها: بسته‌ی کارت (پاره می‌شود و فقط کارت می‌دهد) و کیسه‌ی زر (باز می‌شود و فقط سکه می‌دهد).
## عکس‌ها رندر سه‌بعدی‌اند (tools/icons3d)؛ پاره شدن، نور و لرزش همین‌جا کشیده می‌شود.

const DIR: String = "res://assets/ui/rewards/"
const COLORS: Dictionary = {
	"pack_s": Color(0.45, 0.93, 0.86), "pack_m": Color(0.68, 0.72, 1.0), "pack_l": Color(1.0, 0.56, 0.5),
	"pouch_s": Color(0.95, 0.74, 0.48), "pouch_m": Color(1.0, 0.82, 0.36),
}
const GOLD: Color = Color(1.0, 0.8, 0.36)
## خط پارگی زیر دوخت بالای بسته (کسری از بلندی) و دندانه‌هایش.
const TEAR_AT: float = 0.105
const TEETH: int = 14
const RAYS: int = 12

var type: String = ""
var status: String = "empty"
## ۰ تا ۱: جمع شدن نور و لرزش پیش از باز شدن.
var charge: float = 0.0:
	set(v):
		charge = v
		queue_redraw()
## ۰ تا ۱: پاره شدن بسته یا باز شدن دهانه‌ی کیسه.
var opening: float = 0.0:
	set(v):
		opening = v
		queue_redraw()

var _closed: Texture2D
var _opened: Texture2D
static var _halo_texture: GradientTexture2D


static func make(art_size: Vector2) -> RewardArt:
	var art: RewardArt = RewardArt.new()
	# پیش از اندازه دادن: جهت در اولین محاسبه‌ی جا ذخیره می‌شود و بیرون از درخت دیگر عوض نمی‌شود
	art.layout_direction = Control.LAYOUT_DIRECTION_LTR
	art.custom_minimum_size = art_size
	art.size = art_size
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	art.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS # تصویر بزرگ در قاب کوچک صفحه‌ی اصلی مات یا پرنویز نشود
	art.resized.connect(art.queue_redraw)
	return art


static func is_known(reward: String) -> bool:
	return COLORS.has(reward)


static func title(reward: String) -> String:
	return TranslationServer.translate("REWARD_" + reward.to_upper())


## آنچه داخلش است: «۵ کارت، دست‌کم یکی حماسی» یا «۱۰۰ تا ۱۵۰ سکه».
static func contents(reward: String) -> String:
	if ChestRoll.POUCHES.has(reward):
		var range_of: Dictionary = ChestRoll.POUCHES[reward]
		return TranslationServer.translate("REWARD_COINS_FMT") % [Fa.digits(range_of["min"]), Fa.digits(range_of["max"])]
	var pack: Dictionary = ChestRoll.PACKS[reward]
	var text: String = TranslationServer.translate("REWARD_CARDS_FMT") % Fa.digits(pack["picks"])
	if pack["floor"] == "common":
		return text
	return text + TranslationServer.translate("REWARD_FLOOR_FMT") % TranslationServer.translate("CARD_RARITY_" + String(pack["floor"]).to_upper())


static func color_of(reward: String) -> Color:
	return COLORS.get(reward, GOLD)


## وضعیت مثل ChestSlots.status: empty / locked / unlocking / ready.
func show_reward(reward: String, new_status: String, gems: bool = false) -> void:
	if reward != type:
		type = reward
		_closed = load(DIR + reward + ".webp") if is_known(reward) else null
	if reward.begins_with("pouch"): # کیسه‌ی جم‌دار با زمرد باز می‌شود، نه سکه
		_opened = load(DIR + reward + ("_gems.webp" if gems else "_open.webp"))
	status = new_status
	set_process(status == "ready" and not SettingsStore.light())
	queue_redraw()


func _process(_delta: float) -> void:
	if is_visible_in_tree():
		queue_redraw()


func _draw() -> void:
	var middle: Vector2 = size / 2.0
	if _closed == null or status == "empty":
		_draw_empty(middle)
		return
	var time: float = Time.get_ticks_msec() / 1000.0
	if status == "ready":
		_draw_rays(middle, time)
	var at: Vector2 = middle
	if charge > 0.0 and opening <= 0.0:
		at += Vector2(sin(time * 71.0), cos(time * 53.0)) * charge * size.y * 0.018
	elif status == "ready" and opening <= 0.0 and is_processing():
		at.y += sin(time * 2.6) * size.y * 0.014
	var dim: Color = Color(0.9, 0.91, 0.97) if status == "locked" else Color.WHITE
	if type.begins_with("pack"):
		_draw_pack(at, dim)
	else:
		_draw_pouch(at, dim)


func _fit(texture: Texture2D, at: Vector2, zoom: float = 1.0) -> Rect2:
	var source: Vector2 = texture.get_size()
	var k: float = minf(size.x / source.x, size.y / source.y) * zoom
	return Rect2(at - source * k / 2.0, source * k)


func _draw_empty(at: Vector2) -> void:
	var r: float = minf(size.x, size.y) * 0.3
	var star: PackedVector2Array = PackedVector2Array()
	for i: int in 17:
		star.append(at + Vector2.from_angle(PI * i / 8.0) * r * (1.0 if i % 2 == 0 else 0.76))
	draw_polyline(star, Color(0.62, 0.66, 0.86, 0.4), 2.5, true)


func _draw_rays(at: Vector2, time: float) -> void:
	var power: float = 0.45 + 0.35 * charge + 0.2 * opening
	var reach: float = minf(size.x, size.y) * (0.72 + 0.12 * charge + 0.2 * opening)
	var tint: Color = color_of(type).lerp(GOLD, 0.6)
	draw_texture_rect(_halo(), Rect2(at - Vector2(reach, reach), Vector2(reach, reach) * 2.0), false, Color(tint, 0.75 * power))
	for i: int in RAYS: # پرتوها بلند و کوتاه‌اند و هرکدام جدا کم و زیاد می‌شوند
		var a: float = TAU * i / RAYS + time * 0.12
		var pulse: float = 0.5 + 0.5 * sin(time * 1.3 + i * 2.4)
		var half: float = 0.05 + 0.035 * pulse
		var tip: float = reach * (0.72 + 0.3 * pulse)
		draw_polygon(PackedVector2Array([at, at + Vector2.from_angle(a - half) * tip, at + Vector2.from_angle(a + half) * tip]),
			PackedColorArray([Color(tint, 0.4 * power), Color(tint, 0.0), Color(tint, 0.0)]))


## هاله‌ی گرد نرم؛ یک بار ساخته می‌شود.
static func _halo() -> Texture2D:
	if _halo_texture == null:
		var ramp: Gradient = Gradient.new()
		ramp.offsets = PackedFloat32Array([0.0, 0.45, 1.0])
		ramp.colors = PackedColorArray([Color.WHITE, Color(1, 1, 1, 0.35), Color(1, 1, 1, 0.0)])
		_halo_texture = GradientTexture2D.new()
		_halo_texture.gradient = ramp
		_halo_texture.width = 128
		_halo_texture.height = 128
		_halo_texture.fill = GradientTexture2D.FILL_RADIAL
		_halo_texture.fill_from = Vector2(0.5, 0.5)
		_halo_texture.fill_to = Vector2(1.0, 0.5)
	return _halo_texture


func _draw_pack(at: Vector2, dim: Color) -> void:
	var box: Rect2 = _fit(_closed, at)
	if opening <= 0.0:
		draw_texture_rect(_closed, box, false, dim)
		if charge > 0.0: # نور از خط پارگی بیرون می‌زند
			var y: float = box.position.y + box.size.y * TEAR_AT
			draw_line(Vector2(box.position.x, y), Vector2(box.position.x + box.size.x * charge, y), Color(1.0, 0.97, 0.8, charge), 2.0 + 4.0 * charge, true)
		return
	var edge: PackedVector2Array = PackedVector2Array()
	for i: int in TEETH + 1:
		edge.append(Vector2(float(i) / TEETH, TEAR_AT + (0.012 if i % 2 == 0 else -0.012)))
	var open: float = clampf(opening, 0.0, 1.0)
	# نور از دهانه‌ی بسته
	var mouth: float = box.position.y + box.size.y * TEAR_AT
	var spread: float = box.size.x * (0.5 + 0.35 * open)
	var center_x: float = box.get_center().x
	var up: float = mouth - box.size.y * 0.4 * open
	var hot: Color = Color(1, 0.95, 0.72, 0.85 * open)
	var gone: Color = Color(1, 0.8, 0.4, 0.0)
	for side: float in [-1.0, 1.0]: # وسط پرنور، کناره‌ها محو
		var root: Vector2 = Vector2(center_x, mouth)
		var corner: Vector2 = Vector2(center_x + side * spread, up)
		draw_polygon(PackedVector2Array([root, Vector2(center_x + side * box.size.x * 0.5, mouth), corner]), PackedColorArray([hot, Color(hot, 0.0), gone]))
		draw_polygon(PackedVector2Array([root, corner, Vector2(center_x, up)]), PackedColorArray([hot, gone, gone]))
	var body: PackedVector2Array = edge.duplicate()
	body.append_array([Vector2(1, 1), Vector2(0, 1)])
	_draw_piece(body, box, Transform2D.IDENTITY, Color.WHITE)
	# نوار بالا کنده می‌شود، می‌چرخد و محو می‌شود
	var strip: PackedVector2Array = edge.duplicate()
	strip.append_array([Vector2(1, 0), Vector2(0, 0)])
	var pivot: Vector2 = Vector2(box.end.x, mouth)
	var fly: Transform2D = Transform2D(0.0, pivot + Vector2(box.size.x * 0.3, -box.size.y * 0.34) * open) * Transform2D(open * 1.1, Vector2.ZERO) * Transform2D(0.0, -pivot)
	_draw_piece(strip, box, fly, Color(1, 1, 1, 1.0 - smoothstep(0.55, 1.0, open)))


func _draw_piece(uv: PackedVector2Array, box: Rect2, move: Transform2D, tint: Color) -> void:
	var points: PackedVector2Array = PackedVector2Array()
	for p: Vector2 in uv:
		points.append(move * (box.position + p * box.size))
	draw_colored_polygon(points, tint, uv, _closed)


func _draw_pouch(at: Vector2, dim: Color) -> void:
	# فشرده می‌شود، بعد با دهانه‌ی باز و پر از سکه بالا می‌پرد
	var zoom: float = 1.0 - 0.06 * charge if opening <= 0.0 else 0.94 + 0.06 * opening + 0.1 * sin(PI * clampf(opening, 0.0, 1.0))
	draw_texture_rect(_opened if opening > 0.12 else _closed, _fit(_closed, at, zoom), false, dim)
