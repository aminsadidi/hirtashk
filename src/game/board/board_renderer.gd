class_name BoardRenderer
extends RefCounted
## نمایش وضعیت جلسه روی تخته: کارت‌ها را با uid مقایسه می‌کند و فقط تفاوت را می‌چیند (افزودن، حذف، جابه‌جایی، به‌روزرسانی متن).

const DRAW_SPAWN_OFFSET: float = 60.0
const DRAW_SPAWN_TILT: float = 0.5
const OPPONENT_SPAWN_HEIGHT: float = 200.0

## uid -> BoardCard
var cards: Dictionary = {}
## uid -> def_id نمایش‌داده‌شده ("hidden" برای پشت کارت)؛ تغییرش یعنی گره از نو ساخته شود.
var _faces: Dictionary = {}
## سطح کارت‌های بازیکن (شناسه -> سطح) برای تصویر رده؛ کارت‌های حریف رده‌ی ۱ می‌مانند.
var levels: Dictionary = {}

var _manager: CardManager
var _hand: Hand
var _columns: Array[Node]


func _init(manager: CardManager, hand: Hand, columns: Array[Node]) -> void:
	_manager = manager
	_hand = hand
	_columns = columns


## همه‌ی کارت‌ها پاک و دوباره ساخته می‌شوند (مثلاً هنگام اتصال جلسه).
func clear() -> void:
	cancel_drags()
	_hand.clear_cards()
	for column: LocationColumn in _columns:
		column.player_side.clear_cards()
		column.opponent_side.clear_cards()
	cards.clear()
	_faces.clear()


func render(session: MatchSession) -> void:
	var state: MatchState = session.state
	var wanted: Dictionary = {} # uid -> [CardInstance, CardContainer]
	var played: Dictionary = {} # uid کارت‌های گذاشته‌شده‌ی این نوبت (هنوز در state.hand) -> سنگر
	for a: PlayAction in session.pending:
		if not a.farman and a.location >= 0 and a.location < _columns.size():
			played[a.card_uid] = a.location
	for ci: CardInstance in state.players[0].hand:
		if played.has(ci.uid):
			wanted[ci.uid] = [ci, (_columns[played[ci.uid]] as LocationColumn).player_side]
		else:
			wanted[ci.uid] = [ci, _hand]
	for i: int in _columns.size():
		var column: LocationColumn = _columns[i]
		for ci: CardInstance in state.locations[i].cards[0]:
			wanted[ci.uid] = [ci, column.player_side]
		for ci: CardInstance in state.locations[i].cards[1]:
			wanted[ci.uid] = [ci, column.opponent_side]
	for uid: int in cards.keys():
		if not wanted.has(uid):
			_discard(uid)
	for uid: int in wanted:
		_place(session, wanted[uid][0], wanted[uid][1])
	for i: int in _columns.size():
		var loc: LocationState = state.locations[i]
		var column: LocationColumn = _columns[i]
		column.set_location_name((state.db.locations[loc.def_id] as LocationDef).name_fa if loc.revealed else String(TranslationServer.translate(Board.HIDDEN_NAME_FMT)) % Fa.digits(i + 1), loc.def_id if loc.revealed else "")
		column.show_totals(RulesEngine.location_power(state, i, 0), RulesEngine.location_power(state, i, 1))


## پس از نشستن چیدمان (یک فریم بعد از render) صدا زده می‌شود تا کارت‌ها روی خانه‌ی نهایی خود بنشینند.
func relayout() -> void:
	_hand.update_card_ui()
	for column: LocationColumn in _columns:
		column.player_side.update_card_ui()
		column.opponent_side.update_card_ui()
		column.restore_totals() # update_card_ui مجموع ساده‌ی کارت‌ها را می‌نویسد


## آیا الان کارتی در دست بازیکن است (کشیده می‌شود)؟
func is_dragging() -> bool:
	for card: Variant in cards.values():
		var node: BoardCard = card as BoardCard
		if node != null and is_instance_valid(node) and node.is_dragging():
			return true
	return false


## کشیدن‌های در جریان را لغو می‌کند؛ کارت‌ها به جای خود برمی‌گردند.
func cancel_drags() -> void:
	for card: Variant in cards.values():
		var node: BoardCard = card as BoardCard
		if node != null and is_instance_valid(node):
			node.cancel_drag()


## کارت‌هایی که حریف این نوبت رو کرد، شفاف و کوچک کنار سنگر می‌آیند تا انیمیشن ظاهرشان کند.
func stage_opponent(session: MatchSession, events: Array[GameEvent]) -> void:
	for e: GameEvent in events:
		if e.type != "card_revealed" or int(e.data["player"]) != 1:
			continue
		var uid: int = int(e.data["uid"])
		var loc: int = int(e.data["location"])
		var ci: CardInstance = _opponent_card(session.state, e)
		if ci == null or loc < 0 or loc >= _columns.size() or cards.has(uid):
			continue
		var card: BoardCard = make_card(session, ci, (_columns[loc] as LocationColumn).opponent_side)
		if card != null:
			card.set_power(ci.power_base) # قدرت لحظه‌ی رو شدن؛ بقیه با رویدادها می‌آید
			card.modulate.a = 0.0
			card.scale = Vector2(0.6, 0.6)
			card.pivot_offset = card.size / 2.0


