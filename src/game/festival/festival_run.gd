class_name FestivalRun
extends RefCounted
## نبرد جشن: تخته‌ی بعدی با قانون جشن شروع می‌شود؛ «دوباره» هم در جشن می‌ماند تا بازیکن از تخته برود.

const PICTURES: Dictionary = {
	"nowruz": "res://assets/art/festival/nowruz.jpg", "tirgan": "res://assets/art/locations/damavand.jpg",
	"mehregan": "res://assets/art/locations/takht_jamshid.jpg", "yalda": "res://assets/art/festival/yalda.jpg",
}

## هیرتاشکِ خانه در روزهای جشن؛ جشنی که نقاشی ندارد خانه‌ی همیشگی را دارد.
const HOSTS: Dictionary = {"nowruz": "res://assets/art/festival/nowruz_hirtashk.webp", "yalda": "res://assets/art/festival/yalda_hirtashk.webp"}

static var active: String = ""


static func begin(now: int) -> bool:
	StoryRun.reset()
	active = String(Festival.today(now).get("id", ""))
	return not active.is_empty()


static func leave() -> void:
	active = ""


static func make_session() -> MatchSession:
	var session: MatchSession = MatchSession.start_default()
	if session != null:
		session.join_festival(active)
	return session


## پس از برد در نبرد جشن: جایزه‌ی پله را می‌دهد و خبرش را برمی‌گرداند.
static func record(path: String, now: int) -> String:
	var data: SaveData = PlayerData.load(path)
	var got: Dictionary = Festival.win(data.missions, data.player, now)
	PlayerData.save(data, path)
	var news: PackedStringArray = []
	if Festival.today(now).get("id", "") == "nowruz":
		var laid: int = int(Festival.state(data.missions, now)["wins"])
		if laid <= NowruzTable.THINGS.size():
			news.append(tr_key("NOWRUZ_LAID_FMT") % NowruzTable.thing_name(laid - 1))
	if not got.is_empty():
		news.append(tr_key("FESTIVAL_GOT_FMT") % reward_text(got))
	return "\n".join(news)


static func reward_text(r: Dictionary) -> String:
	if r.has("pack"):
		return tr_key("FESTIVAL_PACK")
	if r.has("gems"):
		var gems: String = tr_key("FESTIVAL_GEMS_FMT") % Fa.digits(r["gems"])
		return tr_key("FESTIVAL_AND_FMT") % [gems, LookArt.title(r["look"])] if r.has("look") else gems
	return tr_key("FESTIVAL_COINS_FMT") % Fa.digits(r["coins"])


static func tr_key(key: String) -> String:
	return String(TranslationServer.translate(key))
