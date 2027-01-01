class_name TalesScreen
extends SubScreen
## «قصه‌های شب»: قصه‌های دنباله‌دار شاهنامه؛ هر روز با مأموریت‌های روزانه یک شب باز می‌شود.

const PATH: String = "res://scenes/story/tales_screen.tscn"
const ROW_HEIGHT: float = 92.0
const LOCKED: Color = Color(0.5, 0.52, 0.64)
const COVER_HEIGHT: float = 210.0

var save: SaveData
var save_path: String = ""
var now: int = -1
var reader: TaleReader

@onready var _list: VBoxContainer = %List
@onready var _status: Label = %StatusLabel
@onready var _back: Button = %BackButton
@onready var _scroll: ScrollContainer = %Scroll


func _ready() -> void:
	TapScroll.pass_through(get_node("%Scroll") as ScrollContainer)
	_reload()
	_back.pressed.connect(go_back)
	UiMotion.add_press_bounce(_back)
	_build()
	UiMotion.play_intro([%Title, _status, _scroll, _back])


func _reload() -> void:
	save = PlayerData.load(save_path)
	Missions.ensure(save.missions, now if now >= 0 else GameClock.now(), int(save.player.rng.state))


## جمله‌ای که می‌گوید شب بعد کی باز می‌شود.
static func unlock_text(missions: Dictionary) -> String:
	var left: int = Tales.left_today(missions)
	if left < 0:
		return TranslationServer.translate("TALES_TOMORROW")
	return TranslationServer.translate("TALES_LEFT_FMT") % Fa.digits(maxi(left, 1))


func _build() -> void:
	for c: Node in _list.get_children():
		_list.remove_child(c)
		c.queue_free()
	var opened: int = int(Tales.state(save.missions)["open"])
	var read: int = int(Tales.state(save.missions)["read"])
	_status.text = "TALES_ALL_READ" if read >= TaleBook.total() else ("TALES_READY" if Tales.has_unread(save.missions, TaleBook.total()) else unlock_text(save.missions))
	if opened > 0:
		_list.add_child(ArtRow.new()) # قصه‌ها با نقاشی خودشان
	var first: int = 0
	for tale: Dictionary in TaleBook.tales():
		var nights: Array = tale["nights"]
		_list.add_child(_cover(tale, opened > first))
		if opened > first:
			for i: int in nights.size():
				if first + i > opened:
					break # فقط یک شبِ بسته پیداست؛ بقیه‌ی نام‌ها قصه را لو می‌دهند
				_list.add_child(_row(first + i, nights[i], first + i < opened, first + i < read))
				if first + i == opened and read >= opened:
					_list.add_child(_gem_button())
		first += nights.size()


func _cover(tale: Dictionary, started: bool) -> Control:
	var frame: PanelContainer = PanelContainer.new()
	frame.custom_minimum_size = Vector2(0, COVER_HEIGHT)
	frame.clip_contents = true
	var art: TextureRect = TextureRect.new()
	art.texture = ArtPacks.texture(TaleReader.ART_DIR + str(tale["cover"]))
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	art.modulate = Color(0.72, 0.7, 0.8) if started else Color(0.26, 0.25, 0.36)
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.add_child(art)
	var texts: VBoxContainer = VBoxContainer.new()
	texts.alignment = BoxContainer.ALIGNMENT_CENTER
	var title: Label = StoryDialogue.label(52, StoryDialogue.GOLD if started else LOCKED)
	title.text = tale["title"]
	var source: Label = StoryDialogue.label(26, StoryDialogue.CREAM if started else LOCKED)
	source.text = tale["source"] if started else tr("TALES_LOCKED_TALE")
	texts.add_child(title)
	texts.add_child(source)
	frame.add_child(texts)
	return frame


func _row(night: int, info: Dictionary, unlocked: bool, was_read: bool) -> Button:
	var b: Button = Button.new()
	b.name = "Night%d" % night
	b.custom_minimum_size = Vector2(0, ROW_HEIGHT)
	b.add_theme_font_override("font", StoryDialogue.FONT)
	b.add_theme_font_size_override("font_size", 34)
	b.text = tr("TALES_NIGHT_TITLE_FMT") % [Fa.digits(TaleBook.at(night)["number"]), info["title"]]
	if not unlocked:
		b.text = "%s\n%s" % [b.text, unlock_text(save.missions)]
		b.add_theme_font_size_override("font_size", 26)
		b.add_theme_color_override("font_disabled_color", LOCKED)
		b.disabled = true
		return b
	b.theme_type_variation = &"" if was_read else &"PrimaryButton"
	b.pressed.connect(read_night.bind(night))
	UiMotion.add_press_bounce(b)
	UiMotion.nudge(b, not was_read)
	return b


## «همین حالا بخوان»: فقط وقتی همه‌ی شب‌های باز خوانده شده باشد.
func _gem_button() -> Button:
	var b: Button = Button.new()
	b.name = "BuyNight"
	b.custom_minimum_size = Vector2(0, 76)
	b.add_theme_font_override("font", StoryDialogue.FONT)
	b.add_theme_font_size_override("font_size", 30)
	b.text = tr("TALES_BUY_FMT") % Fa.digits(Tales.NIGHT_GEMS)
	b.pressed.connect(_buy_night)
	UiMotion.add_press_bounce(b)
	return b


func _buy_night() -> void:
	_reload() # شاید خریدی تازه بازیابی یا روز عوض شده باشد
	var fail: String = Tales.buy_next(save.missions, save.player, TaleBook.total())
	if fail == "no_gems":
		Sfx.play("error")
		_status.text = tr("TALES_NO_GEMS_FMT") % [Fa.digits(Tales.NIGHT_GEMS), Fa.digits(save.player.gems)]
		return
	if fail != "" or PlayerData.save(save, save_path) != OK:
		return
	Sfx.play("gem")
	_build()
	read_night(int(Tales.state(save.missions)["open"]) - 1)


func read_night(night: int) -> void:
	if reader != null and is_instance_valid(reader) and not reader.is_queued_for_deletion():
		return
	Sfx.play("select")
	var opened: int = int(Tales.state(save.missions)["open"])
	reader = TaleReader.open(self, night, night + 1 < opened, unlock_text(save.missions))
	reader.finished.connect(_on_finished.bind(night))
	reader.next_wanted.connect(func() -> void:
		reader = null
		read_night(night + 1))


func _on_finished(completed: bool, night: int) -> void:
	if not completed:
		return
	_reload() # شاید خریدی تازه بازیابی یا روز عوض شده باشد
	Tales.mark_read(save.missions, night)
	PlayerData.save(save, save_path)
	_build()


func go_back() -> void:
	if reader != null and is_instance_valid(reader) and not reader._done:
		reader.finish(false)
		return
	super()
