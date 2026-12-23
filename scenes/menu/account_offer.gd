class_name AccountOffer
extends LightOffer
## چند برد اول که جمع شد: «گنج‌هایت فقط روی همین گوشی‌اند». رد کند، چند روز بعد دوباره می‌پرسد؛ حساب که ساخت دیگر هیچ‌وقت.

const WINS: int = 3
const DAYS: int = 3

var open_account: Callable


static func due(settings: SettingsStore, account: AccountStore, save: SaveData, today: int) -> bool:
	if OnlineClient.server_url().is_empty() or save.wins + save.story_khan < WINS:
		return false
	if account.profile.get("account", false) or account.profile.get("google", false):
		return false
	return settings.account_asked_day < 0 or absi(today - settings.account_asked_day) >= DAYS


func _ready() -> void:
	super._ready()
	name = "AccountOffer"


func _keys() -> Array[String]:
	return ["ACCOUNT_OFFER_TITLE", "ACCOUNT_OFFER_TEXT", "ACCOUNT_OFFER_YES", "ACCOUNT_OFFER_NO"]


func _remember(settings: SettingsStore) -> void:
	settings.account_asked_day = DayClock.day_of(GameClock.now())


func _answer(wants: bool) -> void:
	Sfx.play("select" if wants else "back")
	if wants:
		open_account.call()
	queue_free()
