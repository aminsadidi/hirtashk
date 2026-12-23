class_name KeyCard
extends PictureCard
## «عکس کلید حساب»: بعد از ساخت حساب نشان داده می‌شود تا بازیکن در گالری نگه دارد. روی آن نام و کد بازیابی است، نه رمز عبور؛
## اگر رمز را فراموش کند با همین کد وارد می‌شود.

const ART: String = "res://assets/art/prologue/simorgh_face.webp"

var _player: String
var _code: String


static func make(player: String, code: String) -> KeyCard:
	var card: KeyCard = KeyCard.new()
	card.name = "KeyCard"
	card._player = player
	card._code = code
	card._build(["KEYCARD_HINT", "KEYCARD_SAVE", "KEYCARD_LATER"])
	return card


func _paint(root: Control) -> void:
	_add_back(root, INK)
	_add_art(root, load(ART), 720)
	_add_fade(root, INK, 380, 722)
	_add_frame(root)
	var box: VBoxContainer = VBoxContainer.new()
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 10)
	root.add_child(box)
	_fit(box, 60, 640, 60)
	_label("KEYCARD_TITLE", 52, box, GOLD).theme_type_variation = &"HeadingLabel"
	_label(_player, 64, box, Color.WHITE).auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_label("KEYCARD_CODE", 34, box, Color(0.75, 0.9, 0.92))
	var digits: Label = _label(_code, 72, box, GOLD)
	digits.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	digits.text_direction = Control.TEXT_DIRECTION_LTR
	digits.autowrap_mode = TextServer.AUTOWRAP_OFF
	_label("KEYCARD_WARNING", 32, box, Color(1.0, 0.72, 0.6))
