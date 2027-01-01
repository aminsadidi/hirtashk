class_name Board
extends Control
## تخته‌ی بازی (عمودی): نمایش وضعیت MatchSession، رها کردن کارت، پایان نوبت و انیمیشن رویدادها.

## وقتی بازیکن دکمه‌ی پایان نوبت را زد.
signal end_turn_pressed
## وقتی مسابقه تمام شد؛ winner = ۰ (بازیکن)، ۱ (بات) یا MatchState.DRAW.
signal match_finished(winner: int)

const MAX_TURNS: int = 6
const TURN_SECONDS: float = 30.0
## سهم فاصله‌ی بالای سنگرها از فضای اضافه‌ی صفحه‌های بلند.
const PUZZLE_FACE: Texture2D = preload("res://assets/art/prologue/simorgh_face.webp")
const TALL_TILE_SHARE: float = 0.3 # سهم کاشی سنگرها از جای خالی، برای خط درشت‌تر قانون
const TALL_TOP_SHARE: float = 1.0 / 3.0
const HAND_SHIFT: float = 14.0 # کارت‌ها از گوشه‌ی چپشان چیده می‌شوند
const MATCHMAKING_SCENE: String = "res://scenes/online/matchmaking.tscn"
const MENU_SCENE: String = "res://scenes/menu/main_menu.tscn"
const CHESTS_SCENE: String = "res://scenes/chests/chests_screen.tscn"
const PLACE_BUZZ_MS: int = 8
const VERDICT_STEP: float = 0.4
const VERDICT_HOLD: float = 0.6
const RESULT_SCENE: PackedScene = preload("res://scenes/match/result_screen.tscn")
const HIDDEN_NAME_FMT: String = "BOARD_REVEALS_FMT" # سنگر پنهان می‌گوید کدام نوبت رو می‌شود
const MATCH_END_BUZZ_MS: int = 80
const HOT_STAKE: int = 4
const OPP_MEDALLION: float = 58.0
const OFFLINE_RETRY_SECONDS: float = 2.0
const TICK_FROM_SECONDS: int = 5
const WORD_SECONDS: float = 5.0
const REPLAY_LOOK_SECONDS: float = 1.1 # بازپخش: نگاه به دست پیش از حرکت، و به حرکت پیش از رو شدن
const REPLAY_MOVE_SECONDS: float = 0.9
const NOTE_AFTER_SPLASH: float = 1.5 # قانون خوان پس از کنار رفتن «در برابر»

@onready var card_manager: CardManager = %CardManager
@onready var hand: PlayerHand = %Hand
@onready var locations: Array[Node] = %Locations.get_children()
@onready var _farr_label: Label = %FarrLabel
@onready var _farr_orb: FarrOrb = %FarrOrb
@onready var _turn_label: Label = %TurnLabel
@onready var _timer_label: Label = %TimerLabel
@onready var _stake_bar: StakeBar = %StakeBar
@onready var _farman_button: FarmanBar = %FarmanButton
@onready var _end_turn_button: Button = %EndTurnButton
@onready var _top_bar: Control = %TopBar
@onready var _bubble: TauntBubble = %TauntBubble
@onready var _opponent_label: Label = %OpponentLabel

## بیشترین پهنای برچسب حریف در نوار بالا و کوچک‌ترین قلمش.
const OPPONENT_WIDTH: float = 264.0
const OPPONENT_FONT_MIN: int = 22

var session: MatchSession
var _result_screen: ResultScreen
var _moment: LegendMoment
var _standing: Dictionary = {} # سنگرها پیش از آخرین نوبت، برای «پیروزی ماندگار»
var _renderer: BoardRenderer
var _farman: FarmanUi
var _taunts: TauntTracker
var _tape: ReplayTape = ReplayTape.new()
var _deck_pile: DeckPile
var _opp_hand: OpponentHandBadge
var _emotes: EmoteBar
var _speed: SpeedButton
var _shown_left: int = -1
var _warmup: BattleWarmup
var _my_bubble: TauntBubble
var _busy: bool = false
var _left: bool = false
## بازیکن وسط حل نوبت (یا انتظار حریف) عقب‌نشینی را تأیید کرده؛ همین که بشود انجام می‌شود.
var _retreat_asked: bool = false
## برچسب حریف الان پیام «حریف قطع شد» را نشان می‌دهد.
var _opp_notice: bool = false
var _time_left: float = TURN_SECONDS
var _last_tick: int = 0
## false = نوبت زمان ندارد (آموزش: بازیکن تازه‌کار باید وقت خواندن داشته باشد، نه اینکه نوبتش خودکار تمام شود).
var timed: bool = true
## true = تخته درون صحنه‌ی دیگری است (آموزش) که خودش با «بازگشت» بیرون می‌رود؛ تخته فقط بزرگ‌نما و کشیدن را می‌بندد.
var hosted: bool = false
var _shown_turn: int = 0
var _turn_pips: TurnPips
## اگر پر باشد (آموزش)، دکمه‌ی بزرگ نتیجه به این صحنه می‌رود، نه به بازی دوباره.
var continue_to: String = ""
var _opp_medallion: CommanderMedallion
var _tile_extra: float = 0.0
## نمایش دوباره‌ی عقب‌افتاده تا کشیدن کارت تمام شود.
var _render_after_drag: bool = false
## فرمان در پیش‌بینی قدرتی که روی سنگرهاست حساب شده؟
var _farman_shown: bool = false


