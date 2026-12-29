class_name LocationColumn
extends PanelContainer
## ستون یک سنگر: کارت‌های حریف (بالا)، کاشی طاق‌دار سنگر با نام و دو لوزی قدرت، کارت‌های بازیکن (پایین).

## شناسه‌ی سنگر در data/locations؛ نامش را Board از ContentDb می‌گذارد.
@export var location_id: String = ""

## کاشی سنگر رو‌شده لمس شد (برای نمای بزرگ قانون).
signal tile_tapped(shown_id: String, name_fa: String)

@onready var opponent_side: LocationSide = %OpponentSide
@onready var player_side: LocationSide = %PlayerSide
@onready var opponent_power: Label = %OpponentPower
@onready var player_power: Label = %PlayerPower
@onready var _name_label: Label = %NameLabel
@onready var _tile_art: ColorRect = %TileArt


const POWER_POP: float = 1.45
const POWER_UP_TINT: Color = Color(0.6, 1.0, 0.9)
const POWER_DOWN_TINT: Color = Color(1.0, 0.5, 0.45)
const FLIP_HALF: float = 0.14
const PREVIEW_COLOR: Color = Color(1.0, 0.86, 0.45)
## وقتی کارتی کشیده می‌شود، لاین‌هایی که می‌پذیرند قاب طلایی تپنده می‌گیرند.
const DROP_GLOW: Color = Color(1.0, 0.82, 0.4)
## رو شدن سنگر کمی بعد از نوار «نوبت N» می‌آید تا دو لحظه روی هم نیفتند.
const REVEAL_DELAY: float = 0.5
const WIN_GLOW: Color = Color(1.0, 0.8, 0.35)
const LOSS_GLOW: Color = Color(1.0, 0.3, 0.25)
const VERDICT_RADIUS: int = 40
const VERDICT_PAD: float = 4.0
## نقاشی سنگر رو‌شده، کم‌رنگ پشت کارت‌های ستون (فقط سنگرهایی که تصویر دارند).
const BACKDROP_ALPHA: float = 0.3
const BACKDROP_FADE: float = 0.9
const RUG_SHADER: Shader = preload("res://assets/shaders/lane_rug.gdshader")
const RUG_ALPHA: float = 0.62
const BACKDROP_SHADER: Shader = preload("res://assets/shaders/lane_backdrop.gdshader")
## سنگر رو‌شده: نام بالاتر می‌رود و قانونش (مثل «کارت‌های اسطوره اینجا +۲») زیرش روی کاشی می‌نشیند.
const NAME_TOP_HIDDEN: Vector2 = Vector2(58.0, 104.0)
const NAME_TOP_RULE: Vector2 = Vector2(20.0, 54.0)
const RULE_BOX: Rect2 = Rect2(6.0, 54.0, 196.0, 62.0)
const RULE_FONT: int = 22
## روی صفحه‌ی بلند کاشی تا این اندازه بلندتر می‌شود و خط قانون درشت‌تر.
const TILE_EXTRA_MAX: float = 60.0
const RULE_FONT_TALL: int = 27
const RULE_LINE_SPACING: int = -8
const RULE_COLOR: Color = Color(1.0, 0.97, 0.9)

var _mine: int = 0
var _theirs: int = 0
var _drop_hint: bool = false
var _hint_tween: Tween
var _backdrop: ColorRect
## فرش میدان بازیکن (Looks)؛ null = ساده.
var _rug: ColorRect
var _rule_label: Label
var _tile_extra: float = 0.0


func _ready() -> void:
	_tile_art.material = LocationLook.tile_material("")
	var tile: Control = _tile_art.get_parent() as Control
	tile.mouse_filter = Control.MOUSE_FILTER_STOP
	tile.gui_input.connect(_on_tile_input)
	_add_backdrop()
	opponent_side.power_changed.connect(_show_power.bind(opponent_power, -1, false))
	player_side.power_changed.connect(_show_power.bind(player_power, -1, false))
	_show_power(0, opponent_power)
	_show_power(0, player_power)


