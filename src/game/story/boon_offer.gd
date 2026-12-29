class_name BoonOffer
extends Control
## دو کار با یک قاب: «توشه‌ی راه» (یکی از سه توشه را بردار) و «کوله‌پشتی» (توشه‌های برداشته و توضیح جان و منزل).

signal closed

const WIDTH: float = 640.0

var save: SaveData
var save_path: String = SaveStore.DEFAULT_PATH
var fallen: bool = false
var pack: bool = false
var rows: Array[BoonRow] = []
var take: Button
var _picked: String = ""


## fallen: همین حالا جان‌ها تمام شده و بازیکن در منزل‌گاه است.
static func offer(s: SaveData, path: String, after_fall: bool) -> BoonOffer:
	var o: BoonOffer = BoonOffer.new()
	o.save = s
	o.save_path = path
	o.fallen = after_fall
	return o


static func backpack(s: SaveData) -> BoonOffer:
	var o: BoonOffer = BoonOffer.new()
	o.save = s
	o.pack = true
	return o


func _ready() -> void:
	name = "BoonOffer"
	z_index = 20
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var dim: ColorRect = ColorRect.new()
	dim.color = Color(0.02, 0.025, 0.09, 0.95)
	add_child(dim)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var center: CenterContainer = CenterContainer.new()
	add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var box: VBoxContainer = VBoxContainer.new()
	box.custom_minimum_size = Vector2(WIDTH, 0)
	box.add_theme_constant_override("separation", 18)
	center.add_child(box)
	var head: Label = _label("JOURNEY_PACK_TITLE" if pack else ("JOURNEY_FALL_TITLE" if fallen else "JOURNEY_OFFER_TITLE"), 58, box)
	head.theme_type_variation = &"HeadingLabel"
	_label("JOURNEY_PACK_TEXT" if pack else ("JOURNEY_FALL_TEXT" if fallen else "JOURNEY_OFFER_TEXT"), 28, box)
	var line: Ornament = Ornament.new()
	line.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	box.add_child(line)
	var list: VBoxContainer = box
	var ids: Array = Journey.boons(save) if pack else Journey.offer(save)
	if pack and ids.size() > 4:
		var scroll: ScrollContainer = ScrollContainer.new()
		scroll.custom_minimum_size = Vector2(WIDTH, minf(get_viewport_rect().size.y - 560.0, ids.size() * 160.0))
		scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		box.add_child(scroll)
		list = VBoxContainer.new()
		list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		list.add_theme_constant_override("separation", 14)
		scroll.add_child(list)
	for id: Variant in ids:
		var row: BoonRow = BoonRow.make(str(id), pack)
		list.add_child(row)
		rows.append(row)
		if not pack:
			row.pressed.connect(_pick.bind(row))
	take = Button.new()
	take.text = "COMMON_BACK" if pack else "JOURNEY_TAKE"
	take.custom_minimum_size = Vector2(0, 100)
	take.disabled = not pack
	if not pack:
		take.theme_type_variation = &"PrimaryButton"
	UiMotion.add_press_bounce(take)
	take.pressed.connect(close if pack else _confirm)
	box.add_child(take)
	if not pack:
		SaveStore.save(save, save_path) # پیشنهاد همین می‌ماند، حتی اگر بازی بسته شود
	Sfx.play("reward")
	var items: Array[Control] = []
	items.assign(rows)
	UiMotion.play_intro(items)


func _label(key: String, font_size: int, box: Control) -> Label:
	var l: Label = Label.new()
	l.text = key
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_size_override("font_size", font_size)
	box.add_child(l)
	return l


func _pick(row: BoonRow) -> void:
	Sfx.play("tab")
	_picked = row.boon
	for r: BoonRow in rows:
		r.chosen = r == row
	take.disabled = false


func _confirm() -> void:
	if not Journey.take(save, _picked):
		return
	SaveStore.save(save, save_path)
	Sfx.play("select")
	take.disabled = true
	_leave()


## برگشت: کوله‌پشتی بسته می‌شود؛ پیشنهاد هم کنار می‌رود و دفعه‌ی بعد که نقشه باز شد دوباره می‌آید.
func close() -> void:
	Sfx.play("back")
	_leave()


func _leave() -> void:
	closed.emit()
	queue_free()
