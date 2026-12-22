class_name VersusSplash
extends Control
## آغاز نبرد: نوار لاجوردی «تو» از راست و نوار شنگرفی نام حریف از چپ می‌آیند، ستاره‌ی «در برابر»
## وسطشان می‌کوبد، کمی می‌مانند و بیرون می‌روند. لمس را رد نمی‌کند (روی تخته‌ی زنده می‌آید).

const FONT: Font = preload("res://assets/fonts/lalezar/Lalezar-Regular.ttf")
const LAPIS: Color = Color(0.12, 0.2, 0.6, 0.95)
const VERMILION: Color = Color(0.7, 0.16, 0.12, 0.95)
const GOLD: Color = Color(1.0, 0.8, 0.36)
const BAND_HEIGHT: float = 120.0
const IN_SECONDS: float = 0.3
const HOLD_SECONDS: float = 0.9
const OUT_SECONDS: float = 0.25
const STAR_RADIUS: float = 70.0
const MEDAL: float = 210.0

var _star_scale: float = 0.0
var _emblem: Control


static func play(host: Control, me: String, them: String, my_face: Control = null, their_face: Control = null) -> VersusSplash:
	var s: VersusSplash = VersusSplash.new()
	s.mouse_filter = Control.MOUSE_FILTER_IGNORE
	s.z_index = 80
	host.add_child(s)
	s.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	s._build(me, them, my_face, their_face)
	return s


func _build(me: String, them: String, my_face: Control = null, their_face: Control = null) -> void:
	var w: float = size.x
	var mid: float = size.y * 0.42
	var top: PanelContainer = _band(me, LAPIS, Vector2(w, mid - BAND_HEIGHT - STAR_RADIUS * 0.75))
	var bottom: PanelContainer = _band(them, VERMILION, Vector2(-w, mid + STAR_RADIUS * 0.75))
	_seat(top, my_face, 0.82)
	_seat(bottom, their_face, 0.18)
	_emblem = Control.new() # بعد از نوارها تا ستاره رویشان باشد
	_emblem.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_emblem)
	_emblem.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_emblem.draw.connect(_draw_emblem)
	Sfx.play("match_found") # ضربه‌ی صدا ۰٫۶ ثانیه بعد است، هم‌زمان با کوبیدن ستاره
	var t: Tween = create_tween()
	t.tween_property(top, "position:x", 0.0, IN_SECONDS).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	t.parallel().tween_property(bottom, "position:x", 0.0, IN_SECONDS).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	t.tween_method(_set_star, 0.0, 1.0, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_callback(func() -> void:
		Haptics.buzz(30)
		Juice.shake(top)
		Juice.shake(bottom))
	t.tween_interval(HOLD_SECONDS)
	t.tween_property(top, "position:x", -w, OUT_SECONDS).set_ease(Tween.EASE_IN)
	t.parallel().tween_property(bottom, "position:x", w, OUT_SECONDS).set_ease(Tween.EASE_IN)
	t.parallel().tween_method(_set_star, 1.0, 0.0, OUT_SECONDS)
	t.tween_callback(queue_free)


## چهره‌ی بزرگ روی نوار: من سمت راست، حریف سمت چپ؛ از نوار بیرون می‌زند و با آن می‌آید و می‌رود.
func _seat(band: Control, face: Control, x: float) -> void:
	if face == null:
		return
	var holder: Control = Control.new() # بیرون از چیدمان PanelContainer
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.layout_direction = Control.LAYOUT_DIRECTION_LTR # وگرنه جای چهره در چیدمان راست‌به‌چپ آینه می‌شود
	band.add_child(holder)
	holder.add_child(face)
	face.position = Vector2(size.x * x, BAND_HEIGHT * 0.5) - Vector2(MEDAL, MEDAL) * 0.5


func _band(text: String, color: Color, at: Vector2) -> PanelContainer:
	var band: PanelContainer = PanelContainer.new()
	band.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = color
	style.skew = Vector2(0.25, 0)
	style.border_width_top = 4
	style.border_width_bottom = 4
	style.border_color = GOLD
	style.shadow_color = Color(color, 0.5)
	style.shadow_size = 16
	band.add_theme_stylebox_override("panel", style)
	var label: Label = Label.new()
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_override("font", FONT)
	label.add_theme_font_size_override("font_size", 60)
	label.add_theme_color_override("font_outline_color", Color(0.04, 0.03, 0.1))
	label.add_theme_constant_override("outline_size", 10)
	band.add_child(label)
	add_child(band)
	band.custom_minimum_size = Vector2(size.x, BAND_HEIGHT)
	band.size = band.custom_minimum_size
	band.position = at
	return band


func _set_star(v: float) -> void:
	_star_scale = v
	_emblem.queue_redraw()


func _draw_emblem() -> void:
	if _star_scale <= 0.02: # ستاره‌ی خیلی ریز مثلث‌بندی نمی‌شود
		return
	var c: Vector2 = Vector2(size.x / 2.0, size.y * 0.42)
	var r: float = STAR_RADIUS * _star_scale
	_emblem.draw_colored_polygon(_star(c, r * 1.12), Color(0.08, 0.05, 0.12))
	_emblem.draw_colored_polygon(_star(c, r), GOLD)
	_emblem.draw_colored_polygon(_star(c, r * 0.78), Color(0.14, 0.1, 0.3))
	var text: String = tr("VS_LABEL")
	var fs: int = int(34 * _star_scale)
	if fs > 4:
		var tw: float = FONT.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		_emblem.draw_string(FONT, c + Vector2(-tw / 2.0, fs * 0.35), text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, GOLD)


static func _star(c: Vector2, r: float) -> PackedVector2Array:
	var pts: PackedVector2Array = PackedVector2Array()
	for i: int in 16:
		var a: float = PI / 8.0 * i - PI / 2.0
		pts.append(c + Vector2(cos(a), sin(a)) * (r if i % 2 == 0 else r * 0.72))
	return pts