## کارتی که حریف رو کرد، هر جا که حالا هست: شاید همان نوبت نابود شده یا به دستش برگشته باشد.
static func _opponent_card(state: MatchState, e: GameEvent) -> CardInstance:
	var uid: int = int(e.data["uid"])
	var ci: CardInstance = RulesEngine.board_card(state, 1, uid)
	var id: String = str(e.data.get("def_id", ""))
	if ci == null and state.db.cards.has(id):
		ci = CardInstance.new()
		ci.uid = uid
		ci.owner = 1
		ci.def_id = id
		ci.power_base = (state.db.cards[id] as CardDef).power
	return ci


## عدد کنار سنگرها با همان کارت‌هایی که الان رو هستند (قدم‌به‌قدم با انیمیشن نبرد).
func live_totals() -> void:
	for column: LocationColumn in _columns:
		column.show_totals(column.player_side.get_total_power(), column.opponent_side.get_total_power())


## کارت در حین نبرد به سنگر دیگر می‌رود (خود ظرف آن را می‌لغزاند).
func move_to(uid: int, player: int, loc: int) -> void:
	var column: LocationColumn = _columns[loc]
	_shift(uid, column.player_side if player == 0 else column.opponent_side)


## کارت من در حین نبرد به دستم برمی‌گردد.
func move_to_hand(uid: int) -> void:
	_shift(uid, _hand)


func _shift(uid: int, target: CardContainer) -> void:
	var card: BoardCard = cards.get(uid) as BoardCard
	if card == null or not is_instance_valid(card):
		return
	var current: CardContainer = _container_of(card)
	if current == target:
		return
	if current != null:
		current.remove_card(card)
	card.modulate.a = 1.0
	target.add_card(card)


func make_card(session: MatchSession, ci: CardInstance, target: CardContainer) -> BoardCard:
	var face: String = _face(session.state, ci)
	var card: BoardCard = _manager.card_factory.create_card(face, target) as BoardCard
	if card == null:
		return null
	cards[ci.uid] = card
	_faces[ci.uid] = face
	_refresh(session, card, ci)
	if ci.owner == 0:
		card.wear_back(LookArt.worn("back"))
	if target == _hand:
		card.flip_in()
		# کارت تازه از لبه‌ی راست صفحه (جای دسته) به دست می‌پرد.
		card.global_position = Vector2(_hand.get_viewport_rect().size.x + DRAW_SPAWN_OFFSET, _hand.global_position.y)
		card.rotation = DRAW_SPAWN_TILT
	elif _is_opponent_side(target):
		# کارت حریف از بالای صفحه به سنگر فرود می‌آید.
		card.global_position = Vector2(target.global_position.x, -OPPONENT_SPAWN_HEIGHT)
		card.rotation = -DRAW_SPAWN_TILT * 0.5
	target.update_card_ui() # مجموع قدرت سمت با اطلاعات نهایی
	return card


func _is_opponent_side(target: CardContainer) -> bool:
	for column: Node in _columns:
		if (column as LocationColumn).opponent_side == target:
			return true
	return false


func _place(session: MatchSession, ci: CardInstance, target: CardContainer) -> void:
	var card: BoardCard = cards.get(ci.uid) as BoardCard
	if card != null and _faces.get(ci.uid, "") != _face(session.state, ci):
		_discard(ci.uid) # پنهان ← آشکار (یا def_id عوض شد): گره از نو ساخته می‌شود
		card = null
	if card == null or not is_instance_valid(card):
		make_card(session, ci, target)
		return
	var current: CardContainer = _container_of(card)
	if current != target:
		card.cancel_drag()
		if current != null:
			current.remove_card(card)
		target.add_card(card)
	card.modulate.a = 1.0
	card.scale = Vector2.ONE
	_refresh(session, card, ci)


## چهره‌ی کارت برای بازیکن: کارت پنهان‌شده‌ی حریف "hidden" است. نمای آنلاین خودش "hidden" می‌فرستد؛
## در بازی آفلاین state کارت واقعی را دارد و باید اینجا پنهان شود تا قدرتش لو نرود.
func _face(state: MatchState, ci: CardInstance) -> String:
	if ci.def_id == ContentCardFactory.HIDDEN_ID:
		return ContentCardFactory.HIDDEN_ID
	if ci.is_hidden(state.turn) and RulesEngine.board_card(state, 1, ci.uid) != null:
		return ContentCardFactory.HIDDEN_ID
	return ci.def_id


func _refresh(session: MatchSession, card: BoardCard, ci: CardInstance) -> void:
	card.card_info["uid"] = ci.uid
	if card.card_info.get("hidden", false):
		card.show_info()
		return
	if ci.owner == 0:
		card.card_info["level"] = int(levels.get(ci.def_id, 1))
	card.card_info["cost"] = RulesEngine.card_cost(session.state, ci)
	card.card_info["power"] = ci.power()
	card.show_info()


func _discard(uid: int) -> void:
	var card: BoardCard = cards[uid] as BoardCard
	cards.erase(uid)
	_faces.erase(uid)
	if card == null or not is_instance_valid(card):
		return
	card.cancel_drag()
	var holder: CardContainer = _container_of(card)
	if holder != null:
		holder.remove_card(card)
	card.queue_free()


func _container_of(card: Card) -> CardContainer:
	if _hand.has_card(card):
		return _hand
	for column: LocationColumn in _columns:
		for side: LocationSide in [column.player_side, column.opponent_side]:
			if side.has_card(card):
				return side
	return null