func _ready() -> void:
	_renderer = BoardRenderer.new(card_manager, hand, locations)
	_farman = FarmanUi.new()
	add_child(_farman)
	_farman.setup(_farman_button, _renderer, locations)
	_farman.targeting_changed.connect(_on_farman_changed)
	hand.can_take = _can_move
	hand.on_board = _pointer_on_board
	hand.card_returned.connect(_on_card_returned)
	_end_turn_button.pressed.connect(end_turn_pressed.emit)
	_end_turn_button.pressed.connect(_end_turn)
	UiMotion.add_press_bounce(_end_turn_button)
	add_child(FrameWatch.new())
	SkyLook.apply(($Background as CanvasItem).material as ShaderMaterial)
	if SettingsStore.light():
		(($Background as CanvasItem).material as ShaderMaterial).set_shader_parameter("detail", 0.0)
	BakedShader.apply($Background as ColorRect) # پس‌زمینه‌ی سنگین کم‌نرخ رسم می‌شود (کارایی گوشی)
	_stake_bar.rajaz_pressed.connect(_on_rajaz)
	_explain_on_tap(_farr_orb, "WORD_FARR")
	_explain_on_tap(%StakeLabel as Control, "WORD_STAKE")
	_stake_bar.retreat_confirmed.connect(_on_retreat)
	for i: int in locations.size():
		var side: LocationSide = (locations[i] as LocationColumn).player_side
		side.can_drop = _can_drop.bind(i)
		side.can_move = _can_move
		side.card_played.connect(_on_card_played.bind(i))
		side.drop_rejected.connect(_on_drop_rejected.bind(i))
	_turn_pips = TurnPips.new(MAX_TURNS)
	_turn_label.add_sibling(_turn_pips)
	_fit_tall_screen()
	for column: Node in locations:
		(column as LocationColumn).tile_tapped.connect(_on_tile_tapped)
	set_turn(1)
	set_farr(0, 0)
	await get_tree().process_frame # صبر برای چیدمان کامل ظرف‌ها
	if not _alive(): # همان لحظه صفحه عوض شد؛ ساختن کارت بیرون از درخت در نسخه‌ی انتشار بازی را می‌بندد
		return
	if session == null and not ReplaySession.next.is_empty():
		_start_replay()
	elif session == null and PuzzleRun.active:
		_start_puzzle()
	elif session == null and not FestivalRun.active.is_empty():
		attach(FestivalRun.make_session())
		_say(tr("FESTIVAL_SHORT_" + FestivalRun.active.to_upper()))
	elif session == null:
		var story_session: MatchSession = StoryRun.make_session()
		attach(story_session if story_session != null else MatchSession.start_default(), StoryRun.taunts if story_session != null else {})
		if story_session != null and not StoryRun.opponent_title.is_empty():
			VersusSplash.play(self, tr("RESULT_YOU"), StoryRun.opponent_title, medallion_for(0), medallion_for(1)) # خوان هم مثل آنلاین با «در برابر» شروع می‌شود
		if story_session != null and not story_session.khan_note.is_empty():
			get_tree().create_timer(NOTE_AFTER_SPLASH).timeout.connect(func() -> void:
				if is_instance_valid(self) and not _left:
					_say(story_session.khan_note))


## معمای روز: بی‌زمان، بی‌گرو و بی‌فرمان؛ سیمرغ معما را می‌گوید.
func _start_puzzle() -> void:
	timed = false
	_stake_bar.puzzle_mode()
	attach(PuzzleRun.make_session())
	if session != null:
		_say(tr("PUZZLE_INTRO"))


## بازپخش یک نبرد ضبط‌شده: تخته قفل است و نوبت‌ها خودشان پیش می‌روند.
func _start_replay() -> void:
	timed = false
	var replay: ReplaySession = ReplaySession.open(ReplaySession.next)
	if replay == null: # نبرد خیلی قدیمی با کارتی که دیگر نیست
		_leave(ReplaySession.back_to)
		return
	_stake_bar.replay_mode(_leave)
	attach(replay)
	_add_speed()
	_play_replay(replay)


func _play_replay(replay: ReplaySession) -> void:
	_set_busy(true)
	_end_turn_button.text = tr("REPLAY_WATCHING")
	while replay.has_turn():
		await get_tree().create_timer(REPLAY_LOOK_SECONDS).timeout
		if not _alive():
			return
		replay.show_moves()
		if not replay.pending.is_empty():
			Sfx.play("card_place")
			_render()
			await get_tree().create_timer(REPLAY_MOVE_SECONDS).timeout
			if not _alive():
				return
		await _show_events(replay.end_turn())
		if not _alive():
			return
		_render()
	if replay.state.end_reason != "retreat":
		await _play_verdicts()
		if not _alive():
			return
	Sfx.play("win" if replay.state.winner == 0 else "lose")
	var ask: AskCard = AskCard.make(ResultScreen.TITLES[ResultScreen.outcome(replay.state)], "REPLAY_DONE", "REPLAY_AGAIN", "COMMON_BACK", func(again: bool) -> void:
		if again:
			get_tree().reload_current_scene()
		else:
			_leave())
	ask.z_index = 100 # روی کارت‌ها
	ask.theme = preload("res://assets/theme/game_theme.tres")
	add_child(ask)


## جلسه را وصل و وضعیتش را کامل نمایش می‌دهد؛ taunts (اختیاری) تیکه‌های حریف در بازی داستانی.
func attach(new_session: MatchSession, taunts: Dictionary = {}) -> void:
	if new_session == null:  # جلسه ساخته نشد (داده‌ی ناسازگار): به منو برمی‌گردیم نه کرش
		push_error("Board.attach: session is null")
		_leave()
		return
	session = new_session
	if not session.updated.is_connected(_on_session_updated):
		session.updated.connect(_on_session_updated)
		session.opponent_ready.connect(_say.bind(tr("BOARD_OPPONENT_READY")))
		if session is OnlineSession:
			(session as OnlineSession).opponent_presence_changed.connect(_on_opponent_presence)
			_add_emotes(session as OnlineSession)
	if not session.is_online() and timed:
		_add_speed()
	_show_opponent(_opponent_text())
	_add_opponent_medallion()
	_time_left = session.turn_seconds()
	_last_tick = 0
	_renderer.clear()
	if _renderer.levels.is_empty():
		_renderer.levels = card_levels(PlayerData.load().player.collection)
	_render_after_drag = false
	if _warmup == null:
		_warmup = BattleWarmup.new()
		add_child(_warmup)
	_warmup.want_match(session.state, _renderer.levels)
	_warmup.want_sounds()
	if Music.instance() != null:
		Music.instance().play(Music.next_battle(session.story and StoryRun.current_boss))
	_render()
	_taunts = TauntTracker.new(taunts) if not taunts.is_empty() else null
	_opponent_says(_taunts.start_line() if _taunts != null else "")
	_refresh_opponent_label()


