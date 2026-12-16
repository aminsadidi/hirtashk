class_name LocationColumn
extends PanelContainer
## ستون یک سنگر: نام، سمت حریف (بالا) و سمت بازیکن (پایین) با مجموع قدرت هر سمت.

## شناسه‌ی سنگر در data/locations؛ نامش را Board از ContentDb می‌گذارد.
@export var location_id: String = ""

@onready var opponent_side: LocationSide = %OpponentSide
@onready var player_side: LocationSide = %PlayerSide
@onready var opponent_power: Label = %OpponentPower
@onready var player_power: Label = %PlayerPower
@onready var _name_label: Label = %NameLabel


func _ready() -> void:
	opponent_side.power_changed.connect(_show_power.bind(opponent_power))
	player_side.power_changed.connect(_show_power.bind(player_power))
	_show_power(0, opponent_power)
	_show_power(0, player_power)


func set_location_name(name_fa: String) -> void:
	_name_label.text = name_fa


## مجموع قدرت از موتور (با پیوند دوره و کارت‌های پنهان)؛ جایگزین جمع ساده‌ی کارت‌ها.
func show_totals(mine: int, theirs: int) -> void:
	_show_power(mine, player_power)
	_show_power(theirs, opponent_power)


func _show_power(total: int, label: Label) -> void:
	label.text = "قدرت: " + Fa.digits(total)
