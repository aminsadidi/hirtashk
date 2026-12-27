class_name EffectContext
extends RefCounted
## ورودی مشترک همه‌ی اثرها هنگام حل نوبت.

var state: MatchState
var events: Array[GameEvent] = []
## کارتی که اثر از آن است، صاحبش و سنگرش.
var source: CardInstance
var owner: int = 0
var location: int = 0
## uid کارت‌هایی که این نوبت گذاشته شده‌اند ولی هنوز رو نشده‌اند (هدف هیچ اثری نیستند).
var unrevealed: Dictionary = {}
## uid کارت‌هایی که این نوبت اولین کارت صاحبشان در آن سنگر بودند (تخت جمشید).
var first_here: Dictionary = {}
## uid کارت‌هایی که صاحبشان همین نوبت پس از آن‌ها کارت دیگری گذاشته (تخفیف قائم‌مقام همان‌جا خرج شده).
var followed: Dictionary = {}


## اثر یک کارت روی c انجام نشد؛ reason: no_gain، no_loss، locked، hand_full یا no_room (فقط برای نمایش).
func blocked(c: CardInstance, reason: String) -> void:
	if source != null:
		events.append(GameEvent.make("effect_blocked", {"uid": c.uid, "source": source.uid, "reason": reason}))