## سطح کارت‌های بازیکن (شناسه -> سطح)؛ کارت‌های خودش در نبرد هم تصویر رده‌ی خودشان را نشان می‌دهند.
static func card_levels(collection: Collection) -> Dictionary:
	var levels: Dictionary = {}
	for id: String in collection.cards:
		levels[id] = collection.level_of(id)
	return levels


## «پهلوان ۱۲۳۴، امتیاز ۱۰۴۰»؛ در داستان عنوان خوان؛ بدون اطلاعات حریف همان «حریف». حریف ربات و انسان یکسان نشان داده می‌شوند.
func _opponent_text() -> String:
	if session is PuzzleSession:
		return tr("PUZZLE_TITLE")
	if session is ReplaySession and not String((session as ReplaySession).entry.get("opponent", "")).is_empty():
		return (session as ReplaySession).entry["opponent"]
	var online: OnlineSession = session as OnlineSession
	if online == null and session != null and session.story and not StoryRun.opponent_title.is_empty():
		return StoryRun.opponent_title
	if online == null or online.opponent_name.is_empty():
		return tr("BOARD_OPPONENT")
	if online.opponent_rating >= 0:
		return tr("BOARD_OPPONENT_RATED_FMT") % [online.opponent_name, Fa.digits(online.opponent_rating)]
	return online.opponent_name


## نمایش دوباره‌ی افزایشی: کارت‌های بدون تغییر همان گره‌ها می‌مانند.
func refresh() -> void:
	_render()


## حریف آنلاین قطع است؟ متن برچسب حریف با ثانیه‌ی باقی‌مانده عوض می‌شود (بدون شبکه؛ فقط ساعت محلی).
func _opponent_down() -> bool:
	var online: OnlineSession = session as OnlineSession
	return online != null and not online.opponent_connected and online.state.phase == MatchState.PHASE_ACTION


func _refresh_opponent_label() -> void:
	var text: String = _opponent_text()
	_opp_notice = _opponent_down()
	if _opp_notice:
		var left: int = (session as OnlineSession).opponent_grace_seconds()
		text = tr("BOARD_OPPONENT_DOWN_FMT") % Fa.digits(left) if left > 0 else tr("BOARD_OPPONENT_DOWN")
	if _opponent_label.text != text:
		_show_opponent(text)


## متن بلند (نام و امتیاز، «حریف قطع شد») اول ریزتر و در آخر با «…» کوتاه می‌شود؛ وگرنه نوار بالا و کل تخته از صفحه بیرون می‌زند.
func _show_opponent(text: String) -> void:
	_opponent_label.remove_theme_font_size_override("font_size")
	_opponent_label.text_overrun_behavior = TextServer.OVERRUN_NO_TRIMMING
	_opponent_label.custom_minimum_size.x = 0.0
	_opponent_label.text = text
	var font_size: int = _opponent_label.get_theme_font_size("font_size")
	while _opponent_label.get_minimum_size().x > OPPONENT_WIDTH and font_size > OPPONENT_FONT_MIN:
		font_size -= 1
		_opponent_label.add_theme_font_size_override("font_size", font_size)
	if _opponent_label.get_minimum_size().x > OPPONENT_WIDTH:
		_opponent_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		_opponent_label.custom_minimum_size.x = OPPONENT_WIDTH


func _on_opponent_presence() -> void:
	_refresh_opponent_label()
	if session.state.phase == MatchState.PHASE_ENDED:
		return # نبرد تمام شده؛ رفتن حریف «برگشت» نیست
	if not _opponent_down():
		Sfx.play("opponent_back")
		_say(tr("BOARD_OPPONENT_BACK"))
	else:
		Sfx.play("opponent_away")


## سرعت ×۲ فقط در نبرد معمولی آفلاین؛ آموزش و معما آهسته می‌مانند.
func _add_speed() -> void:
	if _speed != null:
		return
	_speed = SpeedButton.new()
	_speed.name = "SpeedButton"
	_farr_orb.add_child(_speed)
	_speed.position = Vector2(_farr_orb.size.x - SpeedButton.SIZE.x, -SpeedButton.SIZE.y - 2.0)


## دکمه‌ی جمله‌های آماده بالای گوی فرّ، روبه‌روی دسته‌ی کارت؛ جمله‌ی خودم بالای دست من می‌آید.
func _add_emotes(online: OnlineSession) -> void:
	if _emotes != null:
		return
	_emotes = EmoteBar.new()
	_emotes.name = "EmoteBar"
	_farr_orb.add_child(_emotes)
	_emotes.position = Vector2(_farr_orb.size.x - EmoteBar.BUTTON.x, -EmoteBar.BUTTON.y - 2.0)
	_my_bubble = _bubble.twin()
	_my_bubble.name = "MyBubble"
	add_child(_my_bubble)
	_emotes.picked.connect(func(id: int) -> void:
		if online.send_emote(id):
			Sfx.play("select")
			var face: Texture2D = _player_face(0)
			_my_bubble.speak(EmoteBar.text_of(id), tr("EMOTE_ME"), face if face != null else session.state.players[0].commander_id, true, _emotes.global_position.y - 28.0))
	online.emote_received.connect(func(id: int) -> void:
		if not _emotes.muted:
			Sfx.play("tab")
			_opponent_says(EmoteBar.text_of(id)))


## واژه‌های بازی (فرّ، گرو) با لمس خودشان معنی می‌شوند.
func _explain_on_tap(target: Control, key: String) -> void:
	target.mouse_filter = Control.MOUSE_FILTER_STOP
	target.gui_input.connect(func(event: InputEvent) -> void:
		var click: InputEventMouseButton = event as InputEventMouseButton
		if click != null and click.button_index == MOUSE_BUTTON_LEFT and not click.pressed and not _renderer.is_dragging():
			Sfx.play("tab")
			_bubble.say(tr(key), _top_bar, WORD_SECONDS))


