class_name OddsCard
extends PanelContainer
## جدول شانس کارت‌ها در فروشگاه: هر کارت بسته، و کارت آخر بسته‌هایی که رده‌ی تضمینی دارند. عددها از ChestRoll می‌آیند.

const GOLD: Color = Color(1.0, 0.8, 0.36)
const TEAL: Color = Color(0.55, 0.95, 0.88)
const LINE: Color = Color(1.0, 0.8, 0.45, 0.22)
const NAMES: Dictionary = {"common": "CARD_RARITY_COMMON", "rare": "CARD_RARITY_RARE", "epic": "CARD_RARITY_EPIC", "legendary": "CARD_RARITY_LEGENDARY"}


func _init() -> void:
	name = "OddsCard"
	var box: VBoxContainer = VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	add_child(box)
	box.add_child(_label(_t("ODDS_TITLE"), 34, GOLD))
	var columns: Array[Dictionary] = [ChestRoll.odds_of("pack_s", false)]
	var heads: Array[String] = ["", _t("ODDS_EACH")]
	for type: String in ChestRoll.PACKS:
		if ChestRoll.PACKS[type]["floor"] != ChestRoll.RARITIES[0]:
			columns.append(ChestRoll.odds_of(type, true))
			heads.append(_t("ODDS_LAST_FMT") % RewardArt.title(type))
	box.add_child(_row(heads, 23, TEAL))
	for rarity: String in ChestRoll.RARITIES:
		var line: ColorRect = ColorRect.new()
		line.color = LINE
		line.custom_minimum_size = Vector2(0, 2)
		box.add_child(line)
		var cells: Array[String] = [_t(NAMES[rarity])]
		for odds: Dictionary in columns:
			cells.append(percent(int(odds.get(rarity, 0))))
		box.add_child(_row(cells, 28, Color.WHITE))
	box.add_child(_label(_t("COLLECTION_PITY_FMT") % Fa.digits(ChestRoll.PITY_LIMIT), 24, TEAL))


## در هزار -> درصد («٪۶۰»)؛ صفر خط تیره است.
static func percent(per_mille: int) -> String:
	if per_mille == 0:
		return "-"
	var text: String = str(per_mille / 10.0) if per_mille % 10 != 0 else str(roundi(per_mille / 10.0))
	return _t("ODDS_PERCENT_FMT") % Fa.digits(text)


static func _t(key: String) -> String:
	return TranslationServer.translate(key)


func _row(cells: Array[String], font_size: int, color: Color) -> HBoxContainer:
	var row: HBoxContainer = HBoxContainer.new()
	for i: int in cells.size():
		var l: Label = _label(cells[i], font_size, GOLD if i == 0 else color)
		l.custom_minimum_size = Vector2(1, 0)
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(l)
	return row


func _label(text_value: String, font_size: int, color: Color) -> Label:
	var l: Label = Label.new()
	l.text = text_value
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", color)
	return l
