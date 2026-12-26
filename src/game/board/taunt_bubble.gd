class_name TauntBubble
extends PanelContainer
## حباب گفتار: خبرهای بازی وسط صفحه؛ حرف حریف یا خودم با چهره‌ی فرمانده، نام گوینده و دنباله، سمت خودش. چند ثانیه می‌ماند.

const SHOW_SECONDS: float = 2.5
const FADE_SECONDS: float = 0.25
const MEDAL: float = 84.0
const EDGE: float = 14.0 # فاصله از لبه‌ی صفحه
const MAX_TEXT: float = 500.0
const RIVAL: Color = Color(1.0, 0.45, 0.36)
const ME: Color = Color(0.3, 0.88, 0.8)
const NEUTRAL: Color = Color(0.95, 0.78, 0.35)

@onready var _label: Label = $TauntLabel

var medal: CommanderMedallion
var name_label: Label
var _row: HBoxContainer
var _style: StyleBoxFlat
var _tween: Tween
var _mine: bool = false
var _spoken: bool = false
var _seconds: float = SHOW_SECONDS


## حباب دوم با همان قاب (حرف خودم).
func twin() -> TauntBubble:
	var other: TauntBubble = TauntBubble.new()
	other.z_index = z_index
	other.mouse_filter = Control.MOUSE_FILTER_IGNORE
	other.add_theme_stylebox_override("panel", get_theme_stylebox("panel"))
	var line: Label = Label.new()
	line.name = "TauntLabel"
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	other.add_child(line)
	return other


func _ready() -> void:
	_style = (get_theme_stylebox("panel") as StyleBoxFlat).duplicate() as StyleBoxFlat
	add_theme_stylebox_override("panel", _style)
	_build()
	hide()


func _build() -> void:
	_row = HBoxContainer.new()
	_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_row.add_theme_constant_override("separation", 14)
	add_child(_row)
	medal = CommanderMedallion.make(MEDAL)
	medal.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_row.add_child(medal)
	var texts: VBoxContainer = VBoxContainer.new()
	texts.mouse_filter = Control.MOUSE_FILTER_IGNORE
	texts.alignment = BoxContainer.ALIGNMENT_CENTER
	texts.add_theme_constant_override("separation", -4)
	_row.add_child(texts)
	name_label = Label.new()
	name_label.add_theme_font_size_override("font_size", 23)
	name_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	texts.add_child(name_label)
	_label.reparent(texts, false)


## خبر بازی، زیر control و وسط صفحه؛ متن خالی کاری نمی‌کند.
func say(text: String, below: Control, seconds: float = SHOW_SECONDS) -> void:
	_spoken = false
	_seconds = seconds
	_show(text, below.global_position.y + below.size.y + 8.0)


## حرف یک بازیکن. face چهره‌اش است (تصویر داستان یا شناسه‌ی فرمانده)؛ mine: از من، پس پایین و چپ، روبه‌روی حریف.
func speak(text: String, speaker: String, face: Variant, mine: bool, edge_y: float) -> void:
	_spoken = true
	_seconds = SHOW_SECONDS
	_mine = mine
	name_label.text = speaker
	if face is Texture2D:
		medal.set_portrait(face as Texture2D)
	else:
		medal.set_commander(String(face))
	_show(text, edge_y)


func _show(text: String, edge_y: float) -> void:
	if text.is_empty():
		return
	if _tween != null:
		_tween.kill()
	hide()
	var tint: Color = NEUTRAL if not _spoken else (ME if _mine else RIVAL)
	_style.border_color = tint
	name_label.add_theme_color_override("font_color", tint.lightened(0.25))
	medal.visible = _spoken
	name_label.visible = _spoken and not name_label.text.is_empty()
	_row.layout_direction = Control.LAYOUT_DIRECTION_LTR if _mine and _spoken else Control.LAYOUT_DIRECTION_RTL
	_label.text = text
	_label.add_theme_font_size_override("font_size", 34 if _spoken else 28)
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT if _spoken else HORIZONTAL_ALIGNMENT_CENTER
	_label.autowrap_mode = TextServer.AUTOWRAP_OFF
	_label.custom_minimum_size.x = 0.0
	if _label.get_minimum_size().x > MAX_TEXT: # حرف بلند داستان در دو خط، نه بیرون از صفحه
		_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_label.custom_minimum_size.x = MAX_TEXT
	await get_tree().process_frame
	if not is_inside_tree():
		return
	reset_size()
	var wide: float = (get_parent() as Control).size.x
	var x: float = (wide - size.x) / 2.0
	if _spoken:
		x = EDGE if _mine else wide - size.x - EDGE
	position = Vector2(x, edge_y - size.y if _spoken and _mine else edge_y)
	pivot_offset = Vector2(_tail_x(), size.y if _mine else 0.0) if _spoken else size / 2.0
	queue_redraw()
	modulate.a = 0.0
	scale = Vector2(0.6, 0.6)
	show()
	_tween = create_tween()
	_tween.tween_property(self, "modulate:a", 1.0, FADE_SECONDS * 0.6)
	_tween.parallel().tween_property(self, "scale", Vector2.ONE, FADE_SECONDS).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_tween.tween_interval(_seconds - 2.0 * FADE_SECONDS)
	_tween.tween_property(self, "modulate:a", 0.0, FADE_SECONDS)
	_tween.tween_callback(hide)


func _tail_x() -> float:
	return 62.0 if _mine else size.x - 62.0


## دنباله‌ی حباب رو به گوینده.
func _draw() -> void:
	if not _spoken:
		return
	var x: float = _tail_x()
	var y: float = size.y if _mine else 0.0
	var out: float = 20.0 if _mine else -20.0
	var inward: float = -4.0 if _mine else 4.0
	draw_colored_polygon(PackedVector2Array([Vector2(x - 17, y), Vector2(x + 17, y), Vector2(x, y + out)]), _style.border_color)
	draw_colored_polygon(PackedVector2Array([Vector2(x - 12, y + inward), Vector2(x + 12, y + inward), Vector2(x, y + out * 0.7)]), Color(_style.bg_color, 1.0))
