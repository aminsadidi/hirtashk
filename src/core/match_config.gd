class_name MatchConfig
extends RefCounted
## ورودی ساخت مسابقه. db فقط مرجع محتواست و در to_dict نمی‌آید.

const DECK_SIZE: int = 12
const LOCATION_COUNT: int = 3

var db: ContentDb
var decks: Array = [[] as Array[String], [] as Array[String]]
var commanders: Array[String] = ["hirtashk", "hirtashk"]
## نامه‌ی هر بازیکن؛ "" = فرمان پیش‌فرض فرمانده. فقط برای هیرتاشک اثر دارد.
var letters: Array[String] = ["", ""]
## اگر خالی باشد، همه‌ی سنگرهای db (مرتب‌شده) کاندیدند.
var location_pool: Array[String] = []
var start_hand: int = 3

