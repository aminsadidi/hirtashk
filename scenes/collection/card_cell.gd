class_name CardCell
extends Button
## یک خانه‌ی شبکه‌ی کارت‌ها: چهره‌ی واقعی کارت، نوار نسخه‌ها تا ارتقای بعدی، سطح زیرش و قفل روی کارت به‌دست‌نیامده.

const RARITY_COLORS: Dictionary = {"common": Color(1, 0.96, 0.86), "rare": Color(0.55, 0.78, 1.0),
	"epic": Color(0.85, 0.65, 1.0), "legendary": Color(1, 0.8, 0.3)}
const FACE_SIZE: Vector2 = Vector2(100, 140)
const FACE_SCALE: float = 1.76
const TOP: float = 34.0 # سر پهلوانی که از کارت بیرون زده زیر لبه‌ی فهرست نماند
const BAR_SIZE: Vector2 = Vector2(176.0, 36.0)
const BAR_GAP: float = 16.0 # زیر سپر قدرت که از پایین کارت بیرون زده
const BAR_BACK: Color = Color(0.06, 0.07, 0.18, 0.95)
const BAR_EDGE: Color = Color(1.0, 0.8, 0.45, 0.55)
const COPIES_FILL: Color = Color(0.13, 0.5, 0.46)
const COPIES_READY: Color = Color(1.0, 0.8, 0.35)
const READY_TEXT: Color = Color(0.2, 0.1, 0.02)
const BAR_FONT: int = 23
const LOCK_SIZE: float = 60.0
## کارت قفل: کدر و خاکستری (چهره‌ی کارت دیده می‌شود تا بازیکن بداند چیست).
const LOCKED_FACE: Color = Color(0.5, 0.52, 0.62)
const BUTTON_STATES: Array[String] = ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]

var def: CardDef
var face: BoardCard
## نوار زیر کارت: سطح و نسخه‌ها، یا «ارتقا» وقتی آماده است.
var bar: ProgressBar
var level_label: Label
var copies_label: Label
var lock: PadlockIcon

static var _empty: StyleBoxEmpty = StyleBoxEmpty.new() # برای همه‌ی خانه‌ها یکی


## level: سطحی که چهره با آن ساخته می‌شود؛ digits_font: قلمی که رقم فارسی خوانا دارد.
func setup(card: CardDef, level: int, digits_font: Font) -> void:
	def = card
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for state: String in BUTTON_STATES:
		add_theme_stylebox_override(state, _empty)
	TapScroll.ignore_touch(self)
	face = make_face(self, FACE_SCALE, true)
	face.card_info = BoardCard.face_of(def, level)
	face.show_info()
	bar = ProgressBar.new()
	bar.show_percentage = false
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.size = BAR_SIZE
	bar.add_theme_stylebox_override("background", bar_back())
	add_child(bar)
	level_label = _bar_label(digits_font, HORIZONTAL_ALIGNMENT_RIGHT)
	copies_label = _bar_label(digits_font, HORIZONTAL_ALIGNMENT_LEFT)
	lock = PadlockIcon.new(LOCK_SIZE)
	add_child(lock)
	resized.connect(_place)


func _bar_label(font: Font, side: HorizontalAlignment) -> Label:
	var l: Label = HomeUi.label("", BAR_FONT, Color.WHITE)
	l.layout_direction = Control.LAYOUT_DIRECTION_LTR
	l.add_theme_font_override("font", font)
	l.horizontal_alignment = side
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	bar.add_child(l)
	l.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	l.offset_left = 14
	l.offset_right = -14
	return l


func _place() -> void:
	var bottom: float = TOP + FACE_SIZE.y * FACE_SCALE
	face.position = Vector2((size.x - FACE_SIZE.x * FACE_SCALE) / 2.0, TOP)
	bar.position = Vector2((size.x - BAR_SIZE.x) / 2.0, bottom + BAR_GAP)
	lock.position = Vector2((size.x - LOCK_SIZE) / 2.0, TOP + FACE_SIZE.y * FACE_SCALE * 0.5 - LOCK_SIZE / 2.0)


## چهره‌ی کارت درون یک میزبان؛ لمس را به میزبان می‌سپارد.
static func make_face(host: Control, face_scale: float, small: bool = false) -> BoardCard:
	var card: BoardCard = preload("res://scenes/board/board_card.tscn").instantiate()
	card.theme = preload("res://assets/theme/board_theme.tres")
	card.layout_direction = Control.LAYOUT_DIRECTION_LTR
	card.small_art = small
	host.add_child(card)
	ignore_mouse(card)
	if not card.is_node_ready(): # میزبان هنوز در درخت نیست: _ready کارت لمس را دوباره برای خودش می‌گیرد
		card.ready.connect(ignore_mouse.bind(card))
	card.can_be_interacted_with = false
	card.size = FACE_SIZE
	card.scale = Vector2.ONE * face_scale
	return card


static func ignore_mouse(node: Node) -> void:
	if node is Control:
		(node as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE
	for child: Node in node.get_children():
		ignore_mouse(child)


## زمینه‌ی لبه‌دار نوار نسخه‌ها؛ بی‌لبه، نوار خالی هم‌رنگ زمینه است و دیده نمی‌شود.
static func bar_back() -> StyleBoxFlat:
	var back: StyleBoxFlat = round_style(BAR_BACK)
	back.set_border_width_all(2)
	back.border_color = BAR_EDGE
	return back


static func round_style(color: Color) -> StyleBoxFlat:
	var s: StyleBoxFlat = StyleBoxFlat.new()
	s.bg_color = color
	s.set_corner_radius_all(13)
	return s


## وضعیت تازه‌ی کارت.
func refresh(col: Collection) -> void:
	var owned: bool = col.owns(def.id)
	bar.visible = owned
	lock.visible = not owned
	modulate = Color.WHITE if owned else LOCKED_FACE
	custom_minimum_size = Vector2(0, TOP + FACE_SIZE.y * FACE_SCALE + BAR_GAP + BAR_SIZE.y + 12.0)
	if not owned:
		return
	var lv: int = col.level_of(def.id)
	if int(face.card_info.get("level", 1)) != lv: # پس از ارتقا یا به‌دست‌آمدن تصویر رده‌ی تازه
		face.card_info["level"] = lv
		face.show_info()
	var top: bool = lv >= Collection.MAX_LEVEL
	var need: int = maxi(col.copies_needed(def.id), 1)
	var copies: int = int(col.cards[def.id]["copies"])
	var ready: bool = col.can_level_up(def.id)
	bar.max_value = need
	bar.value = need if top else mini(copies, need)
	_fill(COPIES_READY if ready else COPIES_FILL)
	level_label.text = tr("COLLECTION_CELL_READY") if ready else tr("COLLECTION_TIER_LEVEL_FMT") % Fa.digits(lv)
	level_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER if ready else HORIZONTAL_ALIGNMENT_RIGHT
	copies_label.text = "" if ready else tr("COLLECTION_MAX_COPIES") if top else "%s/%s" % [Fa.digits(copies), Fa.digits(need)]
	level_label.add_theme_color_override("font_color", READY_TEXT if ready else Color.WHITE)


func _fill(color: Color) -> void:
	if not bar.has_theme_stylebox_override("fill"):
		bar.add_theme_stylebox_override("fill", round_style(color))
		return
	var fill: StyleBoxFlat = bar.get_theme_stylebox("fill") as StyleBoxFlat
	if fill.bg_color != color:
		fill.bg_color = color