func _say(line: String) -> void:
	_bubble.say(line, _top_bar)


## حرف حریف با چهره و نامش، زیر نوار بالا سمت خودش.
func _opponent_says(line: String) -> void:
	var face: Texture2D = _player_face(1)
	var online: OnlineSession = session as OnlineSession
	var speaker: String = online.opponent_name if online != null and not online.opponent_name.is_empty() else _opponent_text()
	_bubble.speak(line, speaker, face if face != null else session.state.players[1].commander_id, false, _top_bar.global_position.y + _top_bar.size.y + 24.0)


## فرّ باقی‌مانده؛ وقتی همه‌اش خرج شد یا هیچ کارت دست با آن بازی‌شدنی نیست، دکمه‌ی پایان نوبت می‌تپد.
func set_farr(current: int, maximum: int, nothing_to_play: bool = false) -> void:
	_farr_label.text = Fa.digits(current)
	_farr_orb.show_farr(current, maximum)
	UiMotion.nudge(_end_turn_button, maximum > 0 and (current == 0 or nothing_to_play) and not _end_turn_button.disabled)


func set_turn(turn: int) -> void:
	_turn_label.text = tr("BOARD_TURN_FMT") % [Fa.digits(turn), Fa.digits(MAX_TURNS)]
	if _turn_pips != null:
		_turn_pips.set_turn(turn)
	if turn > _shown_turn and _shown_turn > 0 and is_inside_tree():
		Sfx.play("climax" if turn == MAX_TURNS else "turn_start")
		Juice.sweep_banner(self, tr("BOARD_FINAL_TURN") if turn == MAX_TURNS else tr("BOARD_TURN_BANNER_FMT") % Fa.digits(turn))
		if session != null and session.khan_turns.has(turn): # قانون خوان همین نوبت دست به کار شد
			_say(session.khan_note)
	_shown_turn = turn
	_heat_music()


## موسیقی با بازی اوج می‌گیرد: دو نوبت مانده به آخر نیمه، نوبت آخر یا پس از رجز کامل.
func _heat_music() -> void:
	var music: Music = Music.instance()
	if music == null or session == null or session.state.phase == MatchState.PHASE_ENDED:
		return
	music.set_intensity(music_heat(session.state.turn, session.state.stake))


static func music_heat(turn: int, stake: int) -> float:
	if turn >= MAX_TURNS or stake >= HOT_STAKE:
		return 1.0
	return 0.5 if turn >= MAX_TURNS - 2 else 0.0


func _process(delta: float) -> void:
	_show_drop_hints()
	if _opp_notice or _opponent_down():
		_refresh_opponent_label()
	if _render_after_drag and not _renderer.is_dragging():
		_render()
	if session == null or _busy or session.state.phase != MatchState.PHASE_ACTION:
		return
	_timer_label.visible = timed
	if not timed:
		return
	_time_left -= delta
	_tick_last_seconds()
	var left: int = maxi(0, ceili(_time_left))
	if left != _shown_left: # نوشته فقط ثانیه‌ای یک بار ساخته می‌شود، نه هر فریم
		_shown_left = left
		_timer_label.text = tr("BOARD_TIME_FMT") % Fa.digits(left)
	if _time_left <= 0.0:
		_end_turn()


## پنج ثانیه‌ی آخر نوبت‌های زمان‌دار، هر ثانیه یک تیک.
func _tick_last_seconds() -> void:
	var left: int = ceili(_time_left)
	if left == _last_tick or left < 1 or left > TICK_FROM_SECONDS:
		return
	_last_tick = left
	Sfx.play("timer_tick")


## لمس کاشی سنگر رو‌شده قانونش را درشت نشان می‌دهد؛ وسط کشیدن کارت یا انتخاب هدف فرمان نه.
func _on_tile_tapped(shown_id: String, name_fa: String) -> void:
	if _left or _renderer.is_dragging() or (_farman.targeting != null and _farman.targeting.is_targeting()):
		return
	LocationZoom.open(self, shown_id, name_fa)


## گوشی‌های بلند (۲۰:۹، نمای ۷۲۰×۱۶۰۰): یک‌سوم فضای اضافه بالای سنگرها می‌رود و بقیه زیرشان،
## و دست به پایین ناحیه‌اش می‌چسبد، نه اینکه وسط صفحه معلق بماند و زیرش خالی شود. در ۱۲۸۰ فضای اضافه‌ای نیست.
## بخشی از همین فضا به کاشی سنگرها می‌رسد تا قانون درشت‌تر خوانده شود.
func _fit_tall_screen() -> void:
	var hand_area: Control = hand.get_parent() as Control
	var spacer: Control = Control.new()
	spacer.name = "TallSpacer"
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	spacer.hide() # پنهان فاصله‌ی VBox هم نمی‌گیرد
	%Locations.add_sibling(spacer)
	spacer.get_parent().move_child(spacer, (%Locations as Node).get_index())
	var hand_min: float = hand_area.custom_minimum_size.y
	var gap_below: float = hand_min - hand.position.y
	hand_area.resized.connect(func() -> void:
		var extra: float = hand_area.size.y - hand_min + (spacer.custom_minimum_size.y if spacer.visible else 0.0) + _tile_extra
		_tile_extra = floorf(clampf(extra * TALL_TILE_SHARE, 0.0, LocationColumn.TILE_EXTRA_MAX))
		for column: Node in locations:
			(column as LocationColumn).set_tile_extra(_tile_extra)
		extra -= _tile_extra
		var top: float = floorf(maxf(extra, 0.0) * TALL_TOP_SHARE)
		spacer.custom_minimum_size.y = top
		spacer.visible = top > 0.0
		hand.position = Vector2(hand_area.size.x * 0.5 - HAND_SHIFT, hand_area.size.y - gap_below)) # روی تبلت پهن هم وسط


