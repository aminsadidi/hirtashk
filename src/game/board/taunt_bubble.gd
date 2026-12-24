class_name TauntBubble
extends PanelContainer
## حباب گفتار حریف زیر عنوان «حریف»؛ چند ثانیه می‌ماند و محو می‌شود.

const SHOW_SECONDS: float = 2.5
const FADE_SECONDS: float = 0.25

@onready var _label: Label = $TauntLabel

var _tween: Tween


func _ready() -> void:
	hide()


## text را زیر control نشان می‌دهد؛ متن خالی کاری نمی‌کند.
func say(text: String, below: Control) -> void:
	say_at(text, below.global_position.y + below.size.y + 6.0)


func say_at(text: String, top: float) -> void:
	if text.is_empty():
		return
	if _tween != null:
		_tween.kill()
	hide()
	_label.text = text
	reset_size() # به اندازه‌ی متن؛ تیکه‌ها کوتاه‌اند، پس بدون شکستن خط
	await get_tree().process_frame
	if not is_inside_tree():
		return
	reset_size()
	var parent_width: float = (get_parent() as Control).size.x
	position = Vector2((parent_width - size.x) / 2.0, top)
	modulate.a = 0.0
	show()
	_tween = create_tween()
	_tween.tween_property(self, "modulate:a", 1.0, FADE_SECONDS)
	_tween.tween_interval(SHOW_SECONDS - 2.0 * FADE_SECONDS)
	_tween.tween_property(self, "modulate:a", 0.0, FADE_SECONDS)
	_tween.tween_callback(hide)
