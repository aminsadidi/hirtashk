class_name TauntTracker
extends RefCounted
## تیکه‌های حریف در مسابقه‌ی داستانی: یکی در شروع، یکی وقتی حریف برای اولین بار جلو می‌افتد و یکی وقتی عقب می‌افتد.

var _lines: Dictionary
var _last_sign: int = 0
var _fired: Dictionary = {}


## lines = {"start", "losing", "winning"} از دید حریف؛ خالی یعنی بدون تیکه.
func _init(lines: Dictionary) -> void:
	_lines = lines


func start_line() -> String:
	return str(_lines.get("start", ""))


## خط تازه اگر برتری کل قدرت حریف علامتش را عوض کرده و آن خط هنوز گفته نشده؛ وگرنه "".
func check(state: MatchState) -> String:
	var lead: int = RulesEngine.total_power(state, 1) - RulesEngine.total_power(state, 0)
	var sign_now: int = signi(lead)
	if sign_now == 0 or sign_now == _last_sign:
		return ""
	_last_sign = sign_now
	var key: String = "winning" if sign_now > 0 else "losing"
	if _fired.has(key):
		return ""
	_fired[key] = true
	return str(_lines.get(key, ""))