## نام سنگر؛ shown_id شناسه‌ی سنگر رو‌شده است (خالی = پنهان) و منظره‌ی کاشی را عوض می‌کند.
func set_location_name(name_fa: String, shown_id: String = "") -> void:
	_show_rule(LocationLook.tile_text(shown_id))
	if _tile_art.get_meta("shown_id", "") == shown_id:
		_name_label.text = name_fa
		return
	_tile_art.set_meta("shown_id", shown_id)
	var revealed: ShaderMaterial = LocationLook.tile_material(shown_id, _tile_size())
	if shown_id.is_empty():
		_name_label.text = name_fa
		_set_tile_material(revealed)
		return
	_play_reveal(revealed, name_fa)
	_show_backdrop(LocationLook.art_for(shown_id, ""))


## کاشی تازه (رو شدن سنگر) برتری فعلی را از دست ندهد؛ وگرنه لوزی برنده تا نوبت بعد خاکستری می‌ماند.
func _set_tile_material(mat: ShaderMaterial) -> void:
	mat.set_shader_parameter("lead", signf(_mine - _theirs))
	_tile_art.material = mat


## متن قانون زیر نام؛ بی‌متن (سنگر پنهان) نام به وسط کاشی برمی‌گردد.
func _show_rule(text: String) -> void:
	if _rule_label == null:
		_rule_label = Label.new()
		_rule_label.name = "RuleLabel"
		_rule_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_rule_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_rule_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_rule_label.vertical_alignment = VERTICAL_ALIGNMENT_TOP
		_rule_label.add_theme_font_size_override("font_size", RULE_FONT)
		_rule_label.add_theme_color_override("font_color", RULE_COLOR)
		_rule_label.add_theme_color_override("font_outline_color", Color(0.04, 0.02, 0.08))
		_rule_label.add_theme_constant_override("outline_size", 6)
		_rule_label.add_theme_constant_override("line_spacing", RULE_LINE_SPACING)
		_name_label.add_sibling(_rule_label)
		_fit_rule()
	_rule_label.text = text
	_rule_label.visible = not text.is_empty()
	var span: Vector2 = NAME_TOP_HIDDEN if text.is_empty() else NAME_TOP_RULE
	_name_label.offset_top = span.x
	_name_label.offset_bottom = span.y


func _tile_size() -> Vector2:
	return LocationLook.TILE_SIZE + Vector2(0.0, _tile_extra)


func _fit_rule() -> void:
	if _rule_label == null:
		return
	_rule_label.add_theme_font_size_override("font_size", roundi(lerpf(RULE_FONT, RULE_FONT_TALL, _tile_extra / TILE_EXTRA_MAX)))
	# هر چهار لبه با هم؛ position پیش از اندازه در چیدمان راست‌به‌چپ متن را از لبه‌ی کاشی بیرون می‌برد.
	_rule_label.offset_left = RULE_BOX.position.x
	_rule_label.offset_top = RULE_BOX.position.y
	_rule_label.offset_right = RULE_BOX.end.x
	_rule_label.offset_bottom = RULE_BOX.end.y + _tile_extra


## جای خالی صفحه‌ی بلند به کاشی می‌رسد: extra پیکسل بلندتر، لوزی پایین و قانون هم با آن.
func set_tile_extra(extra: float) -> void:
	extra = clampf(extra, 0.0, TILE_EXTRA_MAX)
	if is_equal_approx(extra, _tile_extra):
		return
	var delta: float = extra - _tile_extra
	_tile_extra = extra
	(_tile_art.get_parent() as Control).custom_minimum_size.y += delta
	_tile_art.offset_bottom += delta
	player_power.offset_top += delta
	player_power.offset_bottom += delta
	_fit_rule()
	var fresh: ShaderMaterial = LocationLook.tile_material(_tile_art.get_meta("shown_id", ""), _tile_size())
	_set_tile_material(fresh)


func _on_tile_input(event: InputEvent) -> void:
	var button: InputEventMouseButton = event as InputEventMouseButton
	var shown_id: String = _tile_art.get_meta("shown_id", "")
	if button != null and button.button_index == MOUSE_BUTTON_LEFT and not button.pressed and not shown_id.is_empty() and _name_label.visible:
		tile_tapped.emit(shown_id, _name_label.text)


