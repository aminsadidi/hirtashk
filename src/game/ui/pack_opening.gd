class_name PackOpening
extends Control
## باز کردن بسته با دست خود بازیکن: سه لمس بالای بسته را پاره می‌کند و بعد هر لمس یک کارت بیرون می‌آورد.
## کارت پشت‌رو از دهانه بالا می‌آید، نور کمیابی‌اش لو می‌رود، برمی‌گردد و با لمس بعدی به ردیف بالا می‌رود.
## جایزه پیش از این نمایش ذخیره شده است؛ skip() در هر لحظه بی‌خطر است.

## همه‌ی کارت‌ها دیده شدند یا بازیکن رد کرد.
signal finished

enum Stage { IDLE, TEAR, CARDS }

const BOARD_CARD: PackedScene = preload("res://scenes/board/board_card.tscn")
const CARD_THEME: Theme = preload("res://assets/theme/board_theme.tres")
const TITLE_FONT: FontFile = preload("res://assets/fonts/lalezar/Lalezar-Regular.ttf")
const TEARS: int = 3
const RARITY_ORDER: Array[String] = ["common", "rare", "epic", "legendary"]
const RARITY_FX: Array[Color] = [Color(0.95, 0.72, 0.55), Color(0.55, 0.82, 1.0), Color(0.78, 0.52, 1.0), Color(1.0, 0.72, 0.25)]
const CARD: Vector2 = Vector2(100, 140)
const GOLD: Color = Color(1.0, 0.8, 0.36)
const TEAL: Color = Color(0.4, 0.9, 0.8)
const INK: Color = Color(0.05, 0.04, 0.13)
## مکث پیش از برگشتن کارت به ترتیب کمیابی: افسانه‌ای نفس را حبس می‌کند.
const HANG: Array[float] = [0.04, 0.12, 0.45, 1.0]
## لمس وسط حرکت، نمایش را تندتر می‌کند ولی چیزی را جا نمی‌اندازد.
## صفحه‌ی اصلی پشت نمایش تقریباً گم می‌شود.
const VEIL: float = 0.7
const HURRY: float = 3.0
## جاهای صفحه، کسری از بلندی.
const TRAY_Y: float = 0.135
const CARD_Y: float = 0.42
const PACK_Y: float = 0.45
const DOCK_Y: float = 0.9
const DOCK_SCALE: float = 0.82

## تیرگی پشت نمایش؛ جایی که خودش پرده‌ی تیره ندارد بیشتر می‌خواهد.
var backdrop: float = VEIL
var stage: Stage = Stage.IDLE
var tears: int = 0
## چند کارت تا حالا بیرون آمده است.
var shown: int = 0
var busy: bool = false

var _cards: Array = []
var _db: ContentDb
var _color: Color = GOLD
var _best: int = 0
var _pack: RewardArt
var _glow: Glow
var _dark: ColorRect
var _table: Control
var _hint: Label
var _left: Label
var _rarity: Label
var _skip: Button
var _current: Control
var _done_cards: Array[Control] = []
var _tween: Tween


## نور پشت کارت و بسته: هاله و پرتوهای چرخان به رنگ دلخواه.
class Glow extends Control:
	const RAYS: int = 16
	var color: Color = Color.WHITE
	var power: float = 0.0
	var at: Vector2 = Vector2.ZERO

	func _process(_delta: float) -> void:
		if is_visible_in_tree():
			queue_redraw()

	func _draw() -> void:
		if power <= 0.01:
			return
		var time: float = Time.get_ticks_msec() / 1000.0
		var reach: float = size.x * (0.5 + 0.3 * power)
		draw_texture_rect(RewardArt._halo(), Rect2(at - Vector2(reach, reach), Vector2(reach, reach) * 2.0), false, Color(color, minf(0.8 * power, 0.95)))
		for i: int in RAYS:
			var a: float = TAU * i / RAYS + time * (0.1 + 0.12 * power)
			var pulse: float = 0.5 + 0.5 * sin(time * 1.7 + i * 2.4)
			var half: float = 0.035 + 0.04 * pulse
			var tip: float = reach * (0.8 + 0.55 * pulse)
			draw_polygon(PackedVector2Array([at, at + Vector2.from_angle(a - half) * tip, at + Vector2.from_angle(a + half) * tip]),
				PackedColorArray([Color(color.lightened(0.3), 0.5 * minf(power, 1.2)), Color(color, 0.0), Color(color, 0.0)]))


