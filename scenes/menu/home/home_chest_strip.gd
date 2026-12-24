class_name HomeChestStrip
extends HBoxContainer
## چهار جای جایزه پایین خانه: خالی، قفل، در حال باز شدن (با زمان) یا آماده.

signal chest_pressed(index: int)

const TILE_SIZE: Vector2 = Vector2(0, 196)
const ART_SIZE: Vector2 = Vector2(126, 114)

## هر خانه: {button, art, caption, state, dot, plaque}
var tiles: Array[Dictionary] = []


func _init() -> void:
	name = "ChestStrip"
	add_theme_constant_override("separation", 10)
	for i: int in ChestSlots.SIZE:
		var tile: Button = Button.new()
		tile.name = "Chest%d" % i
		tile.custom_minimum_size = TILE_SIZE
		tile.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tile.pressed.connect(chest_pressed.emit.bind(i))
		UiMotion.add_press_bounce(tile)
		var plaque: Plaque = Plaque.attach(tile, Plaque.Kind.LAPIS, {"niche": 1.0, "motif_size": 32.0, "inner_line": 0.0})
		var art: RewardArt = RewardArt.make(ART_SIZE)
		art.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		var caption: Label = HomeUi.label("", 25, Color.WHITE)
		caption.add_theme_font_override("font", HomeUi.TITLE_FONT)
		caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		var state: Label = HomeUi.label("", 22, Color.WHITE)
		state.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		var inner: VBoxContainer = VBoxContainer.new()
		inner.alignment = BoxContainer.ALIGNMENT_CENTER
		inner.add_theme_constant_override("separation", -6)
		inner.add_child(art)
		inner.add_child(caption)
		inner.add_child(state)
		HomeUi.button_content(tile, [inner])
		inner.offset_bottom = -16
		var dot: Control = HomeUi.dot(tile)
		add_child(tile)
		tiles.append({"button": tile, "art": art, "caption": caption, "state": state, "dot": dot, "plaque": plaque})


func refresh(chests: ChestSlots, t: int) -> void:
	for i: int in ChestSlots.SIZE:
		var tile: Dictionary = tiles[i]
		var status: String = chests.status(i, t)
		var type: String = chests.slots[i]["type"] if status != "empty" else ""
		(tile["art"] as RewardArt).show_reward(type, status)
		var caption: Label = tile["caption"]
		var state: Label = tile["state"]
		var button: Button = tile["button"]
		(tile["dot"] as Control).visible = status == "ready"
		match status:
			"empty":
				caption.text = tr("HOME_CHEST_EMPTY")
				state.text = " "
				caption.add_theme_color_override("font_color", HomeUi.GREY)
			"locked":
				caption.text = RewardArt.title(type)
				state.text = tr("HOME_CHEST_LOCKED")
				caption.add_theme_color_override("font_color", RewardArt.color_of(type))
				state.add_theme_color_override("font_color", Color.WHITE)
			"unlocking":
				caption.text = RewardArt.title(type)
				state.text = format_time(chests.seconds_left(i, t))
				caption.add_theme_color_override("font_color", RewardArt.color_of(type))
				state.add_theme_color_override("font_color", HomeUi.TEAL)
			_:
				caption.text = RewardArt.title(type)
				state.text = tr("HOME_CHEST_READY")
				caption.add_theme_color_override("font_color", RewardArt.color_of(type))
				state.add_theme_color_override("font_color", HomeUi.GOLD)
		var ready: bool = status == "ready"
		(tile["plaque"] as Plaque).set_kind(Plaque.Kind.READY if ready else (Plaque.Kind.TRAY if status == "empty" else Plaque.Kind.LAPIS))
		UiMotion.nudge(button, ready)


## زمان مثل «۰۲:۳۴:۱۰».
static func format_time(seconds: int) -> String:
	@warning_ignore("integer_division")
	return Fa.digits("%02d:%02d:%02d" % [seconds / 3600, seconds / 60 % 60, seconds % 60])
