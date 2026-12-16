class_name HirtashkAge
extends RefCounted
## سن هیرتاشک: مرحله‌ای ظاهری که از کل بردها و پیشرفت داستان به دست می‌آید.

const NEWBORN: int = 0
const TEEN: int = 1
const YOUNG: int = 2
const SAGE: int = 3
const KEYS: Array[String] = ["HIRTASHK_AGE_NEWBORN", "HIRTASHK_AGE_TEEN", "HIRTASHK_AGE_YOUNG", "HIRTASHK_AGE_SAGE"]


static func stage(wins: int, story_khan: int) -> int:
	if wins >= 100:
		return SAGE
	if story_khan >= 7 or wins >= 30:
		return YOUNG
	if story_khan >= 3 or wins >= 10:
		return TEEN
	return NEWBORN


## کلید رشته‌ی نام مرحله در strings.csv.
static func key(wins: int, story_khan: int) -> String:
	return KEYS[stage(wins, story_khan)]