## هنگام کشیدن کارت، لاین‌هایی که آن را می‌پذیرند روشن می‌شوند.
func _show_drop_hints() -> void:
	var dragging: Card = (hand as BattleHand).held_card() if hand is BattleHand else null
	for i: int in locations.size():
		(locations[i] as LocationColumn).set_drop_hint(dragging != null and _can_drop(dragging, i))


## کارت‌ها فقط وقتی کشیده یا رها می‌شوند که نوبت باز است: در حل نوبت، پس از پایان مسابقه و هنگام انتخاب هدف فرمان نه.
func _interaction_open() -> bool:
	if session == null or _busy or _left or session.state.phase != MatchState.PHASE_ACTION:
		return false
	return _farman.targeting == null or not _farman.targeting.is_targeting()


## uid کارت؛ کارتِ تازه‌ساخته تا پر شدن اطلاعاتش -۱ است.
func _uid_of(card: Card) -> int:
	return int(card.card_info.get("uid", -1))


## کارت گذاشته‌شده‌ی همین نوبت هنوز جابه‌جا یا پس‌گرفتنی است؛ کارت‌های نوبت‌های قبل قفل‌اند.
func _can_move(card: Card) -> bool:
	return _interaction_open() and session.is_pending(_uid_of(card))


func _can_drop(card: Card, loc: int) -> bool:
	if not _interaction_open():
		return false
	var uid: int = _uid_of(card)
	return session.can_move(uid, loc) if session.is_pending(uid) else session.can_play(uid, loc)


func _on_card_played(card: Card, loc: int) -> void:
	var uid: int = _uid_of(card)
	var moving: bool = session.is_pending(uid)
	var ok: bool = session.move_pending(uid, loc) if moving else session.play(uid, loc)
	_free_card_history()
	if ok:
		Sfx.play("card_move" if moving else "card_place")
		Juice.flash_ring(self, card)
		Haptics.buzz(PLACE_BUZZ_MS)
		_after_pending_change()
	else:
		_render()


## کارت گذاشته‌شده‌ی این نوبت دوباره به دست آمد.
func _on_card_returned(card: Card) -> void:
	_free_card_history()
	var before: int = session.pending.size()
	if session.unplay(_uid_of(card)):
		Sfx.play("card_return")
		if session.pending.size() < before - 1: # کارتی که به این یکی بند بود هم برمی‌گردد
			_render()
		_after_pending_change()
	else:
		_render()


## انگشت روی یکی از سه ستون است؟ بیرون از آن‌ها، کارت گذاشته‌شده به دست برمی‌گردد.
func _pointer_on_board() -> bool:
	var at: Vector2 = get_global_mouse_position()
	return locations.any(func(column: Node) -> bool: return (column as Control).get_global_rect().has_point(at))


## کارت روی سنگر رها شد ولی جا نگرفت؛ دلیلش را کوتاه می‌گوید (رها کردن روی همان سنگر خودِ کارت بی‌صدا برمی‌گردد).
func _on_drop_rejected(card: Card, loc: int) -> void:
	if session == null or _busy:
		return
	var uid: int = _uid_of(card)
	if session.pending_location(uid) == loc:
		return
	Sfx.play("invalid")
	var key: String = "BOARD_DROP_INVALID"
	if (locations[loc] as LocationColumn).player_side.get_card_count() >= session.slots_in(loc):
		key = "BOARD_DROP_FULL"
	elif not session.is_pending(uid) and not session.can_afford(uid):
		key = "BOARD_DROP_FARR"
	_say(tr(key))


## فریم‌ورک برای هر رها کردن یک HistoryElement (از نوع Object، بدون شمارش مرجع) می‌سازد و هرگز آزاد نمی‌کند؛
## ما undo فریم‌ورک را به کار نمی‌بریم، پس بلافاصله آزادشان می‌کنیم تا در طول مسابقه نشت نکنند.
func _free_card_history() -> void:
	for element: HistoryElement in card_manager.history:
		element.free()
	card_manager.history.clear()


## بعد از گذاشتن، جابه‌جایی یا پس‌گرفتن کارت: فرّ، پیش‌نمایش قدرت، فرمان و قفل‌ها.
func _after_pending_change() -> void:
	_show_farr()
	_show_preview()
	_farman.refresh(session, _busy)
	_apply_locks()


func _show_preview() -> void:
	_farman_shown = session.farman_pending()
	if session.pending.is_empty():
		for column: LocationColumn in locations:
			column.restore_totals()
	else:
		PowerPreview.show(locations, session.preview())


## فرمان به صف رفت یا برداشته شد: پیش‌بینی قدرت سنگرها هم با آن عوض می‌شود.
func _on_farman_changed() -> void:
	_apply_locks()
	if session != null and not _busy and session.farman_pending() != _farman_shown:
		_farman_shown = session.farman_pending()
		_show_preview()


## قفل کشیدن را به همه‌ی کارت‌های دست و تخته می‌رساند.
func _apply_locks() -> void:
	if session == null:
		return
	hand.locked = not _interaction_open()
	for column: LocationColumn in locations:
		column.player_side.refresh_locks()


func _end_turn() -> void:
	if _busy or session == null or session.state.phase != MatchState.PHASE_ACTION:
		return
	if not session.can_submit():
		_say(tr("BOARD_RECONNECTING"))
		_time_left = OFFLINE_RETRY_SECONDS
		return
	_set_busy(true)
	Sfx.play("end_turn")
	if session.is_online():
		_say(tr("BOARD_WAITING_OPPONENT"))
	_tape.before(session)
	_standing = LegendWin.standing(session.state)
	@warning_ignore("redundant_await")
	var events: Array[GameEvent] = await session.end_turn_async()
	if not _alive():
		return
	_tape.after(events)
	await _warmup.ready_for(session.state, _renderer.levels)
	if not _alive():
		return
	await _show_events(events)
	if not _alive():
		return
	_render()
	_opponent_says(_taunts.check(session.state) if _taunts != null else "")
	_set_busy(false)
	_time_left = session.turn_seconds()
	_last_tick = 0
	if session.state.phase == MatchState.PHASE_ENDED:
		_show_result(not _retreat_asked)
	elif _retreat_asked:
		_on_retreat()