func _init() -> void:
	layout_direction = Control.LAYOUT_DIRECTION_LTR
	name = "PackOpening"
	visible = false


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_dark = ColorRect.new()
	_dark.color = Color(0.02, 0.015, 0.07, 0.0)
	_dark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_dark)
	_dark.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_glow = Glow.new()
	_glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_glow)
	_glow.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_table = Control.new()
	_table.layout_direction = Control.LAYOUT_DIRECTION_LTR
	_table.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_table)
	_table.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_pack = RewardArt.make(Vector2(420, 584))
	_pack.name = "Pack"
	_pack.bare = true
	_pack.z_index = 1
	add_child(_pack)
	_rarity = _text(54, GOLD)
	_left = _text(30, Color(0.9, 0.9, 1.0))
	_left.name = "PackLeft"
	_hint = _text(36, Color.WHITE)
	_hint.name = "PackHint"
	_skip = Button.new()
	_skip.name = "PackSkip"
	_skip.text = "PACK_SKIP"
	_skip.flat = true
	_skip.z_index = 4
	_skip.add_theme_font_size_override("font_size", 26)
	_skip.pressed.connect(skip)
	add_child(_skip)


## cards: مثل last_rewards["cards"]، به همان ترتیبی که باید بیرون بیایند.
func open(type: String, cards: Array, db: ContentDb) -> void:
	_cards = cards
	_db = db
	_color = RewardArt.color_of(type).lerp(GOLD, 0.35)
	_best = 0
	for c: Dictionary in cards:
		_best = maxi(_best, _rank(c))
	tears = 0
	shown = 0
	busy = false
	stage = Stage.TEAR
	_current = null
	_done_cards.clear()
	for child: Node in _table.get_children():
		child.queue_free()
	_kill()
	show()
	_dark.color.a = backdrop
	_pack.show_reward(type, "ready")
	_pack.tear = 0.0
	_pack.opening = 0.0
	_pack.charge = 0.0
	_pack.modulate.a = 1.0
	_pack.rotation = 0.0
	var tall: float = minf(size.y * 0.37, 620.0)
	_pack.size = Vector2(tall * 0.72, tall)
	_pack.pivot_offset = _pack.size / 2.0
	_pack.position = _spot(PACK_Y) - _pack.pivot_offset
	_glow.color = _color
	_glow.at = _spot(PACK_Y)
	_glow.power = 0.0
	_rarity.visible = false
	_left.visible = false
	_skip.visible = false
	_place_text(_hint, 0.72)
	_say("PACK_TEAR_1")
	# بسته از پایین می‌پرد وسط صفحه
	busy = true
	_tween = create_tween()
	_pack.scale = Vector2.ONE * 0.4
	_tween.tween_property(_pack, "scale", Vector2.ONE, 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_tween.parallel().tween_property(_glow, "power", 0.45, 0.4)
	_tween.tween_callback(_free)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		accept_event()
		tap()


func tap() -> void:
	if stage == Stage.IDLE:
		return
	if busy:
		if _tween != null and _tween.is_valid():
			_tween.set_speed_scale(HURRY)
		return
	if stage == Stage.TEAR:
		_tear()
	elif shown < _cards.size():
		_next_card()
	else:
		_end()


## همه را یک‌جا نشان بده.
func skip() -> void:
	if stage != Stage.IDLE:
		_end()


func _end() -> void:
	_kill()
	stage = Stage.IDLE
	busy = false
	hide()
	finished.emit()


# ───────────────────────── پاره کردن ─────────────────────────

func _tear() -> void:
	tears += 1
	busy = true
	_kill()
	_tween = create_tween()
	var last: bool = tears == TEARS
	Haptics.buzz(18 + 10 * tears)
	Sfx.play("chest_open" if last else "pack_tear", -1 if last else tears - 1)
	_tween.tween_property(_pack, "tear", float(tears) / TEARS, 0.12 if last else 0.2).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	# بسته زیر دست کشیده می‌شود
	_tween.parallel().tween_property(_pack, "scale", Vector2(1.0 + 0.03 * tears, 1.0 - 0.02 * tears), 0.08)
	_tween.parallel().tween_property(_pack, "rotation", deg_to_rad(-2.5 if tears % 2 == 1 else 2.5), 0.08)
	if not last:
		if tears == TEARS - 1 and _best >= 2: # نور بسته پیش از باز شدن لو می‌دهد که کارت خوبی داخلش است
			_tween.parallel().tween_property(_glow, "color", RARITY_FX[_best], 0.3)
		_tween.parallel().tween_property(_glow, "power", 0.45 + 0.25 * tears + (0.2 if tears == 2 and _best >= 2 else 0.0), 0.3)
		_tween.parallel().tween_callback(_spark_tear).set_delay(0.08)
		_tween.tween_property(_pack, "scale", Vector2.ONE, 0.28).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
		_tween.parallel().tween_property(_pack, "rotation", 0.0, 0.28).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
		_tween.parallel().tween_property(_pack, "charge", 0.3 * tears, 0.2)
		_tween.tween_callback(_free)
		_say("PACK_TEAR_%d" % (tears + 1))
		return
	_hint.visible = false
	_tween.tween_callback(_burst_open)
	_tween.tween_property(_pack, "opening", 1.0, 0.55).set_ease(Tween.EASE_OUT)
	_tween.parallel().tween_property(_pack, "scale", Vector2.ONE * 1.08, 0.12).set_ease(Tween.EASE_OUT)
	_tween.parallel().tween_property(_glow, "power", 1.5, 0.12)
	_tween.parallel().tween_property(_pack, "rotation", 0.0, 0.2)
	# بسته پایین می‌نشیند تا جا برای کارت‌ها باز شود
	_tween.tween_property(_pack, "position", _spot(DOCK_Y) - _pack.pivot_offset, 0.4).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	_tween.parallel().tween_property(_pack, "scale", Vector2.ONE * DOCK_SCALE, 0.4).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	_tween.parallel().tween_property(_glow, "power", 0.35, 0.4)
	_tween.parallel().tween_property(_glow, "color", _color, 0.4)
	_tween.parallel().tween_method(func(v: float) -> void: _glow.at = _spot(v), PACK_Y, DOCK_Y - 0.1, 0.4)
	_tween.tween_callback(func() -> void:
		stage = Stage.CARDS
		_place_text(_hint, 0.69)
		_skip.visible = true
		_skip.reset_size()
		_skip.position = Vector2(size.x - _skip.size.x - 20.0, size.y * 0.02)
		_say("PACK_FIRST")
		_count()
		_free())


func _spark_tear() -> void:
	var mark: Control = _mark(_pack.get_transform() * _pack.tear_point(), 30.0)
	Juice.burst(self, mark, _color)


func _burst_open() -> void:
	var mark: Control = _mark(_pack.get_transform() * Vector2(_pack.size.x * 0.5, _pack.size.y * RewardArt.TEAR_AT), _pack.size.x * 0.4)
	Juice.flash_screen(self, _color.lightened(0.5), 0.26)
	Juice.burst(self, mark, _color)
	Juice.burst(self, mark, Color.WHITE)
	Juice.shockwave(self, mark, _color)
	Juice.shake(self, 1.3)
	Haptics.buzz(60)


## گره‌ی نامرئی کوتاه‌عمر تا جلوه‌ها از نقطه‌ای بیرون بزنند.
func _mark(at: Vector2, extent: float) -> Control:
	var mark: Control = Control.new()
	mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(mark)
	mark.size = Vector2(extent, 20.0) * 2.0
	mark.position = at - mark.size / 2.0
	get_tree().create_timer(1.0).timeout.connect(mark.queue_free)
	return mark


# ───────────────────────── کارت‌ها ─────────────────────────

func _next_card() -> void:
	busy = true
	_kill()
	var info: Dictionary = _cards[shown]
	var rank: int = _rank(info)
	var color: Color = RARITY_FX[rank]
	_tween = create_tween()
	_hint.visible = false
	_rarity.visible = false
	if _current != null:
		_to_tray(_current, shown - 1)
	shown += 1
	_count()
	var holder: Control = _make_card(info)
	_current = holder
	var big: float = minf(3.5, size.y * 0.31 / CARD.y)
	var inside: float = _pack.size.x * DOCK_SCALE * 0.74 / CARD.x
	var mouth: float = size.y * DOCK_Y - _pack.size.y * DOCK_SCALE * (0.5 - RewardArt.TEAR_AT)
	holder.scale = Vector2.ONE * inside
	holder.position = Vector2(size.x * 0.5, mouth + CARD.y * inside * 0.52) - CARD / 2.0
	Sfx.play("card_move")
	Haptics.buzz(12)
	# از دهانه بیرون می‌لغزد (پشت تنه‌ی بسته)، بعد جلو می‌آید و بزرگ می‌شود
	_tween.tween_property(holder, "position:y", mouth - CARD.y * inside * 0.55 - CARD.y / 2.0, 0.32).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_tween.parallel().tween_property(_pack, "scale", Vector2(DOCK_SCALE * 1.05, DOCK_SCALE * 0.94), 0.1)
	_tween.parallel().tween_property(_pack, "scale", Vector2.ONE * DOCK_SCALE, 0.2).set_delay(0.12)
	_tween.tween_callback(func() -> void: holder.z_index = 2)
	_tween.tween_property(holder, "position", _spot(CARD_Y) - CARD / 2.0, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_tween.parallel().tween_property(holder, "scale", Vector2.ONE * big, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_tween.parallel().tween_method(func(v: float) -> void: _glow.at = _spot(v), DOCK_Y - 0.1, CARD_Y, 0.3)
	_tween.parallel().tween_property(_glow, "color", color, 0.3)
	_tween.parallel().tween_property(_glow, "power", 0.3 + 0.12 * rank, 0.3)
	_tween.parallel().tween_property(_dark, "color:a", 1.0 if rank == 3 else backdrop, 0.3)
	if rank >= 2: # نفس‌گیر: کارت می‌لرزد و نور بالا می‌گیرد
		_tween.tween_callback(func() -> void:
			Sfx.play("chest_shake", rank - 1)
			Haptics.buzz(20 + 10 * rank))
		_tween.tween_method(func(v: float) -> void:
			holder.rotation = sin(v * 46.0) * 0.05 * v
			holder.scale = Vector2.ONE * big * (1.0 + 0.06 * v), 0.0, 1.0, HANG[rank])
		_tween.parallel().tween_property(_glow, "power", 0.9 + 0.2 * rank, HANG[rank]).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	else:
		_tween.tween_interval(HANG[rank])
	_tween.tween_property(holder, "scale", Vector2(0.0, big * 1.06), 0.09).set_ease(Tween.EASE_IN)
	_tween.tween_callback(_flip.bind(holder, info, rank))
	_tween.tween_property(holder, "scale", Vector2.ONE * big, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_tween.parallel().tween_property(_glow, "power", [0.4, 0.55, 0.9, 1.3][rank], 0.3)
	_tween.tween_callback(func() -> void:
		_say("PACK_ALL" if shown == _cards.size() else "PACK_LAST_ONE" if shown == _cards.size() - 1 else "PACK_NEXT")
		_free())


func _flip(holder: Control, info: Dictionary, rank: int) -> void:
	var card: BoardCard = holder.get_node("RewardCard")
	card.show_front = true
	holder.rotation = 0.0
	(holder.get_node("Tags") as Control).visible = true
	_rarity.text = tr("CARD_RARITY_" + RARITY_ORDER[rank].to_upper())
	_rarity.add_theme_color_override("font_color", RARITY_FX[rank].lightened(0.2))
	_rarity.visible = true
	_place_text(_rarity, 0.612)
	_rarity.scale = Vector2.ONE * 1.6
	_rarity.modulate.a = 0.0
	var pop: Tween = _rarity.create_tween().set_parallel()
	pop.tween_property(_rarity, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	pop.tween_property(_rarity, "modulate:a", 1.0, 0.12)
	Sfx.play("card_reveal" if rank < 2 else "reward" if rank == 2 else "legendary")
	Haptics.buzz(12 + 16 * rank)
	var mark: Control = _mark(_spot(CARD_Y), CARD.x * 1.4)
	Juice.burst(self, mark, RARITY_FX[rank])
	if rank >= 1 or bool(info["new"]):
		Juice.shockwave(self, mark, RARITY_FX[rank])
	if rank >= 2:
		Juice.flash_screen(self, RARITY_FX[rank], 0.12 * rank)
		Juice.shake(self, 0.6 * rank)
	if rank >= 3:
		Juice.burst(self, mark, Color.WHITE)
		Juice.burst(self, mark, GOLD)


## کارت دیده‌شده کوچک می‌شود و در ردیف بالا جای خودش می‌نشیند.
func _to_tray(holder: Control, index: int) -> void:
	var step: float = minf(118.0, (size.x - 60.0) / maxi(_cards.size(), 1))
	var x: float = size.x * 0.5 + (index - (_cards.size() - 1) / 2.0) * step
	(holder.get_node("Tags") as Control).visible = false
	holder.z_index = 0
	_done_cards.append(holder)
	var tween: Tween = holder.create_tween().set_parallel()
	tween.tween_property(holder, "position", Vector2(x, size.y * TRAY_Y) - CARD / 2.0, 0.32).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tween.tween_property(holder, "scale", Vector2.ONE * minf(1.05, step * 0.92 / CARD.x), 0.32).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


## نگه‌دارنده‌ی کارت (پشت‌رو) با برچسب ×تعداد و «جدید!» زیرش.
func _make_card(info: Dictionary) -> Control:
	var def: CardDef = _db.cards[info["id"]]
	var holder: Control = Control.new()
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.layout_direction = Control.LAYOUT_DIRECTION_LTR
	_table.add_child(holder)
	holder.size = CARD
	holder.pivot_offset = CARD / 2.0
	var card: BoardCard = BOARD_CARD.instantiate()
	card.name = "RewardCard"
	card.theme = CARD_THEME
	holder.add_child(card)
	card.card_info = {"id": def.id, "name_fa": def.name_fa, "cost": def.cost, "power": def.power, "text_fa": def.text_fa, "rarity": def.rarity, "def": def}
	card.show_info()
	card.can_be_interacted_with = false
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.size = CARD
	card.show_front = false
	var tags: HBoxContainer = HBoxContainer.new()
	tags.name = "Tags"
	tags.layout_direction = Control.LAYOUT_DIRECTION_LTR
	tags.alignment = BoxContainer.ALIGNMENT_CENTER
	tags.add_theme_constant_override("separation", 3)
	tags.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tags.visible = false
	tags.add_child(_tag("×" + Fa.digits(int(info["copies"])), GOLD))
	if bool(info["new"]):
		tags.add_child(_tag(tr("CHESTS_NEW"), TEAL))
	holder.add_child(tags)
	tags.position = Vector2(0, -20)
	tags.size = Vector2(CARD.x, 16)
	return holder


func _tag(text: String, color: Color) -> Control:
	var pill: PanelContainer = PanelContainer.new()
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = color
	style.set_corner_radius_all(6)
	style.corner_detail = 10
	style.content_margin_left = 5
	style.content_margin_right = 5
	pill.add_theme_stylebox_override("panel", style)
	pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var label: Label = Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", 10)
	label.add_theme_color_override("font_color", INK)
	pill.add_child(label)
	return pill


# ───────────────────────── کمکی ─────────────────────────

func _rank(info: Dictionary) -> int:
	return maxi(RARITY_ORDER.find((_db.cards[info["id"]] as CardDef).rarity), 0)


func _spot(y: float) -> Vector2:
	return Vector2(size.x * 0.5, size.y * y)


func _kill() -> void:
	if _tween != null and _tween.is_valid():
		_tween.kill()


func _free() -> void:
	busy = false


func _count() -> void:
	var left: int = _cards.size() - shown
	_left.visible = left > 0
	_left.text = tr("PACK_LEFT_FMT") % Fa.digits(left)
	_place_text(_left, 0.965)


## راهنمای لمس با تپش آرام.
func _say(key: String) -> void:
	_hint.text = tr(key)
	_hint.visible = true
	_hint.modulate.a = 1.0
	if _hint.has_meta("pulse"):
		(_hint.get_meta("pulse") as Tween).kill()
	if SettingsStore.light():
		return
	var pulse: Tween = _hint.create_tween().set_loops()
	pulse.tween_property(_hint, "modulate:a", 0.45, 0.6).set_trans(Tween.TRANS_SINE)
	pulse.tween_property(_hint, "modulate:a", 1.0, 0.6).set_trans(Tween.TRANS_SINE)
	_hint.set_meta("pulse", pulse)


func _text(font_size: int, color: Color) -> Label:
	var label: Label = Label.new()
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_override("font", TITLE_FONT)
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_outline_color", INK)
	label.add_theme_constant_override("outline_size", 12)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.z_index = 3
	add_child(label)
	return label


func _place_text(label: Label, y: float) -> void:
	label.size = Vector2(size.x, 80)
	label.pivot_offset = label.size / 2.0
	label.position = Vector2(0, size.y * y - 40.0)
