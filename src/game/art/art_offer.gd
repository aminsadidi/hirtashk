class_name ArtOffer
extends LightOffer
## «بقیه‌ی نقاشی‌ها را بگیر»: حجمش را می‌گوید و بازیکن تصمیم می‌گیرد. رد کند، چند روز بعد دوباره می‌پرسد.

const WINS: int = 1
const DAYS: int = 3


static func due(settings: SettingsStore, save: SaveData, today: int) -> bool:
	if settings.art_wanted or save.wins + save.story_khan < WINS:
		return false
	var loader: ArtDownload = ArtDownload.instance()
	return loader != null and loader.wanted() and (settings.art_asked_day < 0 or absi(today - settings.art_asked_day) >= DAYS)


func _ready() -> void:
	super._ready()
	name = "ArtOffer"


func _keys() -> Array[String]:
	var size: String = Fa.digits(ArtPacks.megabytes(ArtPacks.bytes_of(ArtPacks.missing())))
	return ["ART_OFFER_TITLE", tr("ART_OFFER_TEXT_FMT") % size, "ART_OFFER_YES", "ART_OFFER_NO"]


func _remember(settings: SettingsStore) -> void:
	settings.art_asked_day = DayClock.day_of(GameClock.now())


func _answer(wants: bool) -> void:
	Sfx.play("select" if wants else "back")
	if wants:
		begin(settings_path)
	queue_free()


## خواست بازیکن می‌ماند، تا اجرای بعدی خودش ادامه دهد.
static func begin(path: String) -> void:
	var settings: SettingsStore = SettingsStore.load_from(path)
	settings.art_wanted = true
	settings.save_to(path)
	if ArtDownload.instance() != null:
		ArtDownload.instance().start()
