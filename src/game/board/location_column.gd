class_name LocationColumn
extends PanelContainer
## ستون یک سنگر: کارت‌های حریف (بالا)، کاشی طاق‌دار سنگر با نام و دو لوزی قدرت، کارت‌های بازیکن (پایین).

## شناسه‌ی سنگر در data/locations؛ نامش را Board از ContentDb می‌گذارد.
@export var location_id: String = ""

@onready var opponent_side: LocationSide = %OpponentSide
@onready var player_side: LocationSide = %PlayerSide
@onready var opponent_power: Label = %OpponentPower
@onready var player_power: Label = %PlayerPower
@onready var _name_label: Label = %NameLabel
@onready var _tile_art: ColorRect = %TileArt


const PREVIEW_COLOR: Color = Color(1.0, 0.86, 0.45)

var _mine: int = 0
var _theirs: int = 0


func _ready() -> void:
	_tile_art.material = LocationLook.tile_material("")
	opponent_side.power_changed.connect(_show_power.bind(opponent_power))
	player_side.power_changed.connect(_show_power.bind(player_power))
	_show_power(0, opponent_power)
	_show_power(0, player_power)


## نام سنگر؛ shown_id شناسه‌ی سنگر رو‌شده است (خالی = پنهان) و منظره‌ی کاشی را عوض می‌کند.
func set_location_name(name_fa: String, shown_id: String = "") -> void:
	_name_label.text = name_fa
	if _tile_art.get_meta("shown_id", "") == shown_id:
		return
	_tile_art.set_meta("shown_id", shown_id)
	_tile_art.material = LocationLook.tile_material(shown_id)
	if not shown_id.is_empty():
		var tween: Tween = create_tween()
		tween.tween_method(_set_flash, 1.0, 0.0, 0.6)


func _set_flash(value: float) -> void:
	(_tile_art.material as ShaderMaterial).set_shader_parameter("flash", value)


## مجموع قدرت از موتور (با پیوند دوره و کارت‌های پنهان)؛ جایگزین جمع ساده‌ی کارت‌ها.
func show_totals(mine: int, theirs: int) -> void:
	_mine = mine
	_theirs = theirs
	_show_power(mine, player_power)
	_show_power(theirs, opponent_power)
	(_tile_art.material as ShaderMaterial).set_shader_parameter("lead", signf(mine - theirs))


## آخرین مجموع‌های موتور را دوباره نشان می‌دهد.
func restore_totals() -> void:
	show_totals(_mine, _theirs)


## پیش‌نمایش پس از کارت‌های در انتظار: عدد تازه به رنگ طلایی؛ فقط وقتی عدد فرق کند.
func show_preview(mine: int, theirs: int) -> void:
	_show_power(mine, player_power, _mine)
	_show_power(theirs, opponent_power, _theirs)


func _show_power(total: int, label: Label, now: int = -1) -> void:
	label.text = Fa.digits(total)
	var preview: bool = now >= 0 and now != total
	label.add_theme_color_override("font_color", PREVIEW_COLOR if preview else Color.WHITE)