func _add_backdrop() -> void:
	_backdrop = ColorRect.new()
	_backdrop.name = "Backdrop"
	_backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var mat: ShaderMaterial = ShaderMaterial.new()
	mat.shader = BACKDROP_SHADER
	_backdrop.material = mat
	_backdrop.modulate.a = 0.0
	add_child(_backdrop)
	move_child(_backdrop, 0)
	_add_rug(LookArt.texture(LookArt.worn("board")))


func _add_rug(art: Texture2D) -> void:
	if art == null:
		return
	_rug = ColorRect.new()
	_rug.name = "Rug"
	_rug.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var mat: ShaderMaterial = ShaderMaterial.new()
	mat.shader = RUG_SHADER
	mat.set_shader_parameter("art", art)
	_rug.material = mat
	_rug.modulate.a = RUG_ALPHA
	add_child(_rug)
	move_child(_rug, 0)


## پس‌زمینه‌ی ستون پس از رو شدن سنگر آرام پیدا می‌شود؛ سنگر بی‌تصویر چیزی نشان نمی‌دهد.
func _show_backdrop(art: Texture2D) -> void:
	if art == null:
		return
	var mat: ShaderMaterial = _backdrop.material as ShaderMaterial
	mat.set_shader_parameter("art", art)
	mat.set_shader_parameter("art_rect", CardLook.cover_rect(art.get_size(), _backdrop.size))
	_backdrop.create_tween().tween_property(_backdrop, "modulate:a", BACKDROP_ALPHA, BACKDROP_FADE).set_delay(REVEAL_DELAY + FLIP_HALF * 2.0)


