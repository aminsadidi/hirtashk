class_name TutorialFlow
extends RefCounted
## ماشین گام‌های آموزش (خالص): هر گام یک چیز را یاد می‌دهد. گام عملی با کار خود بازیکن جلو می‌رود
## (دیدن نوبت و کارت‌های گذاشته‌شده)، گام توضیحی با دکمه‌ی «بعدی».

## شماره‌ی گام‌ها؛ ترتیب همان ترتیب آموزش است.
enum { GOAL, COST, PLAY, END_TURN, REVEAL, FARR, PLAY_AGAIN, END_AGAIN, LOCATIONS, FARMAN, RAJAZ, DONE }

const PLAYS: Array[int] = [PLAY, PLAY_AGAIN]
const ENDS: Array[int] = [END_TURN, END_AGAIN]
const TEXT_KEYS: Array[String] = [
	"TUTORIAL_GOAL",
	"TUTORIAL_COST",
	"TUTORIAL_PLAY",
	"TUTORIAL_END_TURN",
	"TUTORIAL_REVEAL",
	"TUTORIAL_FARR",
	"TUTORIAL_PLAY_AGAIN",
	"TUTORIAL_END_AGAIN",
	"TUTORIAL_LOCATIONS",
	"TUTORIAL_FARMAN",
	"TUTORIAL_RAJAZ",
]

var step: int = GOAL
## نوبتی که گام عملی در آن آغاز شد؛ ۱- یعنی هنوز دیده نشده.
var _turn: int = -1


func finished() -> bool:
	return step >= DONE


func text() -> String:
	return String(TranslationServer.translate("TUTORIAL_FINISH" if finished() else TEXT_KEYS[step]))


## گام‌های توضیحی دکمه دارند؛ گام‌های عملی با کنش بازیکن جلو می‌روند.
func is_action() -> bool:
	return PLAYS.has(step) or ENDS.has(step)


func button_label() -> String:
	return String(TranslationServer.translate("TUTORIAL_START" if step == RAJAZ else "COMMON_NEXT"))


## وضعیت جلسه را می‌بیند؛ true اگر گام عوض شد. pending = کارت‌های گذاشته‌شده‌ی نوبت جاری.
func observe(turn: int, pending: int) -> bool:
	if not is_action():
		return false
	if _turn < 0:
		_turn = turn
	if PLAYS.has(step):
		if turn > _turn: # بدون بازی کردن نوبت را تمام کرد: از پایان نوبت هم گذشته
			return _go(step + 2)
		if pending > 0:
			step += 1
			return true
	elif turn > _turn:
		return _go(step + 1)
	elif pending == 0: # کارت را پس گرفت: دوباره باید بگذارد
		step -= 1
		return true
	return false


## دکمه‌ی «بعدی» در گام توضیحی.
func next() -> bool:
	if is_action() or finished():
		return false
	return _go(step + 1)


func _go(to: int) -> bool:
	step = to
	_turn = -1
	return true
