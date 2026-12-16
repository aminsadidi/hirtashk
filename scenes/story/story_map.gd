extends SubScreen
## نقشه‌ی داستان: هفت خوان از پایین (۱) تا بالا (۷، دیو سپید)؛ خوان باز با لمس، معرفی و «نبرد».

const BOARD_SCENE: String = "res://scenes/board/board.tscn"
const BOSS: int = 7
const TEAL: Color = Color(0.6, 1.0, 0.92)

## پیشرفت بازیکن؛ اگر پیش از ورود به صحنه ست نشود از فایل ذخیره خوانده می‌شود.
var save: SaveData
var story: StoryData
var khan_buttons: Array[Button] = []
var _selected: int = 0

@onready var _title: Label = %Title
@onready var _age: Label = %Age
@onready var _path: VBoxContainer = %Path
@onready var _back: Button = %BackButton
@onready var _overlay: Control = %Overlay
@onready var _panel: PanelContainer = %Panel
@onready var _intro_title: Label = %IntroTitle
@onready var _intro_text: Label = %IntroText
@onready var _win_text: Label = %WinText
@onready var _fight: Button = %FightButton
@onready var _close: Button = %CloseButton


func _ready() -> void:
	if save == null:
		save = SaveStore.load_from(StoryRun.save_path)
	story = StoryData.load_chapter()
	_title.text = story.title_fa
	_age.text = tr("STORY_AGE_FMT") % tr(HirtashkAge.key(save.wins, save.story_khan))
	_build_path()
	_back.pressed.connect(go_back)
	_fight.pressed.connect(_start_khan)
	_close.pressed.connect(_overlay.hide)
	for b: Button in [_back, _fight, _close]:
		UiMotion.add_press_bounce(b)
	var items: Array[Control] = [_title]
	items.append_array(khan_buttons)
	items.append(_back)
	UiMotion.play_intro(items)


## خوان ۷ بالاتر است، پس بچه‌ها به ترتیب معکوس اضافه می‌شوند.
func _build_path() -> void:
	for n: int in range(BOSS, 0, -1):
		var b: Button = Button.new()
		b.name = "Khan%d" % n
		b.custom_minimum_size = Vector2(0, 132 if n == BOSS else 92)
		b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER if n != BOSS else Control.SIZE_FILL
		if n != BOSS:
			b.custom_minimum_size.x = 560
		_style(b, n)
		b.pressed.connect(_open_intro.bind(n))
		UiMotion.add_press_bounce(b)
		_path.add_child(b)
	khan_buttons.clear()
	for n: int in range(1, BOSS + 1):
		khan_buttons.append(_path.get_node("Khan%d" % n) as Button)


func _style(b: Button, n: int) -> void:
	var title: String = str(story.khans[n - 1]["title_fa"]) if story.khans.size() >= n else ""
	b.text = "%s  %s" % [Fa.digits(n), title]
	if n == BOSS:
		b.add_theme_font_size_override("font_size", 56)
	b.disabled = not StoryData.is_unlocked(n, save)
	if n <= save.story_khan:
		b.modulate = TEAL
		b.text += "  ✓"
	elif n == save.story_khan + 1:
		b.theme_type_variation = &"PrimaryButton"


func _open_intro(n: int) -> void:
	_selected = n
	var k: Dictionary = story.khans[n - 1]
	_intro_title.text = tr("STORY_KHAN_FMT") % [Fa.digits(n), str(k["title_fa"])]
	_intro_text.text = str(k["intro_fa"])
	_win_text.text = str(k["win_fa"]) if n <= save.story_khan else ""
	_win_text.visible = n <= save.story_khan
	_overlay.show()
	UiMotion.play_intro([_panel])


func _start_khan() -> void:
	StoryRun.current_khan = _selected
	get_tree().change_scene_to_file(BOARD_SCENE)


## وقتی معرفی باز است، برگشت فقط آن را می‌بندد.
func go_back() -> void:
	if _overlay.visible:
		_overlay.hide()
	else:
		super()