func _show_events(events: Array[GameEvent]) -> void:
	_renderer.stage_opponent(session, events)
	_renderer.live_totals()
	if _speed != null:
		_speed.begin()
	await EventAnimator.play(self, _renderer.cards, events, session.state.db, _renderer)
	if _speed != null and is_instance_valid(_speed):
		_speed.finish()


## تغییر از سرور بیرون از نوبت خودمان (رجز حریف، پایان مسابقه با قطع یا عقب‌نشینی حریف).
func _on_session_updated() -> void:
	if _busy:
		return
	_render()
	_sync_clock()
	if session.state.phase == MatchState.PHASE_ENDED:
		_show_result()


## شمارنده را با مهلت سرور یکی می‌کند: پس از قطع و وصل یا برگشتن از پس‌زمینه، زمان محلی کهنه است.
func _sync_clock() -> void:
	var online: OnlineSession = session as OnlineSession
	if online != null and online.has_deadline() and not _busy:
		_time_left = online.turn_seconds()


func _set_busy(busy: bool) -> void:
	if busy:
		UiMotion.nudge(_end_turn_button, false)
	_busy = busy
	if busy:
		_renderer.cancel_drags() # مثلاً زمان وسط کشیدن تمام شد؛ کارت به دست یا جایگاهش برمی‌گردد
	_apply_locks()
	_end_turn_button.disabled = busy
	_end_turn_button.text = tr("BOARD_RESOLVING") if busy else tr("BOARD_END_TURN") # در حین نبرد دکمه می‌گوید چه می‌گذرد
	if session != null:
		_stake_bar.refresh(session, busy)
		_farman.refresh(session, busy)
		_show_farr()


## بعد از هر await: تخته هنوز زنده و در درخت است (مثلاً با بازگشت اندروید نرفته باشد).
func _alive() -> bool:
	return is_instance_valid(self) and is_inside_tree() and not _left


func _on_rajaz() -> void:
	if _busy or session == null: # لمس زودتر از رسیدن جلسه
		return
	if session.rajaz():
		Sfx.play("rajaz")
		Haptics.buzz(EventAnimator.BUZZ_RAJAZ_MS)
		_stake_bar.refresh(session, _busy)
	elif not session.can_submit():
		_say(tr("BOARD_RECONNECTING"))


func _on_retreat() -> void:
	if session == null or session.state.phase != MatchState.PHASE_ACTION:
		return
	if _busy:
		_retreat_asked = true
		if session.is_waiting():
			session.retreat() # انتظار حریف (تا ۳۰ ثانیه) همین‌جا تمام می‌شود
		return
	if session is PuzzleSession:
		_leave()
		return
	Sfx.play("retreat")
	session.retreat()
	_show_result(false)


## مدال بازیکن player: چهره‌ای که خودش انتخاب کرده (در داستان، چهره‌ی حریفِ داستان)، وگرنه فرمانده‌ی دسته‌اش.
func medallion_for(player: int) -> CommanderMedallion:
	var medal: CommanderMedallion = CommanderMedallion.make(VersusSplash.MEDAL)
	var face: Texture2D = _player_face(player)
	if face != null:
		medal.set_portrait(face)
	else:
		medal.set_commander(session.state.players[player].commander_id)
	return medal


## چهره‌ی انتخابی بازیکن player، یا null.
func _player_face(player: int) -> Texture2D:
	if player == 0:
		return Avatars.texture(AccountStore.load_from().avatar)
	var online: OnlineSession = session as OnlineSession
	return Avatars.texture(online.opponent_avatar) if online != null else _opponent_face()


## چهره‌ی حریفِ داستان (در بازپخش هم)، وگرنه null.
func _opponent_face() -> Texture2D:
	if session is ReplaySession:
		var path: String = String((session as ReplaySession).entry.get("face", ""))
		return load(path) as Texture2D if not path.is_empty() and ResourceLoader.exists(path) else null
	return StoryRun.opponent_face() if session.story else null


## مدال کوچک فرمانده‌ی حریف کنار نامش (یک بار)، تا بازیکن بداند با چه فرمانی روبه‌روست.
func _add_opponent_medallion() -> void:
	if _opp_medallion != null:
		return
	_opp_medallion = CommanderMedallion.make(OPP_MEDALLION)
	_opp_medallion.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var row: Node = _opponent_label.get_parent()
	row.add_child(_opp_medallion)
	row.move_child(_opp_medallion, _opponent_label.get_index() + 1)
	_opp_hand = OpponentHandBadge.new()
	_opp_hand.name = "OpponentHand"
	_opp_medallion.add_child(_opp_hand)
	_opp_hand.position = Vector2((OPP_MEDALLION - _opp_hand.size.x) * 0.5, OPP_MEDALLION - _opp_hand.size.y * 0.5)


func _render() -> void:
	if _renderer.is_dragging():
		_render_after_drag = true # کارتِ در دست نباید زیر دست بازیکن جابه‌جا یا حذف شود
		return
	_render_after_drag = false
	_renderer.render(session)
	_show_preview()
	set_turn(session.state.turn)
	_show_farr()
	_stake_bar.refresh(session, _busy)
	_farman.refresh(session, _busy)
	var opponent: PlayerState = session.state.players[1]
	var face: Texture2D = _opponent_face()
	if session is PuzzleSession:
		face = PUZZLE_FACE
	if face != null:
		_opp_medallion.set_portrait(face)
	else:
		_opp_medallion.set_commander(opponent.commander_id)
	_opp_medallion.set_state(false, opponent.farman_used and not session is PuzzleSession) # فرمانش را که داد خاکستری می‌شود
	_settle()


## یک فریم بعد، وقتی چیدمان نهایی شد، کارت‌ها را روی خانه‌ها می‌نشاند.
func _settle() -> void:
	await get_tree().process_frame
	if is_inside_tree():
		_renderer.relayout()
		_apply_locks()
		_show_preview()


