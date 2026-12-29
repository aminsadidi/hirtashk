class_name WitnessScreen
extends SubScreen
## «رمز شاهد»: چهار نشان را به ترتیبی که در ویدیو دیده می‌شود بزن تا آن شاهد زبان باز کند؛ پایین، دفتر شاهدها.

const PATH: String = "res://scenes/witness/witness_screen.tscn"
const GOLD: Color = Color(1.0, 0.8, 0.36)
const TEAL: Color = Color(0.45, 0.9, 0.82)
const DARK: Color = Color(0.03, 0.05, 0.16, 0.92)
const SLOT: float = 124.0
const KEY_SIZE: float = 128.0
const PAGE: Vector2 = Vector2(190, 250)

var save: SaveData
var save_path: String = ""
var marks: Array[int] = []
var slots: Array[Panel] = []
var keys: Array[Button] = []
var pages: Dictionary[String, Button] = {}
var reader: TaleReader
var busy: bool = false
var _shelf: GridContainer
var _prize: Label
var _slot_row: HBoxContainer

@onready var _list: VBoxContainer = %List
@onready var _status: Label = %StatusLabel
@onready var _hint: Label = %HintLabel
@onready var _back: Button = %BackButton
@onready var _scroll: ScrollContainer = %Scroll


func _ready() -> void:
	TapScroll.pass_through(_scroll)
	save = PlayerData.load(save_path)
	_back.pressed.connect(go_back)
	UiMotion.add_press_bounce(_back)
	_hint.text = tr("WITNESS_HINT")
	_build_lock()
	_build_shelf()
	_say("WITNESS_ENTER")
	UiMotion.play_intro([%Title, _status, _hint, _scroll, _back])


func _process(_delta: float) -> void:
	var left: int = Witness.wait_left(Time.get_ticks_msec())
	if left > 0:
		@warning_ignore("integer_division")
		_status.text = tr("WITNESS_WAIT_FMT") % Fa.digits(left / 1000 + 1)
	elif _status.get_meta("waiting", false):
		_say("WITNESS_ENTER")
	_status.set_meta("waiting", left > 0)


## برگشت اول داستان باز را می‌بندد.
func go_back() -> void:
	if reader != null and is_instance_valid(reader):
		reader.finish(false)
		return
	super.go_back()


# ───────── قفل ─────────

func _build_lock() -> void:
	var panel: PanelContainer = PanelContainer.new()
	panel.name = "Lock"
	_list.add_child(panel)
	var box: VBoxContainer = VBoxContainer.new()
	box.add_theme_constant_override("separation", 18)
	panel.add_child(box)
	_slot_row = HBoxContainer.new()
	_slot_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_slot_row.add_theme_constant_override("separation", 14)
	box.add_child(_slot_row)
	for i: int in Witness.LENGTH: # صفحه راست‌به‌چپ است؛ نشان اول سمت راست می‌نشیند
		var slot: Panel = Panel.new()
		slot.custom_minimum_size = Vector2.ONE * SLOT
		slot.pivot_offset = Vector2.ONE * SLOT * 0.5
		slot.mouse_filter = Control.MOUSE_FILTER_PASS
		var picture: TextureRect = _picture(slot)
		picture.name = "Mark"
		slots.append(slot)
		_slot_row.add_child(slot)
	var grid: GridContainer = GridContainer.new()
	grid.columns = 4
	grid.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	box.add_child(grid)
	for k: int in Witness.MARKS:
		var key: Button = Button.new()
		key.name = "Key%d" % k
		key.custom_minimum_size = Vector2.ONE * KEY_SIZE
		key.tooltip_text = tr("WITNESS_MARK_%d" % k)
		for state: String in ["normal", "hover", "pressed", "disabled", "focus"]:
			key.add_theme_stylebox_override(state, _box(Color(0.1, 0.13, 0.36, 0.95) if state != "pressed" else Color(0.2, 0.24, 0.55), Color(GOLD, 0.4), 2, 20))
		_picture(key).texture = mark_art(k)
		key.pressed.connect(press.bind(k))
		UiMotion.add_press_bounce(key)
		keys.append(key)
		grid.add_child(key)
	var clear: Button = Button.new()
	clear.name = "Clear"
	clear.text = tr("WITNESS_CLEAR")
	clear.theme_type_variation = &"GhostButton"
	clear.custom_minimum_size = Vector2(240, 68)
	clear.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	clear.add_theme_font_size_override("font_size", 26)
	clear.pressed.connect(undo)
	box.add_child(clear)
	_show_marks()


static func mark_art(k: int) -> Texture2D:
	return load(LookArt.DIR + "mark_%d.webp" % k) as Texture2D


