class_name Bot
extends RefCounted
## پایه‌ی بات‌ها: فقط از API عمومی موتور استفاده می‌کند و state ورودی را تغییر نمی‌دهد.


## برتری قدرت کل که بات پایه را به رجز می‌رساند.
const RAJAZ_LEAD: int = 5


## حرکت‌های بازیکن p در فاز action؛ پایه: هیچ.
func choose(_state: MatchState, _p: int) -> Array[PlayAction]:
	var out: Array[PlayAction] = []
	return out


## آیا بات p پیش از انتخاب حرکت رجز بخواند؟ پایه: وقتی دست‌کم RAJAZ_LEAD در قدرت کل جلو است.
func wants_rajaz(state: MatchState, p: int) -> bool:
	return RulesEngine.total_power(state, p) - RulesEngine.total_power(state, 1 - p) >= RAJAZ_LEAD


## آیا بات p عقب‌نشینی کند؟ پایه: هرگز.
func wants_retreat(_state: MatchState, _p: int) -> bool:
	return false
