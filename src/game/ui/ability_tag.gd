class_name AbilityTag
extends RefCounted
## کلیدواژه‌ی توانایی («پایدار»، «ورود»، «پیوند») در قرص طلایی بالای متن توانایی.

const KEYWORD_MAX: int = 12 # دونقطه‌ی دورتر بخشی از خود متن است
const BG: Color = Color(0.3, 0.2, 0.04)
const EDGE: Color = Color(1.0, 0.78, 0.35)
const TEXT: Color = Color(1.0, 0.86, 0.45)
const NO_ABILITY_KEY: String = "CARD_NO_ABILITY"


## «کلیدواژه: متن» → [کلیدواژه، متن]؛ بدون کلیدواژه → ["", متن].
static func split(text: String) -> PackedStringArray:
	var colon: int = text.find(":")
	if colon <= 0 or colon > KEYWORD_MAX:
		return PackedStringArray(["", text])
	return PackedStringArray([text.substr(0, colon).strip_edges(), text.substr(colon + 1).strip_edges()])


## قرص کلیدواژه را درست پیش از برچسب متن می‌سازد؛ برچسب درونش را برمی‌گرداند (قرص = والد آن).
static func make_before(text_label: Label) -> Label:
	var keyword: Label = Label.new()
	keyword.add_theme_font_size_override("font_size", 28)
	keyword.add_theme_color_override("font_color", TEXT)
	var column: Node = text_label.get_parent()
	column.add_child(keyword)
	column.move_child(keyword, text_label.get_index())
	Pill.wrap(keyword, BG, EDGE)
	return keyword


## متن توانایی را در دو برچسب می‌چیند و قرص را فقط وقتی کلیدواژه هست نشان می‌دهد.
## کارت بی‌توانایی (مثل فیل‌سوار) به جای جای خالی «توانایی ویژه ندارد» می‌گیرد.
static func show(keyword: Label, text_label: Label, text: String) -> void:
	var parts: PackedStringArray = split(text)
	keyword.text = parts[0]
	(keyword.get_parent() as Control).visible = not parts[0].is_empty()
	text_label.text = parts[1] if not text.strip_edges().is_empty() else TranslationServer.translate(NO_ABILITY_KEY)