func press(k: int) -> void:
	if busy or marks.size() >= Witness.LENGTH:
		return
	if GameNews.is_off("codes"):
		_say("WITNESS_OFF")
		return
	if Witness.wait_left(Time.get_ticks_msec()) > 0:
		Sfx.play("error")
		return
	marks.append(k)
	Sfx.play("select")
	_show_marks()
	var slot: Panel = slots[marks.size() - 1]
	slot.scale = Vector2.ONE * 1.25
	slot.create_tween().tween_property(slot, "scale", Vector2.ONE, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if marks.size() == Witness.LENGTH:
		busy = true
		await get_tree().create_timer(0.35).timeout
		_try()


func undo() -> void:
	if not busy and not marks.is_empty():
		marks.pop_back()
		_show_marks()


func _show_marks(edge: Color = GOLD) -> void:
	for i: int in slots.size():
		var on: bool = i < marks.size()
		(slots[i].get_node("Mark") as TextureRect).texture = mark_art(marks[i]) if on else null
		slots[i].add_theme_stylebox_override("panel", _box(DARK, edge if on else Color(1, 1, 1, 0.22), 4 if on else 2, 62))


func _try() -> void:
	save = PlayerData.load(save_path)
	var got: Dictionary = Witness.try_code(save, marks, Time.get_ticks_msec())
	if got.is_empty():
		Sfx.play("error")
		_say("WITNESS_WRONG")
		_show_marks(Color(1.0, 0.45, 0.4))
		var shake: Tween = create_tween()
		var home: float = _slot_row.position.x
		for dx: float in [14.0, -12.0, 8.0, -5.0, 0.0]:
			shake.tween_property(_slot_row, "position:x", home + dx, 0.06)
		await get_tree().create_timer(0.7).timeout
	else:
		if not got.has("again"):
			if PlayerData.save(save, save_path) != OK:
				busy = false
				return
			DayStats.add("codes")
		await _celebrate(got["id"], got.has("again"))
	marks.clear()
	busy = false
	_show_marks()


## نشان‌ها یکی‌یکی روشن می‌شوند، نور از میانشان می‌ریزد و قصه باز می‌شود.
func _celebrate(id: String, again: bool) -> void:
	_status.text = tr("WITNESS_AGAIN" if again else "WITNESS_FOUND")
	for slot: Panel in slots:
		slot.add_theme_stylebox_override("panel", _box(Color(0.05, 0.3, 0.32, 0.95), TEAL, 5, 62))
		Sfx.play("select")
		Juice.burst(self, slot, TEAL)
		await get_tree().create_timer(0.16).timeout
	Sfx.play("gem")
	_fill_shelf()
	await get_tree().create_timer(0.45).timeout
	open(id)


# ───────── دفتر شاهدها ─────────

func _build_shelf() -> void:
	_prize = StoryDialogue.label(26, Color.WHITE)
	_prize.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_prize.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_prize.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 18)
	var back: Control = LookArt.picture(String(Witness.book().get("look", "back")), Vector2(100, 140))
	row.add_child(back)
	row.add_child(_prize)
	_list.add_child(row)
	_shelf = GridContainer.new()
	_shelf.name = "Shelf"
	_shelf.columns = 3
	_shelf.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_shelf.add_theme_constant_override("h_separation", 14)
	_shelf.add_theme_constant_override("v_separation", 14)
	_list.add_child(_shelf)
	_fill_shelf()


func _fill_shelf() -> void:
	for child: Node in _shelf.get_children():
		_shelf.remove_child(child)
		child.queue_free()
	pages.clear()
	var ids: Array[String] = Witness.found(save.missions)
	var total: int = Witness.all().size()
	_prize.text = tr("WITNESS_ALL") if ids.size() >= total else tr("WITNESS_COUNT_FMT") % [Fa.digits(ids.size()), Fa.digits(total)]
	for i: int in total:
		var w: Dictionary = Witness.all()[i]
		var open_now: bool = ids.has(w["id"])
		var page: Button = Button.new()
		page.name = String(w["id"])
		page.custom_minimum_size = PAGE
		page.clip_contents = true
		page.disabled = not open_now
		for state: String in ["normal", "hover", "pressed", "disabled", "focus"]:
			page.add_theme_stylebox_override(state, _box(DARK, GOLD if open_now else Color(1, 1, 1, 0.2), 3 if open_now else 2, 16))
		if open_now:
			var art: TextureRect = _picture(page, 5.0)
			art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
			art.texture = ContentFiles.texture(TaleReader.ART_DIR + String(w["art"]))
			var shade: ColorRect = ColorRect.new()
			shade.color = Color(0.02, 0.03, 0.12, 0.82)
			shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
			page.add_child(shade)
			shade.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
			shade.offset_top = -84.0
			shade.offset_bottom = -5.0
			shade.offset_left = 5.0
			shade.offset_right = -5.0
			page.pressed.connect(open.bind(String(w["id"])))
			UiMotion.add_press_bounce(page)
		else:
			var eye: TextureRect = _picture(page, 44.0)
			eye.texture = mark_art(0)
			eye.modulate = Color(0.25, 0.3, 0.55, 0.55)
		var title: Label = StoryDialogue.label(24, Color.WHITE if open_now else Color(0.7, 0.73, 0.88))
		title.text = String(w["title"]) if open_now else tr("WITNESS_LOCKED_FMT") % Fa.digits(i + 1)
		title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		page.add_child(title)
		title.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
		title.offset_top = -84.0
		title.offset_bottom = -5.0
		title.offset_left = 8.0
		title.offset_right = -8.0
		pages[String(w["id"])] = page
		_shelf.add_child(page)


func open(id: String) -> void:
	if reader != null and is_instance_valid(reader):
		return
	var i: int = Witness.index_of(id)
	if i < 0:
		return
	reader = TaleReader.open_alone(self, Witness.all()[i], i + 1, tr("WITNESS_NEXT"), "WITNESS")
	reader.finished.connect(func(_completed: bool) -> void:
		reader = null
		_say("WITNESS_ENTER"))


func _say(key: String) -> void:
	_status.text = tr(key)


func _picture(parent: Control, inset: float = 16.0) -> TextureRect:
	var rect: TextureRect = TextureRect.new()
	rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(rect)
	rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, int(inset))
	return rect


static func _box(fill: Color, edge: Color, width: int, radius: int) -> StyleBoxFlat:
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = edge
	style.set_border_width_all(width)
	style.set_corner_radius_all(radius)
	return style
