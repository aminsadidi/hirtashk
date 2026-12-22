class_name CommanderText
extends RefCounted
## توضیح فرمان فرمانده‌ها برای بازیکن. متن‌ها در strings.csv و هماهنگ با data/commanders و data/letters هستند.


## توضیح یک فرمانده؛ برای هیرتاشک فرمانِ نامه‌ی مجهز هم گفته می‌شود چون فرمانش از آن می‌آید.
static func describe(id: String, data: SaveData) -> String:
	var text: String = TranslationServer.translate("COMMANDER_DESC_" + id.to_upper())
	if id == "hirtashk":
		text = text % TranslationServer.translate("LETTER_DESC_" + Unlocks.effective_letter(data).to_upper())
	return text
