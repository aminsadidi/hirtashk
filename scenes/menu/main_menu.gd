extends Control
## منوی اصلی بازی.

const BOARD_SCENE: String = "res://scenes/board/board.tscn"
const SETTINGS_SCENE: String = "res://scenes/menu/settings_menu.tscn"
const CONTACT_SCENE: String = "res://scenes/menu/contact_screen.tscn"

@onready var _title: Label = %Title
@onready var _subtitle: Label = %Subtitle
@onready var _play_button: Button = %PlayButton
@onready var _settings_button: Button = %SettingsButton
@onready var _contact_button: Button = %ContactButton
@onready var _quit_button: Button = %QuitButton


func _ready() -> void:
	SettingsStore.load_from().apply()
	_play_button.pressed.connect(_open.bind(BOARD_SCENE))
	_settings_button.pressed.connect(_open.bind(SETTINGS_SCENE))
	_contact_button.pressed.connect(_open.bind(CONTACT_SCENE))
	_quit_button.pressed.connect(_quit)
	for button: Button in [_play_button, _settings_button, _contact_button, _quit_button]:
		UiMotion.add_press_bounce(button)
	UiMotion.play_intro([_title, _subtitle, _play_button, _settings_button, _contact_button, _quit_button])
	UiMotion.breathe.call_deferred(_title)


func _open(scene_path: String) -> void:
	get_tree().change_scene_to_file(scene_path)


func _quit() -> void:
	get_tree().quit()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		_quit()
