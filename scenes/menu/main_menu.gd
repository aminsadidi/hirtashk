extends Control
## منوی اصلی بازی.

const STORY_SCENE: String = "res://scenes/story/story_map.tscn"
const COLLECTION_SCENE: String = "res://scenes/collection/collection_screen.tscn"
const CHESTS_SCENE: String = "res://scenes/chests/chests_screen.tscn"
const SHOP_SCENE: String = "res://scenes/shop/shop_screen.tscn"
const BOARD_SCENE: String = "res://scenes/board/board.tscn"
const MISSIONS_SCENE: String = "res://scenes/missions/missions_screen.tscn"
const TUTORIAL_SCENE: String = "res://scenes/tutorial/tutorial.tscn"
const SETTINGS_SCENE: String = "res://scenes/menu/settings_menu.tscn"
const MATCHMAKING_SCENE: String = "res://scenes/online/matchmaking.tscn"
const CONTACT_SCENE: String = "res://scenes/menu/contact_screen.tscn"

@onready var _title: Label = %Title
@onready var _subtitle: Label = %Subtitle
@onready var _story_button: Button = %StoryButton
@onready var _play_button: Button = %PlayButton
@onready var _online_button: Button = %OnlineButton
@onready var _collection_button: Button = %CollectionButton
@onready var _chests_button: Button = %ChestsButton
@onready var _shop_button: Button = %ShopButton
@onready var _missions_button: Button = %MissionsButton
@onready var _tutorial_button: Button = %TutorialButton
@onready var _event_label: Label = %EventLabel
@onready var _settings_button: Button = %SettingsButton
@onready var _contact_button: Button = %ContactButton
@onready var _quit_button: Button = %QuitButton


## مسیر ذخیره و زمان (ثانیه‌ی یونیکس، منفی = ساعت سیستم)؛ تست‌ها عوض می‌کنند.
var save_path: String = StoryRun.save_path
var now: int = -1


func _ready() -> void:
	SettingsStore.load_from().apply()
	_story_button.pressed.connect(_open_story)
	_play_button.pressed.connect(_quick_match)
	_online_button.pressed.connect(_open.bind(MATCHMAKING_SCENE))
	_online_button.disabled = OnlineClient.server_url().is_empty()
	if _online_button.disabled:
		_online_button.text = tr("MENU_ONLINE_SOON")
	_collection_button.pressed.connect(_open.bind(COLLECTION_SCENE))
	_chests_button.pressed.connect(_open.bind(CHESTS_SCENE))
	_shop_button.pressed.connect(_open.bind(SHOP_SCENE))
	_missions_button.pressed.connect(_open.bind(MISSIONS_SCENE))
	_tutorial_button.pressed.connect(_open.bind(TUTORIAL_SCENE))
	_settings_button.pressed.connect(_open.bind(SETTINGS_SCENE))
	_contact_button.pressed.connect(_open.bind(CONTACT_SCENE))
	_quit_button.pressed.connect(_quit)
	for button: Button in [_story_button, _play_button, _online_button, _collection_button, _chests_button, _shop_button, _missions_button, _tutorial_button, _settings_button, _contact_button, _quit_button]:
		UiMotion.add_press_bounce(button)
	_event_label.text = event_text()
	UiMotion.play_intro([_title, _subtitle, _story_button, _play_button, _online_button, _collection_button, _chests_button, _shop_button, _missions_button, _tutorial_button, _settings_button, _contact_button, _quit_button])
	UiMotion.breathe.call_deferred(_title)


## «رویداد هفته: دماوند — +۲۰ سکه برای برد»
func event_text() -> String:
	var t: int = now if now >= 0 else int(Time.get_unix_time_from_system())
	var db: ContentDb = PlayerData.content()
	var loc: LocationDef = db.locations[WeeklyEvent.location_for(t, db)]
	return tr("MENU_EVENT_FMT") % [loc.name_fa, Fa.digits(WeeklyEvent.BONUS_COINS)]


## بار اول (آموزش دیده نشده) داستان با آموزش شروع می‌شود.
func _open_story() -> void:
	_open(_story_target())


func _story_target() -> String:
	return STORY_SCENE if SaveStore.load_from(save_path).tutorial_done else TUTORIAL_SCENE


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
