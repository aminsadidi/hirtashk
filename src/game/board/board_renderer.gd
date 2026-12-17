class_name BoardRenderer
extends RefCounted
## نمایش وضعیت جلسه روی تخته: کارت‌ها را با uid مقایسه می‌کند و فقط تفاوت را می‌چیند (افزودن، حذف، جابه‌جایی، به‌روزرسانی متن).

const DRAW_SPAWN_OFFSET: float = 60.0
const DRAW_SPAWN_TILT: float = 0.5
const OPPONENT_SPAWN_HEIGHT: float = 200.0

## uid -> BoardCard
var cards: Dictionary = {}

var _manager: CardManager
var _hand: Hand
var _columns: Array[Node]


func _init(manager: CardManager, hand: Hand, columns: Array[Node]) -> void:
	_manager = manager
	_hand = hand
	_columns = columns


## همه‌ی کارت‌ها پاک و دوباره ساخته می‌شوند (مثلاً هنگام اتصال جلسه).
func clear() -> void:
	_hand.clear_cards()
	for column: LocationColumn in _columns:
		column.player_side.clear_cards()
		column.opponent_side.clear_cards()
	cards.clear()


func render(session: MatchSession) -> void:
	var state: MatchState = session.state
	var wanted: Dictionary = {} # uid -> [CardInstance, CardContainer]
	for ci: CardInstance in state.players[0].hand:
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
		column.set_location_name((state.db.locations[loc.def_id] as LocationDef).name_fa if loc.revealed else String(TranslationServer.translate(Board.HIDDEN_NAME_KEY)), loc.def_id if loc.revealed else "")
		column.show_totals(RulesEngine.location_power(state, i, 0), RulesEngine.location_power(state, i, 1))


## پس از نشستن چیدمان (یک فریم بعد از render) صدا زده می‌شود تا کارت‌ها روی خانه‌ی نهایی خود بنشینند.
func relayout() -> void:
	_hand.update_card_ui()
	for column: LocationColumn in _columns:
		column.player_side.update_card_ui()
		column.opponent_side.update_card_ui()
		column.restore_totals() # update_card_ui مجموع ساده‌ی کارت‌ها را می‌نویسد


## کارت‌هایی که حریف این نوبت رو کرد، شفاف و کوچک کنار سنگر می‌آیند تا انیمیشن ظاهرشان کند.
func stage_opponent(session: MatchSession, events: Array[GameEvent]) -> void:
	for e: GameEvent in events:
		if e.type != "card_revealed" or int(e.data["player"]) != 1:
			continue
		var uid: int = int(e.data["uid"])
		var ci: CardInstance = RulesEngine.board_card(session.state, 1, uid)
		var loc: int = RulesEngine.location_of_uid(session.state, 1, uid)
		if ci == null or loc < 0:
			continue
		var card: BoardCard = make_card(session, ci, (_columns[loc] as LocationColumn).opponent_side)
		if card != null:
			card.modulate.a = 0.0
			card.scale = Vector2(0.6, 0.6)
			card.pivot_offset = card.size / 2.0


func make_card(session: MatchSession, ci: CardInstance, target: CardContainer) -> BoardCard:
	var card: BoardCard = _manager.card_factory.create_card(ci.def_id, target) as BoardCard
	if card == null:
		return null
	cards[ci.uid] = card
	_refresh(session, card, ci)
	if target == _hand:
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
	if card == null or not is_instance_valid(card):
		make_card(session, ci, target)
		return
	var current: CardContainer = _container_of(card)
	if current != target:
		if current != null:
			current.remove_card(card)
		target.add_card(card)
	card.modulate.a = 1.0
	card.scale = Vector2.ONE
	_refresh(session, card, ci)


func _refresh(session: MatchSession, card: BoardCard, ci: CardInstance) -> void:
	card.card_info["uid"] = ci.uid
	card.card_info["cost"] = RulesEngine.card_cost(session.state, ci)
	card.card_info["power"] = ci.power()
	card.show_info()


func _discard(uid: int) -> void:
	var card: BoardCard = cards[uid] as BoardCard
	cards.erase(uid)
	if card == null or not is_instance_valid(card):
		return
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
