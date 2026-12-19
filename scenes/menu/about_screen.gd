extends SubScreen
## صفحه‌ی «درباره‌ی بازی»: نسخه، خلاصه‌ی حریم خصوصی و لایسنس ابزارها و فونت‌ها (MIT و OFL می‌خواهند متنشان همراه برنامه باشد).

const CONTACT_SCENE: String = "res://scenes/menu/contact_screen.tscn"
const LICENSES_PATH: String = "res://assets/legal/third_party_licenses.txt"

@onready var _version: Label = %Version
@onready var _licenses: Label = %Licenses
@onready var _back_button: Button = %BackButton


func _ready() -> void:
	var version: String = str(ProjectSettings.get_setting("application/config/version", ""))
	_version.text = tr("ABOUT_VERSION_FMT") % Fa.digits(version)
	_licenses.text = licenses_text()
	_back_button.pressed.connect(go_back)
	UiMotion.add_press_bounce(_back_button)


## برگشت به «تماس با ما» که این صفحه از آنجا باز می‌شود.
func go_back() -> void:
	ScreenTransition.go(get_tree(), CONTACT_SCENE)


## متن لایسنس گودو و همه‌ی افزونه‌ها و فونت‌ها، به انگلیسی و بدون ترجمه.
static func licenses_text() -> String:
	var text: String = "==== Godot Engine (MIT) ====\n%s\n\n%s" % [Engine.get_license_text(), FileAccess.get_file_as_string(LICENSES_PATH)]
	return text.strip_edges()
