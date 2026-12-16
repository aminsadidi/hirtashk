extends Control
## منوی اصلی بازی.

const STORY_SCENE: String = "res://scenes/story/story_map.tscn"
const COLLECTION_SCENE: String = "res://scenes/collection/collection_screen.tscn"
const CHESTS_SCENE: String = "res://scenes/chests/chests_screen.tscn"
const BOARD_SCENE: String = "res://scenes/board/board.tscn"
const SETTINGS_SCENE: String = "res://scenes/menu/settings_menu.tscn"
const CONTACT_SCENE: String = "res://scenes/menu/contact_screen.tscn"

@onready var _title: Label = %Title
@onready var _subtitle: Label = %Subtitle
@onready var _story_button: Button = %StoryButton
@onready var _play_button: Button = %PlayButton
@onready var _collection_button: Button = %CollectionButton
@onready var _chests_button: Button = %ChestsButton
@onready var _settings_button: Button = %SettingsButton
@onready var _contact_button: Button = %ContactButton
@onready var _quit_button: Button = %QuitButton


func _ready() -> void:
	SettingsStore.load_from().apply()
	_story_button.pressed.connect(_open.bind(STORY_SCENE))
	_play_button.pressed.connect(_quick_match)
	_collection_button.pressed.connect(_open.bind(COLLECTION_SCENE))
	_chests_button.pressed.connect(_open.bind(CHESTS_SCENE))
	_settings_button.pressed.connect(_open.bind(SETTINGS_SCENE))
	_contact_button.pressed.connect(_open.bind(CONTACT_SCENE))
	_quit_button.pressed.connect(_quit)
	for button: Button in [_story_button, _play_button, _collection_button, _chests_button, _settings_button, _contact_button, _quit_button]:
		UiMotion.add_press_bounce(button)
	UiMotion.play_intro([_title, _subtitle, _story_button, _play_button, _collection_button, _chests_button, _settings_button, _contact_button, _quit_button])
	UiMotion.breathe.call_deferred(_title)


## بازی سریع: حالت داستانی خاموش می‌شود.
func _quick_match() -> void:
	StoryRun.current_khan = -1
	_open(BOARD_SCENE)


func _open(scene_path: String) -> void:
	get_tree().change_scene_to_file(scene_path)


func _quit() -> void:
	get_tree().quit()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		_quit()
