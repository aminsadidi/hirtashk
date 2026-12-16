class_name ResultScreen
extends Control
## صفحه‌ی نتیجه‌ی مسابقه: عنوان، دلیل، گرو، قدرت هر سنگر و دکمه‌های بعدی.

## بازیکن «دوباره» را زد.
signal again_pressed
## بازیکن «منوی اصلی» را زد.
signal menu_pressed

const TITLES: Dictionary = {"win": "پیروزی!", "loss": "شکست", "draw": "مساوی"}
const REASONS: Dictionary = {
	"locations": "با سنگرهای بیشتر",
	"total": "با قدرت کل بیشتر",
	"draw": "مساوی در سنگرها و قدرت کل",
	"retreat": "با عقب‌نشینی",
}
const HIDDEN_NAME: String = "؟"

@onready var _title: Label = %TitleLabel
@onready var _reason: Label = %ReasonLabel
@onready var _stake: Label = %StakeLabel
@onready var _rows: VBoxContainer = %Rows
@onready var _again: Button = %AgainButton
@onready var _menu: Button = %MenuButton


func _ready() -> void:
	z_index = 100 # روی کارت‌های دست
	_again.pressed.connect(again_pressed.emit)
	_menu.pressed.connect(menu_pressed.emit)
	UiMotion.add_press_bounce(_again)
	UiMotion.add_press_bounce(_menu)


## «win» / «loss» / «draw» از دید بازیکن ۰.
static func outcome(state: MatchState) -> String:
	if state.winner == MatchState.DRAW:
		return "draw"
	return "win" if state.winner == 0 else "loss"


## برچسب دکمه‌ی دوم (مثلاً «نقشه» در بازی داستانی).
func set_menu_label(text: String) -> void:
	_menu.text = text


## عنوان، دلیل (برای عقب‌نشینی هم‌جهت با برنده) و خلاصه‌ی سنگرها را از وضعیت پایانی می‌چیند.
func show_result(state: MatchState) -> void:
	var kind: String = outcome(state)
	_title.text = TITLES[kind]
	var reason: String = REASONS.get(state.end_reason, "")
	if state.end_reason == "retreat" and kind == "win":
		reason = "با عقب‌نشینی حریف"
	elif state.end_reason == "retreat":
		reason = "با عقب‌نشینی تو"
	_reason.text = reason
	_stake.text = "گرو: ×" + Fa.digits(state.stake)
	for child: Node in _rows.get_children():
		child.queue_free()
	for i: int in state.locations.size():
		_rows.add_child(_make_row(state, i))
	show()
	var items: Array[Control] = [_title, _reason, _stake, _rows, _again, _menu]
	UiMotion.play_intro(items)


func _make_row(state: MatchState, loc: int) -> Label:
	var def_id: String = state.locations[loc].def_id
	var loc_name: String = (state.db.locations[def_id] as LocationDef).name_fa if state.locations[loc].revealed else HIDDEN_NAME
	var mine: int = RulesEngine.location_power(state, loc, 0)
	var theirs: int = RulesEngine.location_power(state, loc, 1)
	var label: Label = Label.new()
	label.theme_type_variation = &"ValueLabel"
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.text = "%s: تو %s، حریف %s" % [loc_name, Fa.digits(mine), Fa.digits(theirs)]
	return label
