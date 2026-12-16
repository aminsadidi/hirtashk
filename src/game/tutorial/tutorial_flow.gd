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

const TEXTS: Array[String] = [
	"این کارت را روی یک سنگر بکش",
	"فرّ هر نوبت یکی بیشتر می‌شود؛ پایان نوبت را بزن",
	"کارت‌ها هم‌زمان رو می‌شوند: هرکس قدرتش بیشتر است اول رو می‌کند و قدرت ویژه‌ی کارت‌ها همان لحظه کار می‌کند.",
	"هر سنگر قانون مخصوص خودش را دارد و بعد از باز شدن اجرا می‌شود؛ نام سنگرها را بخوان.",
	"بعد از نوبت ۶، هرکس سنگر بیشتری ببرد برنده است؛ دو سنگر از سه تا کافی است.",
	"رجز یعنی گرو را دو برابر کنی: اگر مطمئنی جلویی رجز بخوان، وگرنه عقب‌نشینی کم‌ضرر است.",
]

var step: int = PLAY
var _turn: int = 1


func finished() -> bool:
	return step >= DONE


func text() -> String:
	return "حالا خودت ادامه بده!" if finished() else TEXTS[step]


## گام‌های توضیحی دکمه دارند؛ گام‌های عملی با کنش بازیکن جلو می‌روند.
func is_action() -> bool:
	return step == PLAY or step == END_TURN


func button_label() -> String:
	return "شروع بازی!" if step == RAJAZ else "بعدی"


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
	elif step == END_TURN and turn > _turn:
		step = REVEAL
		return true
	return false


## دکمه‌ی «بعدی» در گام توضیحی.
func next() -> bool:
	if is_action() or finished():
		return false
	step += 1
	return true
