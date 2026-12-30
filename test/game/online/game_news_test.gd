extends GdUnitTestSuite
## خبر نسخه، پیام صاحب بازی، کلیدهای خاموش، هدیه‌ی پشتیبانی و شمارش‌های بی‌نام روز.

const NEWS: String = "user://news_test.json"
const STATS: String = "user://day_stats_test.json"
const SAVE: String = "user://news_test_save.json"
const SETTINGS: String = "user://news_test_settings.cfg"
const DAY: int = 86400
const NOON: int = 1798000000

var _save_path: String


func before_test() -> void:
	_clean()
	GameNews.path = NEWS
	DayStats.path = STATS
	GameNews.forget()
	DayStats.forget()
	_save_path = StoryRun.save_path
	StoryRun.save_path = SAVE


func after_test() -> void:
	StoryRun.save_path = _save_path
	_clean()
	GameNews.path = GameNews.DEFAULT_PATH
	DayStats.path = DayStats.DEFAULT_PATH
	GameNews.forget()
	DayStats.forget()
	Occasion.closed = false


func _clean() -> void:
	for p: String in [NEWS, STATS, SAVE, SETTINGS]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(p))


func _news(latest: String = "", oldest: String = "", note: Variant = null, off: Array = []) -> bool:
	return GameNews.take(JSON.stringify({"latest": latest, "min": oldest, "note": note, "off": off}), NOON)


func test_versions_are_compared_by_number_and_bad_text_is_never_older() -> void:
	assert_int(GameNews.compare("1.9.0", "1.10.0")).is_equal(-1)
	assert_int(GameNews.compare("2.0.0", "1.99.9")).is_equal(1)
	assert_int(GameNews.compare("1.0.0", "1.0.0")).is_equal(0)
	for bad: String in ["", "1.0", "a.b.c", "1.0.0.0", "-1.0.0"]:
		assert_int(GameNews.compare("1.0.0", bad)).is_equal(0)


func test_without_news_everything_is_open() -> void:
	assert_bool(GameNews.update_ready()).is_false()
	assert_str(GameNews.online_block()).is_equal("")
	assert_dict(GameNews.fresh_note()).is_empty()
	assert_bool(GameNews.is_off("shop")).is_false()


func test_a_broken_answer_changes_nothing() -> void:
	assert_bool(_news("9.0.0")).is_true()
	for text: String in ["", "<html>", "[]", "{}", '{"latest":"8.0.0"}']:
		assert_bool(GameNews.take(text, NOON)).is_false()
	assert_str(str(GameNews.data()["latest"])).is_equal("9.0.0")


func test_an_update_is_told_once_and_only_a_forced_one_closes_online() -> void:
	_news("9.0.0")
	assert_bool(GameNews.fresh_update()).is_true()
	assert_str(GameNews.online_block()).is_equal("")
	GameNews.mark("seen_version", "9.0.0")
	GameNews.forget() # بازی دوباره باز شد
	assert_bool(GameNews.fresh_update()).is_false()
	_news("9.1.0", "9.0.0")
	assert_bool(GameNews.fresh_update()).is_true()
	assert_str(GameNews.online_block()).is_equal("MM_ERR_VERSION")


func test_switches_close_their_part() -> void:
	_news("", "", null, ["online", "event"])
	assert_str(GameNews.online_block()).is_equal("NEWS_ONLINE_CLOSED")
	assert_bool(Occasion.closed).is_true()
	assert_dict(Occasion.today(NOON)).is_empty()
	assert_dict(Occasion.latest(NOON)).is_not_empty() # پولی که رفته بی‌جایزه نمی‌ماند
	_news()
	assert_bool(Occasion.closed).is_false()


func test_a_note_shows_once() -> void:
	_news("", "", {"id": "n1", "title": "سلام", "text": "خبر"})
	var card: NewsCard = NewsCard.due(SettingsStore.new(), SaveData.new())
	assert_str(card.kind).is_equal("note")
	card.settings_path = SETTINGS
	add_child(card)
	assert_bool(card.no.visible).is_false()
	card.yes.pressed.emit()
	assert_object(NewsCard.due(SettingsStore.new(), SaveData.new())).is_null()
	_news("", "", {"id": "n2", "title": "سلام", "text": "خبر دوم"})
	assert_dict(GameNews.fresh_note()).is_not_empty()
	await await_idle_frame()


func test_a_gift_is_paid_once_even_if_the_server_repeats_it() -> void:
	var gifts: Array = [{"id": "g1", "coins": 500, "gems": 20, "note": "ببخشید"}]
	assert_array(GameNews.keep_gifts(gifts)).is_equal(["g1"])
	assert_array(GameNews.keep_gifts(gifts)).is_equal(["g1"]) # تأیید قبلی نرسیده بود
	var before: SaveData = PlayerData.load(SAVE)
	var card: NewsCard = NewsCard.due(SettingsStore.new(), SaveData.new())
	assert_str(card.kind).is_equal("gift")
	card.settings_path = SETTINGS
	add_child(card)
	card.yes.pressed.emit()
	GameNews.keep_gifts(gifts)
	assert_dict(GameNews.next_gift()).is_empty()
	var after: SaveData = PlayerData.load(SAVE)
	assert_int(after.player.collection.coins - before.player.collection.coins).is_equal(500)
	assert_int(after.player.gems - before.player.gems).is_equal(20)
	await await_idle_frame()


