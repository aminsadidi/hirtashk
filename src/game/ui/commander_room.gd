class_name CommanderRoom
extends VBoxContainer
## تالار فرمانده: نقاشی بزرگ فرمانده‌ی دیده‌شده با فرمان و دکمه‌ی انتخابش، پنج چهره زیر آن، و برای هیرتاشک سه نامه.
## لمس چهره فقط نشانش می‌دهد؛ انتخاب با دکمه‌ی طلایی است. لمس نامه‌ی باز همان لحظه مجهزش می‌کند.

signal commander_chosen(id: String)
signal letter_chosen(id: String)

const FONT: FontFile = preload("res://assets/fonts/lalezar/Lalezar-Regular.ttf")
const GOLD: Color = Color(1.0, 0.84, 0.45)
const TEAL: Color = Color(0.5, 0.93, 0.86)
const CREAM: Color = Color(1.0, 0.96, 0.86)
const INK: Color = Color(0.03, 0.035, 0.13)
const EDGE: Color = Color(1.0, 0.8, 0.45, 0.6)
const DIM: Color = Color(0.4, 0.4, 0.52)
const STAGE_HEIGHT: float = 540.0
const FACE_HEIGHT: float = 128.0
const LETTER_HEIGHT: float = 200.0
const HERO: String = "hirtashk"
## قهرمان نقاشی هر نامه.
const LETTER_ART: Dictionary = {"simorgh_letter": "simorgh", "kaveh_letter": "kaveh", "rostam_letter": "rostam"}

var faces: Dictionary = {}
var letters: Dictionary = {}
var choose: Button
var seen: String = ""
var _save: SaveData
var _db: ContentDb
var _art: TextureRect
var _name: Label
var _power: Label
var _state: Label
var _letters_box: VBoxContainer
var _letter_note: Label


static func make(save: SaveData, db: ContentDb, first: String = "") -> CommanderRoom:
	var r: CommanderRoom = CommanderRoom.new()
	r._save = save
	r._db = db
	r.layout_direction = Control.LAYOUT_DIRECTION_LTR
	r.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	r.add_theme_constant_override("separation", 14)
	r._build_stage()
	r._build_faces()
	r._build_choose()
	r._build_letters()
	r.look_at(first if first != "" else Unlocks.effective_commander(save))
	return r


## فرمانده‌ی id را روی صحنه می‌آورد؛ چیزی ذخیره نمی‌شود.
func look_at(id: String) -> void:
	var changed: bool = seen != "" and seen != id
	seen = id
	var open: bool = Unlocks.commander_unlocked(id, _save.story_khan)
	var mine: bool = Unlocks.effective_commander(_save) == id
	_art.texture = load(CommanderMedallion.PORTRAIT_DIR + id + ".webp")
	_name.text = (_db.commanders[id] as CommanderDef).name_fa
	_power.text = power_text(id, _save)
	choose.visible = open and not mine
	_state.visible = not choose.visible
	_state.text = tr("COMMANDER_MINE") if mine else tr("COLLECTION_LOCKED_FMT") % Fa.digits(Unlocks.commander_khan(id))
	_state.add_theme_color_override("font_color", GOLD if mine else TEAL)
	_letters_box.visible = id == HERO
	for key: String in faces:
		_dress(faces[key], key == id, Unlocks.effective_commander(_save) == key)
	_art.modulate = Color.WHITE if open else DIM
	if changed and is_inside_tree() and not SettingsStore.light():
		_art.pivot_offset = _art.size * 0.5
		var t: Tween = create_tween().set_parallel()
		t.tween_property(_art, "scale", Vector2.ONE, 0.35).from(Vector2.ONE * 1.08).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		t.tween_property(_art, "modulate", _art.modulate, 0.25).from(Color(0.2, 0.2, 0.35))


## فرمان در یک جمله‌ی کوتاه؛ فرمان هیرتاشک همان نامه‌ی مجهزش است.
static func power_text(id: String, save: SaveData) -> String:
	var key: String = "COMMANDER_SHORT_" + id.to_upper()
	if id == HERO:
		key = "LETTER_SHORT_" + Unlocks.effective_letter(save).to_upper()
	return TranslationServer.translate(key)


# ───────────────────────── صحنه ─────────────────────────

