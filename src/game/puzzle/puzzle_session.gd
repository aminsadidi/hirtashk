class_name PuzzleSession
extends MatchSession
## جلسه‌ی معمای روز: فقط نوبت ۶ یک نبرد نیمه‌تمام، حریف کارتی نمی‌گذارد. قدرتِ بعد از کارت‌ها پیش‌نمایش نمی‌شود؛
## حساب کردنش خودِ معماست.


## قدرت فعلی سنگرها، نه نتیجه‌ی کارت‌های گذاشته‌شده.
func preview() -> Array:
	var pairs: Array = []
	for loc: int in state.locations.size():
		pairs.append([RulesEngine.location_power(state, loc, 0), RulesEngine.location_power(state, loc, 1)])
	return pairs
