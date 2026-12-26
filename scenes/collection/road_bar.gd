class_name RoadBar
extends PanelContainer
## نوار باریک «راه ارتقا» بالای کارت‌ها: چند قدم تا جایزه‌ی بعد؛ وقتی رسید، دکمه‌ی «بگیر».

signal take_pressed

const FILL: Color = Color(0.98, 0.76, 0.3)
const TITLE_KEYS: Dictionary = {"card": "ROAD_PRIZE_CARD", "coins": "ROAD_PRIZE_COINS", "gems": "ROAD_PRIZE_GEMS"}

var title: Label
var bar: ProgressBar
var take: Button


func _init() -> void:
	name = "RoadBar"
	var frame: StyleBoxFlat = HomeUi.box(HomeUi.CALM, HomeUi.CALM_EDGE, 20, 2)
	frame.content_margin_top = 12
	frame.content_margin_bottom = 14
	add_theme_stylebox_override("panel", frame)
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	add_child(row)
	var side: VBoxContainer = VBoxContainer.new()
	side.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	side.alignment = BoxContainer.ALIGNMENT_CENTER
	side.add_theme_constant_override("separation", 8)
	row.add_child(side)
	title = HomeUi.label("", 27, HomeUi.CREAM)
	side.add_child(title)
	bar = ProgressBar.new()
	bar.show_percentage = false
	bar.custom_minimum_size = Vector2(0, 18)
	bar.add_theme_stylebox_override("background", CardCell.bar_back())
	bar.add_theme_stylebox_override("fill", CardCell.round_style(FILL))
	side.add_child(bar)
	take = Button.new()
	take.name = "RoadTake"
	take.text = "ROAD_TAKE"
	take.theme_type_variation = &"PrimaryButton"
	take.custom_minimum_size = Vector2(150, 68)
	take.add_theme_font_size_override("font_size", 30)
	take.pressed.connect(take_pressed.emit)
	UiMotion.add_press_bounce(take)
	row.add_child(take)


func refresh(missions: Dictionary, p: Profile) -> void:
	var at: Dictionary = UpgradeRoad.next(missions, p)
	var prize: String = tr(TITLE_KEYS[at["kind"]])
	title.text = tr("ROAD_READY_FMT") % prize if at["ready"] else tr("ROAD_LEFT_FMT") % [Fa.digits(int(at["need"]) - int(at["done"])), prize]
	bar.max_value = at["need"]
	bar.value = at["done"]
	take.visible = at["ready"]
