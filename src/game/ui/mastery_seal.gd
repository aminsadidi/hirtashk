class_name MasterySeal
extends VBoxContainer
## مهر گرد کنار کارت بزرگ: نام مهر و شمار بردها؛ مهر بعدی را هم می‌گوید.

const TITLE_FONT: Font = preload("res://assets/fonts/lalezar/Lalezar-Regular.ttf")
const SIZE: float = 118.0
## رنگ هر مهر: هنوز هیچ، مس، فیروزه، زر.
const INKS: Array[Color] = [Color(0.5, 0.52, 0.66), Color(0.93, 0.6, 0.4), Color(0.4, 0.92, 0.84), Color(1.0, 0.84, 0.42)]

var _ring: Panel
var _title: Label
var _count: Label


func _init() -> void:
	name = "MasterySeal"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	alignment = BoxContainer.ALIGNMENT_CENTER
	add_theme_constant_override("separation", 6)
	_ring = Panel.new()
	_ring.custom_minimum_size = Vector2(SIZE, SIZE)
	_ring.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_ring)
	_title = _line(27)
	_title.add_theme_font_override("font", TITLE_FONT)
	_title.add_theme_constant_override("line_spacing", -12)
	_title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_ring.add_child(_title)
	_title.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_ring.rotation = -0.12 # مثل مهری که با دست خورده
	_ring.pivot_offset = Vector2(SIZE, SIZE) * 0.5
	_count = _line(22)
	add_child(_count)


func show_wins(won: int) -> void:
	var r: int = Mastery.rank(won)
	var ink: Color = INKS[r]
	var s: StyleBoxFlat = StyleBoxFlat.new()
	s.bg_color = Color(ink.darkened(0.78), 0.9 if r > 0 else 0.35)
	s.border_color = ink if r > 0 else Color(ink, 0.55)
	s.set_border_width_all(6 if r > 0 else 3)
	s.set_corner_radius_all(int(SIZE / 2.0))
	_ring.add_theme_stylebox_override("panel", s)
	_title.text = TranslationServer.translate("MASTERY_%d" % r)
	_title.add_theme_color_override("font_color", ink)
	var need: int = Mastery.next_need(won)
	_count.text = TranslationServer.translate("MASTERY_NEXT_FMT") % [Fa.digits(won), Fa.digits(need)] if need > 0 else TranslationServer.translate("MASTERY_ALL_FMT") % Fa.digits(won)
	_count.add_theme_color_override("font_color", ink)


func _line(font_size: int) -> Label:
	var l: Label = Label.new()
	l.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_theme_font_size_override("font_size", font_size)
	return l