func _build_stage() -> void:
	var stage: Panel = Panel.new()
	stage.custom_minimum_size.y = STAGE_HEIGHT
	stage.add_theme_stylebox_override("panel", _box(EDGE, 3))
	add_child(stage)
	var frame: Control = _frame(stage, 4.0)
	_art = _picture()
	frame.add_child(_art)
	_art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var shade: TextureRect = _picture()
	shade.stretch_mode = TextureRect.STRETCH_SCALE
	shade.texture = _shade()
	frame.add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.anchor_top = 0.55
	var texts: VBoxContainer = VBoxContainer.new()
	texts.mouse_filter = Control.MOUSE_FILTER_IGNORE
	texts.alignment = BoxContainer.ALIGNMENT_END
	texts.add_theme_constant_override("separation", -4)
	frame.add_child(texts)
	texts.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 14)
	_name = _label(texts, 54, GOLD)
	_power = _label(texts, 31, CREAM)
	_power.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_state = _label(texts, 30, GOLD)
	_state.name = "CommanderState"


# ───────────────────────── دکمه‌ی انتخاب ─────────────────────────

## زیر چهره‌هاست تا با آمدن و رفتنش جای چهره‌ها زیر انگشت عوض نشود.
func _build_choose() -> void:
	choose = Button.new()
	choose.name = "ChooseCommander"
	choose.text = "COMMANDER_CHOOSE"
	choose.theme_type_variation = &"PrimaryButton"
	choose.custom_minimum_size.y = 88.0
	choose.pressed.connect(func() -> void: commander_chosen.emit(seen))
	UiMotion.add_press_bounce(choose)
	add_child(choose)


# ───────────────────────── چهره‌ها ─────────────────────────

func _build_faces() -> void:
	var row: HBoxContainer = _row()
	add_child(row)
	for entry: Array in Unlocks.COMMANDERS:
		var id: String = entry[0]
		var b: Button = _tile(load(CommanderMedallion.PORTRAIT_DIR + id + ".webp"), null, FACE_HEIGHT, not Unlocks.commander_unlocked(id, _save.story_khan))
		b.tooltip_text = ""
		b.pressed.connect(func() -> void:
			Sfx.play("select")
			look_at(id))
		row.add_child(b)
		faces[id] = b


# ───────────────────────── نامه‌ها ─────────────────────────

func _build_letters() -> void:
	_letters_box = VBoxContainer.new()
	_letters_box.add_theme_constant_override("separation", 10)
	add_child(_letters_box)
	var head: Label = _label(_letters_box, 38, GOLD)
	head.text = tr("COLLECTION_LETTERS_HEAD")
	_letter_note = _label(_letters_box, 27, CREAM)
	_letter_note.name = "LetterNote"
	_letter_note.text = tr("LETTERS_NOTE")
	_letter_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var row: HBoxContainer = _row()
	_letters_box.add_child(row)
	var equipped: String = Unlocks.effective_letter(_save)
	for entry: Array in Unlocks.LETTERS:
		var id: String = entry[0]
		var need: int = entry[1]
		var open: bool = Unlocks.letter_unlocked(id, _save.story_khan)
		var hero: String = LETTER_ART[id]
		var b: Button = _tile(load("res://assets/art/cards/%s_bg.jpg" % hero), load("res://assets/art/cards/%s_fg.webp" % hero), LETTER_HEIGHT, not open)
		var texts: VBoxContainer = VBoxContainer.new()
		texts.mouse_filter = Control.MOUSE_FILTER_IGNORE
		texts.alignment = BoxContainer.ALIGNMENT_END
		texts.add_theme_constant_override("separation", -6)
		b.add_child(texts)
		texts.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 8)
		_label(texts, 29, CREAM).text = (_db.letters[id] as LetterDef).name_fa
		var tag: Label = _label(texts, 23, GOLD if id == equipped else TEAL)
		tag.name = "Tag"
		tag.text = tr("COLLECTION_EQUIPPED") if id == equipped else (tr("COLLECTION_CHOOSE") if open else tr("LETTER_KHAN_FMT") % Fa.digits(need))
		_dress(b, id == equipped, id == equipped)
		b.pressed.connect(_on_letter.bind(id, open))
		row.add_child(b)
		letters[id] = b


## نامه‌ی باز مجهز می‌شود؛ نامه‌ی بسته می‌گوید چه می‌کند و کی باز می‌شود.
func _on_letter(id: String, open: bool) -> void:
	if open:
		letter_chosen.emit(id)
		return
	Sfx.play("select")
	_letter_note.text = "%s: %s\n%s" % [(_db.letters[id] as LetterDef).name_fa, tr("LETTER_SHORT_" + id.to_upper()), tr("COLLECTION_LOCKED_FMT") % Fa.digits(Unlocks.letter_khan(id))]
	_letter_note.add_theme_color_override("font_color", TEAL)