func _show_farr() -> void:
	var left: int = session.farr_left()
	var playable: bool = false
	if hand is BattleHand:
		for card: Card in (hand as BattleHand).cards():
			if card is BoardCard:
				var uid: int = _uid_of(card)
				if uid >= 0:
					(card as BoardCard).show_cost(session.next_cost(uid))
				var affordable: bool = session.can_afford(uid)
				playable = playable or affordable
				# در حین نبرد دست قفل است؛ کم‌رنگ‌کردنش فقط دست را مرده نشان می‌دهد.
				(card as BoardCard).set_affordable(_busy or affordable)
	for i: int in locations.size():
		(locations[i] as LocationColumn).player_side.set_capacity(session.slots_in(i))
		(locations[i] as LocationColumn).opponent_side.set_capacity(RulesEngine.location_capacity(session.state, i, 1))
	set_farr(left, session.state.players[0].farr, not playable)
	_show_deck_left()


## شمار کارت‌های مانده در دسته، بالای دکمه‌ی پایان نوبت.
func _show_deck_left() -> void:
	if _deck_pile == null:
		_deck_pile = DeckPile.new()
		_deck_pile.name = "DeckPile"
		_end_turn_button.add_child(_deck_pile)
		_deck_pile.position = Vector2(0.0, -_deck_pile.size.y - 6.0)
	_deck_pile.visible = not session is PuzzleSession # معما یک نوبت است و دسته ندارد
	_deck_pile.set_count(session.deck_left())
	if _opp_hand != null:
		_opp_hand.set_count(session.opponent_hand_left())


func _show_result(verdicts: bool = true) -> void:
	_set_busy(true)
	# جایزه و ثبت داستان پیش از انیمیشن، تا بستن بازی در میانه چیزی را گم نکند.
	_count_battle()
	var puzzle: Dictionary = PuzzleRun.record(session.state.winner) if session is PuzzleSession else {}
	var chest: String = MatchRewards.apply(session, session.story) if puzzle.is_empty() else String(puzzle["chest"])
	var gems: int = 0
	if session.story:
		gems = StoryRun.record(session.state.winner)
	var feast: String = FestivalRun.record("", GameClock.now()) if not session.festival.is_empty() and session.state.winner == 0 else ""
	var legend: Dictionary = _keep_legend(gems > 0 and StoryRun.just_won == StoryRun.current_khan)
	if verdicts:
		await _play_verdicts()
		if not _alive():
			return
	if not legend.is_empty():
		await _play_legend(legend)
		if not _alive():
			return
	var screen: ResultScreen = RESULT_SCENE.instantiate() as ResultScreen
	_result_screen = screen
	add_child(screen)
	screen.show_result(session.state)
	screen.show_chest(chest)
	if puzzle.is_empty() and session.state.winner == 0 and chest.is_empty():
		screen.show_full_slots(PlayerData.FULL_SLOTS_COINS)
	if session is OnlineSession:
		_show_rating(screen, session as OnlineSession)
	if gems > 0:
		Juice.toast(screen, tr("STORY_GEMS_FMT") % Fa.digits(gems), Color(0.45, 1.0, 0.65), 0.1)
	if not PlayerData.new_seals.is_empty() and puzzle.is_empty() and session.state.winner == 0:
		var seal: Dictionary = PlayerData.new_seals[0]
		PlayerData.new_seals = []
		var told: String = tr("MASTERY_GOT_FMT") % [tr("MASTERY_NAME_%d" % int(seal["rank"])), (session.state.db.cards[seal["id"]] as CardDef).name_fa]
		feast = told if feast.is_empty() else feast + "\n" + told
	if not feast.is_empty():
		Juice.toast(screen, feast, Color(1.0, 0.84, 0.45), 0.1 if gems == 0 else 0.055)
	if Music.instance() != null:
		Music.instance().finale(session.story)
	Sfx.play("win" if session.state.winner == 0 else "lose")
	Haptics.buzz(MATCH_END_BUZZ_MS)
	screen.again_pressed.connect(_play_again)
	if session.story:
		screen.set_menu_label(tr("BOARD_MAP"))
		if session.state.winner == 0:
			screen.offer_story_next()
		elif not StoryRun.last_loss.is_empty():
			_show_journey_loss(screen)
	elif not continue_to.is_empty():
		screen.offer_story_next("RESULT_STORY_START")
	elif not puzzle.is_empty():
		_show_puzzle_result(screen, puzzle)
	if puzzle.is_empty() and session.state.winner == 1 and chest.is_empty() and not session.is_online() and StrongerDeck.available():
		screen.offer_deck(func() -> void:
			StrongerDeck.take()
			_play_again())
	if puzzle.is_empty():
		var who: String = String(AccountStore.load_from().profile.get("name", ""))
		if legend.is_empty():
			screen.offer_card(session.state, who)
		else:
			screen.offer_poster(legend, who, _hero_tier(legend["hero"]))
		if continue_to.is_empty():
			_offer_replay(screen)
	screen.menu_pressed.connect(_leave.bind(continue_to))
	screen.chest_pressed.connect(_leave.bind(CHESTS_SCENE))
	match_finished.emit(session.state.winner)


## بردِ بسیار ویژه در تالار می‌ماند (پیش از انیمیشن، تا بستن بازی گمش نکند)؛ {} یعنی بردی مثل بقیه.
func _keep_legend(boss: bool) -> Dictionary:
	if session is PuzzleSession or session is ReplaySession or not continue_to.is_empty():
		return {}
	var online: OnlineSession = session as OnlineSession
	var gap: int = online.opponent_rating - online.rating_before if online != null and online.opponent_rating >= 0 and online.rating_before >= 0 else 0
	return LegendKeeper.keep(session.state, _standing, boss, gap, _opponent_text(), GameClock.now())


func _hero_tier(id: String) -> int:
	return CardLook.art_tier(PlayerData.load().player.collection.level_of(id))


func _play_legend(legend: Dictionary) -> void:
	var made_it: CardInstance = LegendWin.hero(session.state, _standing)
	_moment = LegendMoment.play(self, _renderer.cards.get(made_it.uid if made_it != null else -1) as Control, legend, _hero_tier(legend["hero"]))
	await _moment.finished