## لحظه‌ی رو شدن سنگر: کاشی پنهان («؟») سر جایش می‌ماند، بعد مثل کارت برمی‌گردد و روی دیگرش را نشان می‌دهد،
## می‌کوبد و نور و جرقه می‌پاشد.
func _play_reveal(revealed: ShaderMaterial, name_fa: String) -> void:
	var tile: Control = _tile_art.get_parent() as Control
	tile.pivot_offset = tile.size * 0.5
	_name_label.text = name_fa # متن همین حالا درست است؛ فقط تا لحظه‌ی برگشتن دیده نمی‌شود
	_name_label.visible = false
	var rule_shown: bool = _rule_label != null and _rule_label.visible
	if _rule_label != null:
		_rule_label.visible = false # قانون هم با برگشتن کاشی پیدا می‌شود
	var tween: Tween = create_tween()
	tween.tween_interval(REVEAL_DELAY)
	tween.tween_property(tile, "scale", Vector2(0.0, 1.15), FLIP_HALF).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	tween.tween_callback(func() -> void:
		_set_tile_material(revealed)
		_name_label.visible = true
		if _rule_label != null:
			_rule_label.visible = rule_shown)
	tween.tween_property(tile, "scale", Vector2(1.12, 1.12), 0.22).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tween.tween_callback(_reveal_impact.bind(tile))
	tween.parallel().tween_method(_set_flash, 1.0, 0.0, 0.7)
	tween.tween_property(tile, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _reveal_impact(tile: Control) -> void:
	Sfx.play("card_slam")
	Juice.burst(self, tile, DROP_GLOW)
	Haptics.buzz(20)


func _set_flash(value: float) -> void:
	(_tile_art.material as ShaderMaterial).set_shader_parameter("flash", value)


## روشن کردن یا خاموش کردن نشانه‌ی «اینجا می‌شود گذاشت».
func set_drop_hint(on: bool) -> void:
	if on == _drop_hint:
		return
	_drop_hint = on
	if _hint_tween != null:
		_hint_tween.kill()
	player_side.set_slot_glow(on)
	if not on:
		remove_theme_stylebox_override("panel")
		self_modulate = Color.WHITE
		return
	var style: StyleBox = get_theme_stylebox("panel").duplicate()
	if style is StyleBoxFlat:
		var flat: StyleBoxFlat = style as StyleBoxFlat
		flat.border_color = DROP_GLOW
		flat.set_border_width_all(3)
		flat.shadow_color = Color(DROP_GLOW, 0.4)
		flat.shadow_size = 16
		flat.bg_color = Color(DROP_GLOW.darkened(0.7), 0.3)
	add_theme_stylebox_override("panel", style)
	_hint_tween = create_tween().set_loops()
	_hint_tween.tween_property(self, "self_modulate", Color(1.25, 1.2, 1.0), 0.4).set_trans(Tween.TRANS_SINE)
	_hint_tween.tween_property(self, "self_modulate", Color.WHITE, 0.4).set_trans(Tween.TRANS_SINE)


## مجموع قدرت از موتور (با پیوند دوره و کارت‌های پنهان)؛ جایگزین جمع ساده‌ی کارت‌ها.
func show_totals(mine: int, theirs: int) -> void:
	_mine = mine
	_theirs = theirs
	_show_power(mine, player_power)
	_show_power(theirs, opponent_power)
	(_tile_art.material as ShaderMaterial).set_shader_parameter("lead", signf(mine - theirs))


## آخرین مجموع‌های موتور را دوباره نشان می‌دهد.
func restore_totals() -> void:
	show_totals(_mine, _theirs)


## پیش‌نمایش پس از کارت‌های در انتظار: عدد تازه به رنگ طلایی؛ فقط وقتی عدد فرق کند.
func show_preview(mine: int, theirs: int) -> void:
	_show_power(mine, player_power, _mine)
	_show_power(theirs, opponent_power, _theirs)


## pop = false برای جمع خام کارت‌ها (سیگنال سمت): نه می‌پرد نه عدد پایه‌ی پرش را عوض می‌کند.
func _show_power(total: int, label: Label, now: int = -1, pop: bool = true) -> void:
	var before: int = int(label.get_meta("shown", total))
	if pop:
		label.set_meta("shown", total)
	label.text = Fa.digits(total)
	var preview: bool = now >= 0 and now != total
	label.add_theme_color_override("font_color", PREVIEW_COLOR if preview else Color.WHITE)
	if pop and total != before and is_inside_tree():
		_pop_power(label, total > before)


## عدد قدرت سنگر وقتی عوض می‌شود می‌پرد: بالا رفتن درشت و فیروزه‌ای، پایین آمدن کوچک و سرخ.
func _pop_power(label: Label, up: bool) -> void:
	label.pivot_offset = label.size / 2.0
	label.scale = Vector2.ONE * (POWER_POP if up else 0.8)
	label.modulate = POWER_UP_TINT if up else POWER_DOWN_TINT
	var t: Tween = label.create_tween().set_parallel()
	t.tween_property(label, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_property(label, "modulate", Color.WHITE, 0.45)


## پایان مسابقه: نیمه‌ی برنده‌ی این سنگر (پایین = ما، بالا = حریف) طلایی یا سرخ روشن می‌شود و کاشی می‌کوبد.
func show_verdict(step: int = 0) -> int:
	if _mine == _theirs:
		return 0
	var won: bool = _mine > _theirs
	Sfx.play("verdict_win" if won else "verdict_lose", step)
	var side: Control = player_side if won else opponent_side
	var color: Color = WIN_GLOW if won else LOSS_GLOW
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = Color(color, 0.08)
	style.border_color = color
	style.set_border_width_all(4)
	style.set_corner_radius_all(VERDICT_RADIUS)
	style.shadow_color = Color(color, 0.5)
	style.shadow_size = 18
	var glow: Panel = Panel.new()
	glow.top_level = true
	glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	glow.add_theme_stylebox_override("panel", style)
	glow.modulate.a = 0.0
	add_child(glow)
	glow.global_position = side.global_position - Vector2(VERDICT_PAD, VERDICT_PAD)
	glow.size = side.size + Vector2(VERDICT_PAD, VERDICT_PAD) * 2.0
	var tile: Control = _tile_art.get_parent() as Control
	tile.pivot_offset = tile.size * 0.5
	var tween: Tween = create_tween()
	tween.tween_property(glow, "modulate:a", 1.0, 0.18)
	tween.parallel().tween_property(tile, "scale", Vector2(1.12, 1.12), 0.18).set_trans(Tween.TRANS_CUBIC)
	tween.tween_property(glow, "modulate:a", 0.7, 0.5)
	tween.parallel().tween_property(tile, "scale", Vector2.ONE, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	Juice.burst(self, tile, color)
	Haptics.buzz(12)
	return 1 if won else 0