func test_password_guesses_are_told_once_and_lead_to_the_change_form() -> void:
	GameNews.keep_guesses({"t": "guesses", "n": 8, "at": 1798000000000.0})
	var opened: Array[bool] = []
	var card: NewsCard = NewsCard.due(SettingsStore.new(), SaveData.new(), func() -> void: opened.append(true))
	assert_str(card.kind).is_equal("guess")
	assert_str(card._texts[1]).contains("۸")
	card.settings_path = SETTINGS
	add_child(card)
	card.yes.pressed.emit()
	assert_array(opened).has_size(1)
	GameNews.keep_guesses({"t": "guesses", "n": 9, "at": 1798000000000.0}) # همان روز، دوباره از سرور
	GameNews.forget()
	assert_int(GameNews.fresh_guesses()).is_equal(0)
	for bad: Dictionary in [{}, {"n": "x", "at": []}, {"n": -2, "at": 5}]:
		GameNews.keep_guesses(bad)
	assert_int(GameNews.fresh_guesses()).is_equal(0)
	GameNews.keep_guesses({"n": 7, "at": 1799000000000.0})
	assert_int(GameNews.fresh_guesses()).is_equal(7)
	await await_idle_frame()


func test_a_gift_has_a_ceiling_and_junk_is_dropped() -> void:
	assert_array(GameNews.keep_gifts(["x", {"coins": 5}, {"id": "g2", "coins": 99999999, "gems": -4}])).is_equal(["g2"])
	assert_int(int(GameNews.next_gift()["coins"])).is_equal(GameNews.MAX_GIFT_COINS)
	assert_int(int(GameNews.next_gift()["gems"])).is_equal(0)
	assert_array(GameNews.keep_gifts(null)).is_empty()


func test_the_rating_question_comes_once_and_late() -> void:
	var settings: SettingsStore = SettingsStore.new()
	var save: SaveData = SaveData.new()
	assert_object(NewsCard.due(settings, save)).is_null()
	save.story_khan = 7
	save.wins = NewsCard.RATE_WINS
	var card: NewsCard = auto_free(NewsCard.due(settings, save))
	assert_str(card.kind).is_equal("rate")
	card._remember(settings)
	assert_object(NewsCard.due(settings, save)).is_null()


func test_counts_go_out_the_day_after_and_only_once() -> void:
	DayStats.add("battles", 2, NOON)
	DayStats.add("wins", 1, NOON)
	assert_dict(DayStats.parcel(NOON)).is_empty() # روز اول هیچ
	var next: int = NOON + DAY
	DayStats.add("battles", 1, next)
	var parcel: Dictionary = DayStats.parcel(next)
	assert_int(int(parcel["n"]["battles"])).is_equal(2)
	assert_int(int(parcel["n"]["wins"])).is_equal(1)
	assert_int(int(parcel["age"])).is_equal(1)
	assert_array(parcel.keys()).contains_exactly_in_any_order(["v", "age", "khan", "n"]) # هیچ شناسه‌ای نیست
	DayStats.sent(next)
	assert_dict(DayStats.parcel(next)).is_empty()
	DayStats.forget()
	var later: Dictionary = DayStats.parcel(next + DAY)
	assert_int(int(later["n"]["battles"])).is_equal(1)


func test_the_address_is_the_plain_page_of_the_same_server() -> void:
	assert_str(GameNews.address("wss://play.example.ir/ws")).is_equal("https://play.example.ir/news")
	assert_str(GameNews.address("ws://127.0.0.1:8787")).is_equal("http://127.0.0.1:8787/news")


func test_the_letter_shows_each_prize_and_never_covers_the_messenger() -> void:
	var prizes: Dictionary = {"id": "p", "coins": 500, "gems": 0, "note": "یادداشت"}
	var card: NewsCard = auto_free(NewsCard._gift_card(prizes))
	card.settings_path = SETTINGS
	add_child(card)
	assert_int(card._prizes.size()).is_equal(1)
	assert_str((card.find_child("NewsText", true, false) as Label).text).is_equal("یادداشت")
	_news("", "", {"id": "long", "title": "عنوان", "text": "متن بلند ".repeat(44)})
	var long: NewsCard = auto_free(NewsCard.due(SettingsStore.new(), SaveData.new()))
	long.settings_path = SETTINGS
	add_child(long)
	long.size = Vector2(720, 1280)
	await await_millis(300)
	assert_float(long._column.position.y).is_greater(200.0)
	assert_float(long.yes.get_global_rect().end.y).is_less_equal(1280.0)
