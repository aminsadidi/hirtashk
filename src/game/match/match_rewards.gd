class_name MatchRewards
extends RefCounted
## پاداش پایان مسابقه: صندوق (برد)، پیشرفت مأموریت‌های روزانه و جایزه‌ی سنگر رویداد هفته (فقط بازی سریع).


## نوع صندوقی که افتاد یا "".
static func apply(session: MatchSession, story: bool, path: String = "", now: int = -1) -> String:
	if session.state.winner < 0:
		return "" # بدون نتیجه (مثلاً سرور بسته شد): نه صندوق، نه مأموریت، نه جایزه
	var t: int = now if now >= 0 else int(Time.get_unix_time_from_system())
	var won: bool = session.state.winner == 0
	var chest: String = PlayerData.on_match_end(won, path)
	PlayerData.record_missions(Missions.summarize(session.state, 0, session.rajaz_called), path, t)
	if not story:
		var bonus: int = WeeklyEvent.bonus_for(session.state, won, t, PlayerData.content())
		if bonus > 0:
			var data: SaveData = PlayerData.load(path)
			data.player.collection.coins += bonus
			PlayerData.save(data, path)
	return chest
