class_name DailyPopup
extends Control
## پنجره‌ی جایزه‌ی روزانه: شش روز در دو ردیف سه‌تایی و روز هفتم (جایزه‌ی بزرگ) پهن زیرشان.
## چیدمان ثابتش در main_menu.tscn است.

## جایزه گرفته و ذخیره شد.
signal claimed(save: SaveData)

const GRAND_EDGE: Color = Color(1.0, 0.78, 0.35, 0.85)
const GRAND_CHEST: Vector2 = Vector2(208, 160)

## مسیر ذخیره و ساعت را خانه می‌دهد.
var save_path: String = ""
var clock: Callable = GameClock.now
## روزی که جایزه‌اش پیشنهاد شده؛ بازی شاید شب تا صبح باز بماند.
var offered_day: int = -1

var _claimed: bool = false
var _grand_prize: Control

@onready var _panel: PanelContainer = %Panel
@onready var _days: GridContainer = %Days
@onready var _result: Label = %Result
@onready var _button: Button = %ClaimButton


func _ready() -> void:
	_button.pressed.connect(_on_button)
	UiMotion.add_press_bounce(_button)


## فقط بعد از آموزش و وقتی جایزه‌ی امروز هنوز گرفته نشده.
func offer(save: SaveData) -> void:
	var t: int = clock.call()
	if not SaveStore.load_from(save_path).tutorial_done or not DailyLogin.can_claim(save, t):
		return
	offered_day = DayClock.day_of(t)
	_clear()
	var today: int = DailyLogin.next_streak(save, t)
	_days.columns = 3
	for i: int in DailyLogin.CYCLE - 1:
		_days.add_child(_day_cell(i + 1, today))
	_add_grand_prize(today)
	show()
	UiMotion.play_intro([_panel])


## خانه‌های پنجره‌ی دیروز برداشته می‌شوند تا پنجره‌ی امروز از نو ساخته شود.
func _clear() -> void:
	_claimed = false
	for cell: Node in _days.get_children() + ([_grand_prize] if _grand_prize != null else []):
		cell.get_parent().remove_child(cell)
		cell.queue_free()
	_grand_prize = null
	_days.show()
	_result.hide()
	_button.text = "DAILY_CLAIM"


## روز آخر (صندوق) جایزه‌ی بزرگ است: ردیف پهن جدا زیر جدول، با قاب طلایی.
func _add_grand_prize(today: int) -> void:
	_grand_prize = _day_cell(DailyLogin.CYCLE, today)
	_grand_prize.name = "GrandPrize"
	var style: StyleBoxFlat = _grand_prize.get_theme_stylebox("panel") as StyleBoxFlat
	if today != DailyLogin.CYCLE:
		style.border_color = GRAND_EDGE
		style.set_border_width_all(3)
	var chest: Control = _grand_prize.get_child(0).get_child(1) as Control
	chest.custom_minimum_size = GRAND_CHEST
	(chest as RewardArt).show_reward(DailyLogin.CHEST_TYPE, "ready")
	var parent: Node = _days.get_parent()
	parent.add_child(_grand_prize)
	parent.move_child(_grand_prize, _days.get_index() + 1)
	_grand_prize.owner = owner


func _day_cell(day: int, today: int) -> Control:
	var last: bool = day == DailyLogin.CYCLE
	var amount: String = RewardArt.title(DailyLogin.CHEST_TYPE) if last else tr("DAILY_COINS_FMT") % Fa.digits(DailyLogin.COINS[day - 1])
	var state: String = "claimed" if day < today else ("today" if day == today else "later")
	return RewardTile.make(tr("DAILY_DAY_FMT") % Fa.digits(day), amount, DailyLogin.CHEST_TYPE if last else "", state)


func _on_button() -> void:
	if _claimed:
		hide()
		return
	var save: SaveData = PlayerData.load(save_path) # شاید هنگام باز بودن پنجره خریدی بازیابی یا ساعت درست شده باشد
	var result: Dictionary = DailyLogin.claim(save, clock.call())
	if result.is_empty():
		hide()
		return
	PlayerData.save(save, save_path)
	_claimed = true
	Sfx.play("reward")
	_days.hide()
	_grand_prize.hide()
	_result.text = _result_text(result)
	claimed.emit(save)
	_result.show()
	_button.text = tr("CHESTS_GREAT")


func _result_text(result: Dictionary) -> String:
	if result["chest"] != "":
		return tr("DAILY_GOT_CHEST_FMT") % RewardArt.title(result["chest"])
	if result["chest_full"]:
		return tr("DAILY_CHEST_FULL_FMT") % Fa.digits(result["coins"])
	return tr("DAILY_GOT_COINS_FMT") % Fa.digits(result["coins"])
