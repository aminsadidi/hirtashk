extends SubScreen
## صفحه‌ی «تماس با ما»: ایمیل و تلفن پشتیبانی (قانون مایکت). بدون نیاز به اینترنت.

const ICON_DIR: String = "res://assets/ui/icons/"

@onready var _email_value: Label = %EmailValue
@onready var _phone_value: Label = %PhoneValue
@onready var _back_button: Button = %BackButton
@onready var _title: Label = %Title
@onready var _panel: PanelContainer = $Column/Panel


func _ready() -> void:
	_email_value.text = SupportInfo.display(SupportInfo.EMAIL)
	_phone_value.text = SupportInfo.display(SupportInfo.PHONE)
	_back_button.pressed.connect(go_back)
	UiMotion.add_press_bounce(_back_button)
	_add_icon($Column/Panel/Body/EmailLabel, "mail")
	_add_icon($Column/Panel/Body/PhoneLabel, "phone")
	UiMotion.play_intro([_title, _panel, _back_button])


## آیکن کوچک بالای عنوان ایمیل و تلفن.
func _add_icon(label: Label, icon: String) -> void:
	var rect: TextureRect = TextureRect.new()
	rect.texture = load(ICON_DIR + icon + ".png")
	rect.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	rect.custom_minimum_size = Vector2(0, 60)
	label.get_parent().add_child(rect)
	label.get_parent().move_child(rect, label.get_index())
