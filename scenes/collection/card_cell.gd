class_name CardCell
extends Button
## یک خانه‌ی شبکه‌ی کارت‌ها: چهره‌ی واقعی کارت، نوار نسخه‌ها تا ارتقای بعدی، سطح زیرش و قفل روی کارت به‌دست‌نیامده.

const RARITY_COLORS: Dictionary = {"common": Color(1, 0.96, 0.86), "rare": Color(0.55, 0.78, 1.0),
	"epic": Color(0.85, 0.65, 1.0), "legendary": Color(1, 0.8, 0.3)}
const FACE_SIZE: Vector2 = Vector2(100, 140)
const FACE_SCALE: float = 1.5
const TOP: float = 12.0
const TEXT_HEIGHT: float = 66.0
const BAR_SIZE: Vector2 = Vector2(120.0, 12.0)
const BAR_GAP: float = 14.0 # زیر سپر قدرت که از پایین کارت بیرون زده
const BAR_BACK: Color = Color(0.06, 0.07, 0.18, 0.95)
const BAR_EDGE: Color = Color(1.0, 0.8, 0.45, 0.55)
const COPIES_FILL: Color = Color(0.25, 0.8, 0.7)
const COPIES_READY: Color = Color(1.0, 0.8, 0.35)
const LOCK_SIZE: float = 56.0
const IN_DECK: Color = Color(0.55, 0.55, 0.62) # تیره، نه شفاف (اتصال حروف)
## کارت قفل: کدر و خاکستری (چهره‌ی کارت دیده می‌شود تا بازیکن بداند چیست).
const LOCKED_FACE: Color = Color(0.5, 0.52, 0.62)
const BUTTON_STATES: Array[String] = ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]

var def: CardDef
var face: BoardCard
var bar: ProgressBar
var lock: PadlockIcon

static var _room: StyleBoxEmpty # جای کارت بالای نوشته؛ برای همه‌ی خانه‌ها یکی


## level: سطحی که چهره با آن ساخته می‌شود؛ digits_font: قلمی که رقم فارسی خوانا دارد.
func setup(card: CardDef, level: int, digits_font: Font) -> void:
	def = card
	custom_minimum_size = Vector2(0, FACE_SIZE.y * FACE_SCALE + TEXT_HEIGHT)
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_theme_font_override("font", digits_font)
	if _room == null:
		_room = StyleBoxEmpty.new()
		_room.content_margin_top = FACE_SIZE.y * FACE_SCALE + TOP + BAR_GAP + 4.0 + BAR_SIZE.y
	for state: String in BUTTON_STATES:
		add_theme_stylebox_override(state, _room)
	TapScroll.ignore_touch(self)
	face = make_face(self, FACE_SCALE)
	face.card_info = BoardCard.face_of(def, level)
	face.show_info()
	bar = ProgressBar.new()
	bar.show_percentage = false
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.size = BAR_SIZE
	bar.add_theme_stylebox_override("background", bar_back())
	add_child(bar)
	lock = PadlockIcon.new(LOCK_SIZE)
	add_child(lock)
	resized.connect(_place)


func _place() -> void:
	var bottom: float = TOP + FACE_SIZE.y * FACE_SCALE
	face.position = Vector2((size.x - FACE_SIZE.x * FACE_SCALE) / 2.0, TOP)
	bar.position = Vector2((size.x - BAR_SIZE.x) / 2.0, bottom + BAR_GAP)
	lock.position = Vector2((size.x - LOCK_SIZE) / 2.0, TOP + FACE_SIZE.y * FACE_SCALE * 0.5 - LOCK_SIZE / 2.0)


## چهره‌ی کارت درون یک میزبان؛ لمس را به میزبان می‌سپارد.
static func make_face(host: Control, face_scale: float) -> BoardCard:
	var card: BoardCard = preload("res://scenes/board/board_card.tscn").instantiate()
	card.theme = preload("res://assets/theme/board_theme.tres")
	card.layout_direction = Control.LAYOUT_DIRECTION_LTR
	host.add_child(card)
	ignore_mouse(card)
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


## وضعیت تازه‌ی کارت. in_deck: در حالت چیدن دسته، کارتی که در دسته هست خاموش می‌شود.
func refresh(col: Collection, deck_mode: bool, in_deck: bool) -> void:
	var owned: bool = col.owns(def.id)
	bar.visible = owned
	lock.visible = not owned
	if not owned:
		text = tr("COLLECTION_LOCKED_CELL")
		_paint(26, RARITY_COLORS[def.rarity])
		disabled = false # لمس جزئیات را باز می‌کند؛ به دسته نمی‌رود
		modulate = LOCKED_FACE
		return
	var lv: int = col.level_of(def.id)
	if int(face.card_info.get("level", 1)) != lv: # پس از ارتقا یا به‌دست‌آمدن تصویر رده‌ی تازه
		face.card_info["level"] = lv
		face.show_info()
	_fill_bar(col, lv)
	var ready: bool = col.can_level_up(def.id) and not deck_mode
	if ready: # نوار پر نسخه‌ها را نشان می‌دهد؛ متن فقط خبر ارتقا را می‌دهد
		text = tr("COLLECTION_CELL_READY_FMT") % Fa.digits(lv)
	else:
		var copies: String = tr("COLLECTION_MAX_COPIES") if lv >= Collection.MAX_LEVEL else "%s/%s" % [Fa.digits(col.cards[def.id]["copies"]), Fa.digits(col.copies_needed(def.id))]
		text = tr("COLLECTION_CELL_FMT") % [Fa.digits(lv), copies]
	_paint(22, COPIES_READY if ready else RARITY_COLORS[def.rarity])
	disabled = deck_mode and in_deck
	modulate = IN_DECK if disabled else Color.WHITE # رنگ کردن کل خانه تصویر را گل‌آلود می‌کرد


## رنگ و اندازه‌ی نوشته فقط وقتی عوض شده باشد؛ هر override کل خانه را از نو می‌چیند.
func _paint(font_size: int, color: Color) -> void:
	if get_theme_font_size("font_size") != font_size:
		add_theme_font_size_override("font_size", font_size)
	if get_theme_color("font_color") != color:
		add_theme_color_override("font_color", color)


func _fill_bar(col: Collection, lv: int) -> void:
	var need: int = maxi(col.copies_needed(def.id), 1)
	bar.max_value = need
	bar.value = need if lv >= Collection.MAX_LEVEL else mini(int(col.cards[def.id]["copies"]), need)
	var color: Color = COPIES_READY if bar.value >= need else COPIES_FILL
	if not bar.has_theme_stylebox_override("fill"):
		bar.add_theme_stylebox_override("fill", round_style(color))
		return
	var fill: StyleBoxFlat = bar.get_theme_stylebox("fill") as StyleBoxFlat
	if fill.bg_color != color:
		fill.bg_color = color
