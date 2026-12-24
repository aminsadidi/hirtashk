class_name AboutScreen
extends SubScreen
## صفحه‌ی «درباره‌ی بازی»: نسخه، خلاصه‌ی حریم خصوصی و لایسنس ابزارها و فونت‌ها (MIT و OFL می‌خواهند متنشان همراه برنامه باشد).

const LICENSES_PATH: String = "res://assets/legal/third_party_licenses.txt"
const FADE_HEIGHT: float = 90.0
const FADE_COLOR: Color = Color(0.05, 0.07, 0.18, 0.95) # رنگ قاب تم

## صفحه‌ای که این صفحه از آن باز شد؛ بازگشت همان‌جا می‌رود. «تماس با ما» پیش از باز کردن پرش می‌کند، منوی خانه نه.
static var back_scene: String = MAIN_MENU_SCENE

@onready var _version: Label = %Version
@onready var _licenses: Label = %Licenses
@onready var _back_button: Button = %BackButton
@onready var _scroll: ScrollContainer = %Scroll

var _fade: TextureRect


func _ready() -> void:
	TapScroll.pass_through(get_node("%Scroll") as ScrollContainer)
	var version: String = str(ProjectSettings.get_setting("application/config/version", ""))
	_version.text = tr("ABOUT_VERSION_FMT") % Fa.digits(version)
	_licenses.text = licenses_text()
	_back_button.pressed.connect(go_back)
	UiMotion.add_press_bounce(_back_button)
	_add_fade()


## محو پایین قاب متن: نشان می‌دهد متن ادامه دارد؛ ته متن که رسید محو می‌شود.
func _add_fade() -> void:
	var gradient: Gradient = Gradient.new()
	gradient.set_color(0, Color(FADE_COLOR, 0.0))
	gradient.set_color(1, FADE_COLOR)
	var texture: GradientTexture2D = GradientTexture2D.new()
	texture.gradient = gradient
	texture.fill_from = Vector2(0, 0)
	texture.fill_to = Vector2(0, 1)
	_fade = TextureRect.new()
	_fade.texture = texture
	_fade.stretch_mode = TextureRect.STRETCH_SCALE
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fade.anchor_left = 0.0
	_fade.anchor_right = 1.0
	_fade.anchor_top = 1.0
	_fade.anchor_bottom = 1.0
	_fade.offset_top = -FADE_HEIGHT
	_scroll.get_parent().add_child(_fade)
	_scroll.get_v_scroll_bar().value_changed.connect(_update_fade.unbind(1))
	_scroll.get_v_scroll_bar().changed.connect(_update_fade)


func _update_fade() -> void:
	var bar: VScrollBar = _scroll.get_v_scroll_bar()
	_fade.visible = bar.value + bar.page < bar.max_value - 2.0


## برگشت به همان صفحه‌ای که این از آن باز شد.
func go_back() -> void:
	Sfx.play("back")
	ScreenTransition.go(get_tree(), back_scene)
	back_scene = MAIN_MENU_SCENE


## متن لایسنس گودو و همه‌ی افزونه‌ها و فونت‌ها، به انگلیسی و بدون ترجمه.
static func licenses_text() -> String:
	var text: String = "==== Godot Engine (MIT) ====\n%s\n\n%s" % [Engine.get_license_text(), FileAccess.get_file_as_string(LICENSES_PATH)]
	return text.strip_edges()
