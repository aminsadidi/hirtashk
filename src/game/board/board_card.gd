class_name BoardCard
extends Card
## کارت آزمایشی بدون تصویر: نام، هزینه‌ی فرّ و قدرت با برچسب نمایش داده می‌شود.

@onready var _name_label: Label = %NameLabel
@onready var _cost_label: Label = %CostLabel
@onready var _power_label: Label = %PowerLabel


## متن‌ها را از card_info پر می‌کند (ارقام فارسی).
func show_info() -> void:
	_name_label.text = card_info.get("name_fa", "")
	_cost_label.text = Fa.digits(card_info.get("cost", 0))
	_power_label.text = Fa.digits(card_info.get("power", 0))


## قدرت نمایش‌داده‌شده را عوض می‌کند.
func set_power(power: int) -> void:
	card_info["power"] = power
	_power_label.text = Fa.digits(power)
