class_name Unlocks
extends RefCounted
## بازشدن فرمانده‌ها و نامه‌ها بر اساس خوانِ تمام‌شده (SaveData.story_khan)؛ چیزی جدا ذخیره نمی‌شود.

const DEFAULT_COMMANDER: String = "hirtashk"
const DEFAULT_LETTER: String = "simorgh_letter"
## [شناسه، خوانِ لازم] به ترتیب نمایش.
const COMMANDERS: Array = [["hirtashk", 0], ["gordafarid", 2], ["pourya_vali", 4], ["artemisia", 5], ["zal", 6]]
const LETTERS: Array = [["simorgh_letter", 0], ["kaveh_letter", 3], ["rostam_letter", 7]]


static func commander_khan(id: String) -> int:
	return _khan(COMMANDERS, id)


static func letter_khan(id: String) -> int:
	return _khan(LETTERS, id)


static func commander_unlocked(id: String, story_khan: int) -> bool:
	var need: int = commander_khan(id)
	return need >= 0 and story_khan >= need


static func letter_unlocked(id: String, story_khan: int) -> bool:
	var need: int = letter_khan(id)
	return need >= 0 and story_khan >= need


## فرمانده‌ی انتخاب‌شده اگر باز باشد، وگرنه هیرتاشک.
static func effective_commander(save: SaveData) -> String:
	return save.commander if commander_unlocked(save.commander, save.story_khan) else DEFAULT_COMMANDER


## نامه‌ی مجهز اگر باز باشد، وگرنه نامه‌ی سیمرغ. فقط برای هیرتاشک معنی دارد.
static func effective_letter(save: SaveData) -> String:
	return save.letter if letter_unlocked(save.letter, save.story_khan) else DEFAULT_LETTER


static func _khan(table: Array, id: String) -> int:
	for row: Array in table:
		if row[0] == id:
			return row[1]
	return -1
