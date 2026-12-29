class_name NewsCard
extends LightOffer
## پنج کارت کوتاه خانه: نسخه‌ی تازه، پیام صاحب بازی، هدیه‌ی پشتیبانی، خبر حدس رمز و (فقط یک بار، بی‌هیچ جایزه‌ای) دعوت به نظر دادن در مایکت.

## پس از این تعداد برد و پایان فصل اول؛ وقتی بازیکن بازی را واقعاً شناخته است.
const RATE_WINS: int = 25

var kind: String = ""
var gift: Dictionary = {}
var _texts: Array[String] = []
var _on_yes: Callable


## open_password: صفحه‌ی حساب را روی فرم تغییر رمز باز می‌کند.
static func due(settings: SettingsStore, save: SaveData, open_password: Callable = Callable()) -> NewsCard:
	if GameNews.fresh_guesses() > 0:
		var text: String = TranslationServer.translate("NEWS_GUESS_TEXT_FMT") % Fa.digits(GameNews.fresh_guesses())
		return _make("guess", ["NEWS_GUESS_TITLE", text, "ACCOUNT_CHANGE_PASS", "NEWS_GUESS_ME"], open_password)
	if not GameNews.next_gift().is_empty():
		return _gift_card(GameNews.next_gift())
	if GameNews.fresh_update():
		var old: bool = GameNews.too_old_online()
		return _make("update", ["NEWS_UPDATE_TITLE", "NEWS_UPDATE_MUST" if old else "NEWS_UPDATE_TEXT", "NEWS_UPDATE_YES", "NEWS_LATER"], GameNews.open_store_page)
	var note: Dictionary = GameNews.fresh_note()
	if not note.is_empty():
		return _make("note", [str(note["title"]), str(note["text"]), "NEWS_SEEN", ""], Callable())
	if not settings.rate_asked and save.story_khan >= StoryData.KHAN_COUNT and save.wins >= RATE_WINS:
		return _make("rate", ["RATE_TITLE", "RATE_TEXT", "RATE_YES", "RATE_NO"], GameNews.open_store_comments)
	return null


static func _make(which: String, texts: Array[String], yes_action: Callable) -> NewsCard:
	var card: NewsCard = NewsCard.new()
	card.kind = which
	card._texts = texts
	card._on_yes = yes_action
	return card


static func _gift_card(g: Dictionary) -> NewsCard:
	var parts: PackedStringArray = []
	if int(g["coins"]) > 0:
		parts.append(TranslationServer.translate("NEWS_GIFT_COINS_FMT") % Fa.digits(int(g["coins"])))
	if int(g["gems"]) > 0:
		parts.append(TranslationServer.translate("NEWS_GIFT_GEMS_FMT") % Fa.digits(int(g["gems"])))
	var text: String = TranslationServer.translate("NEWS_GIFT_AND").join(parts)
	if not str(g["note"]).is_empty():
		text = str(g["note"]) + "\n" + text
	var card: NewsCard = _make("gift", ["NEWS_GIFT_TITLE", text, "NEWS_GIFT_YES", ""], Callable())
	card.gift = g
	return card


func _ready() -> void:
	super._ready()
	name = "NewsCard"
	no.visible = not _texts[3].is_empty()


func _keys() -> Array[String]:
	return _texts


## دیده شد؛ حتی اگر بازی همین حالا بسته شود دوباره نمی‌آید (هدیه تا گرفتنش می‌ماند).
func _remember(settings: SettingsStore) -> void:
	match kind:
		"update":
			GameNews.mark("seen_version", str(GameNews.data()["latest"]))
		"note":
			GameNews.mark("seen_note", str(GameNews.data()["note"]["id"]))
		"guess":
			GameNews.guesses_told()
		"rate":
			settings.rate_asked = true


func _answer(wants: bool) -> void:
	if kind == "gift":
		GameNews.pay_gift(StoryRun.save_path, gift)
		Sfx.play("coins")
	else:
		Sfx.play("select" if wants else "back")
	queue_free()
	if wants and _on_yes.is_valid():
		_on_yes.call()
