class_name TurnResult
extends RefCounted
## خروجی begin_turn / resolve_turn. اگر error خالی نباشد، state همان ورودیِ دست‌نخورده است.

var state: MatchState
var events: Array[GameEvent] = []
## کد خطا (انگلیسی، برای UI و سرور یکسان)؛ خالی = موفق.
var error: String = ""
## بازیکنی که حرکتش نامعتبر بود، یا -1.
var error_player: int = -1


func ok() -> bool:
	return error.is_empty()


static func fail(s: MatchState, code: String, player: int = -1) -> TurnResult:
	var r: TurnResult = TurnResult.new()
	r.state = s
	r.error = code
	r.error_player = player
	return r
