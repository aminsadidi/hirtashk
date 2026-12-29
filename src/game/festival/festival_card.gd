class_name FestivalCard
extends AskCard
## پنجره‌ی جشن: نقاشی، قانون ویژه، روزهای مانده و سه جایزه؛ دکمه‌اش نبرد جشن را شروع می‌کند.

const PICTURE_HEIGHT: float = 330.0
const GOLD: Color = Color(1.0, 0.84, 0.45)
const TEAL: Color = Color(0.45, 0.9, 0.82)

var festival: Dictionary = {}
var wins: int = 0


static func open(today: Dictionary, won: int, answer: Callable) -> FestivalCard:
	var card: FestivalCard = FestivalCard.new()
	var id: String = String(today["id"]).to_upper()
	card.festival = today
	card.wins = won
	card.texts = ["FESTIVAL_" + id, "FESTIVAL_RULE_" + id, "FESTIVAL_FIGHT", "COMMON_BACK"]
	card.on_answer = answer
	return card


func _ready() -> void:
	super._ready()
	name = "FestivalCard"
	var box: VBoxContainer = yes.get_parent() as VBoxContainer
	(box.get_child(0) as Label).theme_type_variation = &"HeadingLabel"
	if festival["id"] == "nowruz":
		_lay_table(box)
	else:
		var art: TextureRect = TextureRect.new()
		art.texture = load(FestivalRun.PICTURES[festival["id"]])
		art.custom_minimum_size = Vector2(0, PICTURE_HEIGHT)
		art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		art.clip_contents = true
		box.add_child(art)
		box.move_child(art, 0)
	var at: int = yes.get_index()
	for step: Dictionary in Festival.STEPS:
		var done: bool = wins >= int(step["wins"])
		var row: HBoxContainer = HBoxContainer.new()
		box.add_child(row)
		box.move_child(row, at)
		at += 1
		_cell(tr("FESTIVAL_STEP_FMT") % Fa.digits(step["wins"]), TEAL if done else Color.WHITE, row, HORIZONTAL_ALIGNMENT_LEFT)
		_cell(tr("FESTIVAL_TAKEN") if done else FestivalRun.reward_text(_with_look(step)), TEAL if done else GOLD, row, HORIZONTAL_ALIGNMENT_RIGHT)
	var status: Label = _cell(tr("FESTIVAL_STATUS_FMT") % [Fa.digits(wins), Fa.digits(festival["left"])], TEAL, box, HORIZONTAL_ALIGNMENT_CENTER)
	status.name = "FestivalStatus"
	box.move_child(status, at)


## پله‌ی آخر بعضی جشن‌ها پشت کارت هم دارد.
func _with_look(step: Dictionary) -> Dictionary:
	var shown: Dictionary = step.duplicate()
	if step == Festival.STEPS[-1] and Festival.LOOKS.has(festival["id"]):
		shown["look"] = Festival.LOOKS[festival["id"]]
	return shown


## نوروز نقاشی ساده ندارد؛ سفره‌ای دارد که با بردها چیده می‌شود، و سخن آخرین چیز زیر آن است.
func _lay_table(box: VBoxContainer) -> void:
	var table: NowruzTable = NowruzTable.make(wins)
	var keep: AspectRatioContainer = AspectRatioContainer.new()
	keep.ratio = NowruzTable.PAINTING.x / NowruzTable.PAINTING.y
	keep.custom_minimum_size = Vector2(0, PICTURE_HEIGHT)
	keep.add_child(table)
	box.add_child(keep)
	box.move_child(keep, 0)
	var word: Label = _cell(NowruzTable.word(table.count - 1) if table.count > 0 else tr("NOWRUZ_EMPTY"), GOLD, box, HORIZONTAL_ALIGNMENT_CENTER)
	word.name = "NowruzWord"
	word.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	word.custom_minimum_size = Vector2(0, 118) # سخن کوتاه و بلند پنجره را بالا و پایین نمی‌برد
	word.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	box.move_child(word, 2) # نقاشی، نام جشن، سخن
	table.spoke.connect(func(i: int) -> void: word.text = NowruzTable.word(i))


func _cell(text: String, color: Color, parent: Node, side: HorizontalAlignment) -> Label:
	var l: Label = Label.new()
	l.text = text
	l.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	l.horizontal_alignment = side
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.add_theme_font_size_override("font_size", 28)
	l.add_theme_color_override("font_color", color)
	parent.add_child(l)
	return l