# ───────────────────────── کمک‌ها ─────────────────────────

## چیدمان راست‌به‌چپ: اولی سمت راست.
func _row() -> HBoxContainer:
	var row: HBoxContainer = HBoxContainer.new()
	row.layout_direction = Control.LAYOUT_DIRECTION_RTL
	row.add_theme_constant_override("separation", 10)
	return row


func _tile(back: Texture2D, front: Texture2D, height: float, locked: bool) -> Button:
	var b: Button = Button.new()
	b.layout_direction = Control.LAYOUT_DIRECTION_LTR
	b.custom_minimum_size.y = height
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UiMotion.add_press_bounce(b)
	var frame: Control = _frame(b, 4.0)
	frame.modulate = DIM if locked else Color.WHITE
	for art: Texture2D in [back, front]:
		if art == null:
			continue
		var p: TextureRect = _picture()
		p.texture = art
		frame.add_child(p)
		p.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if front != null:
		var shade: TextureRect = _picture()
		shade.stretch_mode = TextureRect.STRETCH_SCALE
		shade.texture = _shade()
		frame.add_child(shade)
		shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		shade.anchor_top = 0.35
	if locked:
		var side: float = 46.0
		var lock: PadlockIcon = PadlockIcon.new(side)
		b.add_child(lock)
		b.resized.connect(func() -> void: lock.position = Vector2((b.size.x - side) * 0.5, minf(height * 0.32, (b.size.y - side) * 0.5)))
	return b


## قاب کاشی: دیده‌شده روشن و پررنگ؛ انتخاب‌شده تیک هم دارد.
func _dress(b: Button, lit: bool, mine: bool) -> void:
	for state: String in ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]:
		b.add_theme_stylebox_override(state, _box(GOLD if lit else EDGE, 5 if lit else 2, lit))
	var mark: Label = b.get_node_or_null("Mark") as Label
	if mark == null:
		mark = Label.new()
		mark.name = "Mark"
		mark.text = "✓"
		mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
		mark.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		mark.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		mark.add_theme_font_size_override("font_size", 24)
		mark.add_theme_color_override("font_color", INK)
		var disc: StyleBoxFlat = StyleBoxFlat.new()
		disc.bg_color = GOLD
		disc.set_corner_radius_all(17)
		mark.add_theme_stylebox_override("normal", disc)
		b.add_child(mark)
		mark.position = Vector2(8, 8)
		mark.size = Vector2(34, 34)
		mark.custom_minimum_size = Vector2(34, 34)
	mark.visible = mine


func _frame(host: Control, inset: float) -> Control:
	var frame: Control = Control.new()
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.layout_direction = Control.LAYOUT_DIRECTION_LTR
	frame.clip_contents = true
	host.add_child(frame)
	frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, int(inset))
	return frame


static func _picture() -> TextureRect:
	var t: TextureRect = TextureRect.new()
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return t


static func _shade() -> GradientTexture2D:
	var ramp: Gradient = Gradient.new()
	ramp.offsets = PackedFloat32Array([0.0, 0.55, 1.0])
	ramp.colors = PackedColorArray([Color(INK, 0.0), Color(INK, 0.82), Color(INK, 0.97)])
	var tex: GradientTexture2D = GradientTexture2D.new()
	tex.gradient = ramp
	tex.width = 4
	tex.height = 64
	tex.fill_from = Vector2.ZERO
	tex.fill_to = Vector2(0, 1)
	return tex


static func _box(edge: Color, width: int, glow: bool = false) -> StyleBoxFlat:
	var b: StyleBoxFlat = StyleBoxFlat.new()
	b.bg_color = Color(0.05, 0.07, 0.24)
	b.border_color = edge
	b.set_border_width_all(width)
	b.set_corner_radius_all(12)
	b.shadow_color = Color(GOLD, 0.4) if glow else Color(0, 0, 0, 0.35)
	b.shadow_size = 9 if glow else 5
	return b


func _label(parent: Node, font_size: int, color: Color) -> Label:
	var l: Label = Label.new()
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.text_direction = Control.TEXT_DIRECTION_RTL
	l.add_theme_font_override("font", FONT)
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", INK)
	l.add_theme_constant_override("outline_size", 8)
	parent.add_child(l)
	return l
