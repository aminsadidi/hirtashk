class_name TutorialFlow
extends RefCounted
## ماشین گام‌های آموزش (خالص): گام‌های عملی با دیدن نوبت و کارت‌های گذاشته‌شده جلو می‌روند،
## گام‌های توضیحی با دکمه‌ی «بعدی».

const PLAY: int = 0
const END_TURN: int = 1
const REVEAL: int = 2
const LOCATIONS: int = 3
const WIN: int = 4
const RAJAZ: int = 5
const DONE: int = 6

const TEXT_KEYS: Array[String] = [
	"TUTORIAL_PLAY",
	"TUTORIAL_END_TURN",
	"TUTORIAL_REVEAL",
	"TUTORIAL_LOCATIONS",
	"TUTORIAL_WIN",
	"TUTORIAL_RAJAZ",
]

var step: int = PLAY
var _turn: int = 1


func finished() -> bool:
	return step >= DONE


func text() -> String:
	return String(TranslationServer.translate("TUTORIAL_FINISH" if finished() else TEXT_KEYS[step]))


## گام‌های توضیحی دکمه دارند؛ گام‌های عملی با کنش بازیکن جلو می‌روند.
func is_action() -> bool:
	return step == PLAY or step == END_TURN


func button_label() -> String:
	return String(TranslationServer.translate("TUTORIAL_START" if step == RAJAZ else "COMMON_NEXT"))


## وضعیت جلسه را می‌بیند؛ true اگر گام عوض شد. pending = کارت‌های گذاشته‌شده‌ی نوبت جاری.
func observe(turn: int, pending: int) -> bool:
	if step == PLAY:
		if pending > 0:
			_turn = turn
			step = END_TURN
			return true
		if turn > _turn:  # بدون بازی کردن نوبت را تمام کرد
			step = REVEAL
			return true
	elif step == END_TURN:
		if turn > _turn:
			step = REVEAL
			return true
		if pending == 0:  # کارت را پس گرفت: دوباره باید بگذارد
			step = PLAY
			return true
	return false


## دکمه‌ی «بعدی» در گام توضیحی.
func next() -> bool:
	if is_action() or finished():
		return false
	step += 1
	return true
