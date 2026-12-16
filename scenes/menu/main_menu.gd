extends Control
## منوی اصلی بازی.

const SETTINGS_SCENE: String = "res://scenes/menu/settings_menu.tscn"
const CONTACT_SCENE: String = "res://scenes/menu/contact_screen.tscn"

@onready var _settings_button: Button = %SettingsButton
@onready var _contact_button: Button = %ContactButton
@onready var _quit_button: Button = %QuitButton


func _ready() -> void:
	SettingsStore.load_from().apply()
	_settings_button.pressed.connect(_open.bind(SETTINGS_SCENE))
	_contact_button.pressed.connect(_open.bind(CONTACT_SCENE))
	_quit_button.pressed.connect(_quit)


func _open(scene_path: String) -> void:
	get_tree().change_scene_to_file(scene_path)


func _quit() -> void:
	get_tree().quit()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		_quit()
