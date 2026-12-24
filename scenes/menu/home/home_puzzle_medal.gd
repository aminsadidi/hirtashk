class_name HomePuzzleMedal
extends Button
## مدال سیمرغ کنار پهلوان: معمای روز؛ نقطه‌ی سرخ یعنی امروز هنوز حل نشده.

const MEDAL: float = 116.0
const SIZE: Vector2 = Vector2(136.0, 156.0)

var _medal: CommanderMedallion
var _caption: Label
var _news: Control


func _init() -> void:
	name = "PuzzleButton"
	layout_direction = Control.LAYOUT_DIRECTION_LTR
	HomeUi.make_bare(self)
	size = SIZE
	_medal = CommanderMedallion.make(MEDAL)
	_medal.set_portrait(load("res://assets/art/prologue/simorgh_face.webp"))
	add_child(_medal)
	_caption = HomeUi.label("", 24, HomeUi.CREAM)
	_caption.name = "PuzzleLabel"
	_caption.add_theme_font_override("font", HomeUi.TITLE_FONT)
	_caption.add_theme_color_override("font_outline_color", Color(0.04, 0.03, 0.12))
	_caption.add_theme_constant_override("outline_size", 8)
	_caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(_caption)
	_caption.position = Vector2(0.0, MEDAL - 4.0)
	_caption.size = Vector2(SIZE.x, SIZE.y - MEDAL)
	_news = HomeUi.dot(self)
	UiMotion.add_press_bounce(self)


func _ready() -> void:
	_medal.position = Vector2((SIZE.x - MEDAL) * 0.5, 0.0) # پیش از ورود به صفحه، راست‌به‌چپ آینه‌اش می‌کند


func show_solved(solved: bool) -> void:
	_news.visible = not solved
	_caption.text = tr("PUZZLE_DONE") if solved else tr("PUZZLE_TITLE")
	_caption.add_theme_color_override("font_color", HomeUi.TEAL if solved else HomeUi.CREAM)
