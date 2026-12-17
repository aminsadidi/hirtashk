class_name ResultScreen
extends Control
## صفحه‌ی نتیجه‌ی مسابقه: عنوان، دلیل، گرو، قدرت هر سنگر و دکمه‌های بعدی.

## بازیکن «دوباره» را زد.
signal again_pressed
## بازیکن «منوی اصلی» را زد.
signal menu_pressed

const TITLES: Dictionary = {"win": "RESULT_WIN", "loss": "RESULT_LOSS", "draw": "RESULT_DRAW"}
const REASONS: Dictionary = {
	"locations": "RESULT_REASON_LOCATIONS",
	"total": "RESULT_REASON_TOTAL",
	"draw": "RESULT_REASON_DRAW",
	"retreat": "RESULT_REASON_RETREAT",
}
const CHEST_NAMES: Dictionary = {"wood": "CHEST_WOOD", "silver": "CHEST_SILVER", "gold": "CHEST_GOLD"}

@onready var _title: Label = %TitleLabel
@onready var _reason: Label = %ReasonLabel
@onready var _stake: Label = %StakeLabel
@onready var _rows: VBoxContainer = %Rows
@onready var _chest: Label = %ChestLabel
@onready var _again: Button = %AgainButton
@onready var _menu: Button = %MenuButton


func _ready() -> void:
	z_index = 100 # روی کارت‌های دست
	_chest.resized.connect(func() -> void: _chest.pivot_offset = _chest.size / 2.0)
	_again.pressed.connect(again_pressed.emit)
	_menu.pressed.connect(menu_pressed.emit)
	UiMotion.add_press_bounce(_again)
	UiMotion.add_press_bounce(_menu)


## «win» / «loss» / «draw» از دید بازیکن ۰.
static func outcome(state: MatchState) -> String:
	if state.winner == MatchState.DRAW or state.winner < 0: # بدون نتیجه مثل مساوی نشان داده می‌شود
		return "draw"
	return "win" if state.winner == 0 else "loss"


## برچسب دکمه‌ی دوم (مثلاً «نقشه» در بازی داستانی).
func set_menu_label(text: String) -> void:
	_menu.text = text


## عنوان، دلیل (برای عقب‌نشینی هم‌جهت با برنده) و خلاصه‌ی سنگرها را از وضعیت پایانی می‌چیند.
func show_result(state: MatchState) -> void:
	var kind: String = outcome(state)
	_title.text = tr(TITLES[kind])
	var reason: String = tr(REASONS.get(state.end_reason, ""))
	if state.end_reason == "retreat" and kind == "win":
		reason = tr("RESULT_REASON_RETREAT_OPP")
	elif state.end_reason == "retreat":
		reason = tr("RESULT_REASON_RETREAT_ME")
	_reason.text = reason
	_stake.text = tr("BOARD_STAKE_FMT") % Fa.digits(state.stake)
	for child: Node in _rows.get_children():
		child.queue_free()
	for i: int in state.locations.size():
		_rows.add_child(_make_row(state, i))
	show()
	var items: Array[Control] = [_title, _reason, _stake, _rows, _again, _menu]
	UiMotion.play_intro(items)


## اگر صندوقی افتاده (type = wood / silver / gold) پیامش با یک جهش کوچک نشان داده می‌شود؛ "" یعنی هیچ.
func show_chest(type: String) -> void:
	if not CHEST_NAMES.has(type):
		_chest.hide()
		return
	_chest.text = tr("RESULT_CHEST_FMT") % tr(CHEST_NAMES[type])
	_chest.show()
	_chest.scale = Vector2(0.4, 0.4)
	_chest.create_tween().tween_property(_chest, "scale", Vector2.ONE, 0.5) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT).set_delay(0.4)


func _make_row(state: MatchState, loc: int) -> Label:
	var def_id: String = state.locations[loc].def_id
	var loc_name: String = (state.db.locations[def_id] as LocationDef).name_fa if state.locations[loc].revealed else tr("COMMON_HIDDEN_NAME")
	var mine: int = RulesEngine.location_power(state, loc, 0)
	var theirs: int = RulesEngine.location_power(state, loc, 1)
	var label: Label = Label.new()
	label.theme_type_variation = &"ValueLabel"
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.text = tr("RESULT_ROW_FMT") % [loc_name, Fa.digits(mine), Fa.digits(theirs)]
	return label