## باخت روی راه: چند جان مانده، یا شب در منزل‌گاه.
func _show_journey_loss(screen: ResultScreen) -> void:
	var save: SaveData = SaveStore.load_from(StoryRun.save_path)
	var left: String = Fa.digits(Journey.lives(save))
	match StoryRun.last_loss:
		"feather":
			screen.show_note(tr("JOURNEY_BAR_TITLE"), tr("JOURNEY_LOSS_FEATHER_FMT") % left)
		"life":
			screen.show_note(tr("JOURNEY_BAR_TITLE"), tr("JOURNEY_LOSS_LIFE_FMT") % left)
		"fall":
			screen.show_note(tr("JOURNEY_FALL_TITLE"), tr("JOURNEY_LOSS_FALL"))
			screen.offer_story_next("JOURNEY_TO_REST")


## نبرد ضبط‌شده ذخیره می‌شود و دکمه‌ی «بازپخش» می‌آید.
func _offer_replay(screen: ResultScreen) -> void:
	var online: OnlineSession = session as OnlineSession
	var who: String = online.opponent_name if online != null else _opponent_text()
	var face: Texture2D = _opponent_face()
	var entry: Dictionary = _tape.finish(session, who, face.resource_path if face != null else "", GameClock.now())
	if entry.is_empty():
		return
	ReplayStore.add(entry)
	screen.offer_replay(func() -> void:
		ReplaySession.next = entry
		ReplaySession.back_to = StoryRun.MAP_SCENE if session.story else MENU_SCENE
		session.close()
		get_tree().reload_current_scene())


## امتیاز تازه شاید پیش از صفحه‌ی نتیجه رسیده باشد یا کمی بعد برسد.
func _show_rating(screen: ResultScreen, online: OnlineSession) -> void:
	if online.rating_after >= 0:
		screen.show_rating(online.rating_before, online.rating_after)
	else:
		online.rating_changed.connect(func() -> void: screen.show_rating(online.rating_before, online.rating_after), CONNECT_ONE_SHOT)


func _show_puzzle_result(screen: ResultScreen, puzzle: Dictionary) -> void:
	if not puzzle["won"]:
		screen.show_puzzle(tr("PUZZLE_FAILED"), PuzzleRun.hint())
		return
	var coins: int = puzzle["coins"]
	screen.show_puzzle(tr("PUZZLE_SOLVED_FMT") % Fa.digits(coins) if coins > 0 else tr("PUZZLE_SOLVED_AGAIN"), "")
	screen.offer_story_next("RESULT_MENU")


## پیش از صفحه‌ی نتیجه، سنگرها یکی‌یکی برنده‌شان را نشان می‌دهند.
func _play_verdicts() -> void:
	var won: int = 0 # هر سنگر برده یک پله صدا را بالاتر می‌برد
	for column: Node in locations:
		won += (column as LocationColumn).show_verdict(won)
		await get_tree().create_timer(VERDICT_STEP).timeout
		if not _alive():
			return
	await get_tree().create_timer(VERDICT_HOLD).timeout


## بازی داستانی به نقشه برمی‌گردد، بازی سریع به منو؛ target (مثلاً صندوق‌ها) جای هر دو را می‌گیرد.
func _leave(target: String = "") -> void:
	if _left:
		return
	_left = true
	PuzzleRun.leave()
	FestivalRun.leave()
	_renderer.cancel_drags()
	if session != null:
		session.close()  # آنلاین: اگر مسابقه تمام نشده retreat می‌فرستد
	if session is ReplaySession and target.is_empty():
		target = ReplaySession.back_to
	ReplaySession.next = {}
	if target.is_empty():
		target = StoryRun.MAP_SCENE if session != null and session.story else MENU_SCENE
	ScreenTransition.go(get_tree(), target)


func _play_again() -> void:
	if session.is_online():
		var target: String = again_scene()
		session.close()
		ScreenTransition.go(get_tree(), target)
	else:
		get_tree().reload_current_scene()


## «دوباره» پس از نبرد آنلاین: نبرد دوستانه به فهرست دوستان یا اتاق برمی‌گردد، نه به صف غریبه‌ها.
func again_scene() -> String:
	var online: OnlineSession = session as OnlineSession
	Matchmaking.friendly_next = online.friendly and not online.from_friends
	return FriendsScreen.PATH if online.from_friends else MATCHMAKING_SCENE


## بازگشت اندروید: اول بزرگ‌نما بسته می‌شود، بعد کشیدنِ در جریان لغو می‌شود، بعد انتخاب هدف فرمان؛
## وسط بازی پنجره‌ی عقب‌نشینی باز/بسته می‌شود؛ بعد از پایان بازی خروج.
func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST and BackGuard.fresh(self):
		if is_instance_valid(_moment) and not _moment.is_queued_for_deletion():
			_moment.close()
			return
		if CardZoom.close_open(get_tree()) or LocationZoom.close_open(get_tree()) or (is_instance_valid(_result_screen) and _result_screen.close_card()):
			return
		if _renderer.is_dragging():
			_renderer.cancel_drags()
		elif not _farman.cancel_targeting() and not hosted:
			if session != null and not session is ReplaySession and not _left and session.state.phase != MatchState.PHASE_ENDED:
				_stake_bar.toggle_retreat_dialog() # وسط بازی بازگشت یعنی «عقب‌نشینی؟»، نه باخت بی‌صدا
			else:
				_leave()
	elif what == NOTIFICATION_APPLICATION_RESUMED:
		_sync_clock()
	elif what == NOTIFICATION_EXIT_TREE:
		CardZoom.close_open(get_tree())
		_free_card_history()


## شمارش‌های بی‌نام روز (DayStats).
func _count_battle() -> void:
	DayStats.add("battles")
	if session.state.winner == 0:
		DayStats.add("wins")
	if session is PuzzleSession:
		DayStats.add("puzzles")
	elif session.is_online():
		DayStats.add("online")
	elif session.story:
		DayStats.add("story")
