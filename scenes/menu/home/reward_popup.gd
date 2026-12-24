class_name RewardPopup
extends HomePopup
## باز شدن جایزه در خانه: کیسه می‌لرزد و باز می‌شود، بسته را خود بازیکن پاره می‌کند، بعد کارت‌ها یکی‌یکی رو می‌شوند.

signal closed
## بازیکن می‌خواهد با کارت تازه دسته بچیند.
signal deck_wanted

const BOARD_CARD: PackedScene = preload("res://scenes/board/board_card.tscn")
const CARD_THEME: Theme = preload("res://assets/theme/board_theme.tres")
const RARITY_ORDER: Array[String] = ["common", "rare", "epic", "legendary"]
const RARITY_FX: Array[Color] = [Color(0.95, 0.72, 0.55), Color(0.55, 0.82, 1.0), Color(0.78, 0.52, 1.0), Color(1.0, 0.72, 0.25)]
const REWARD_CARD: Vector2 = Vector2(100, 140)
const REWARD_SCALE: float = 1.7
const CHARGE_SECONDS: float = 0.7
const OPEN_SECONDS: float = 0.4
const REVEAL_STEP: float = 0.4
const COUNT_SECONDS: float = 0.8

## نمایش هنوز در جریان است؛ لمس کوتاهش می‌کند.
var busy: bool = false

var _type: String = ""
var _rewards: Dictionary = {}
var _art: RewardArt
var _amount: Label
var _cards: HFlowContainer
var _hint: Label
var _close: Button
var _deck: Button
var _tween: Tween
var _pack: PackOpening


func _init() -> void:
	super("ChestPopup", 640.0, 12)
	# باز کردن جایزه تمام‌صفحه است: بدون کادر، روی شبی تیره تا فقط نور بسته و کارت‌ها دیده شوند
	dim.color = Color(0.015, 0.015, 0.06, 0.93)
	panel.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	_art = RewardArt.make(Vector2(320, 300))
	_art.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	box.add_child(_art)
	_amount = HomeUi.label(" ", 44, Color(1, 0.85, 0.35))
	_amount.name = "RewardCoins"
	_amount.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(_amount)
	_cards = HFlowContainer.new()
	_cards.name = "RewardCards"
	_cards.alignment = FlowContainer.ALIGNMENT_CENTER
	_cards.last_wrap_alignment = FlowContainer.LAST_WRAP_ALIGNMENT_CENTER
	_cards.layout_direction = Control.LAYOUT_DIRECTION_LTR
	_cards.add_theme_constant_override("h_separation", 26)
	_cards.add_theme_constant_override("v_separation", 14)
	box.add_child(_cards)
	_hint = HomeUi.label(tr("HOME_REWARD_SKIP"), 24, HomeUi.GREY)
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(_hint)
	_deck = add_button("RewardDeck", "CHESTS_BUILD_DECK", 84.0, deck_wanted.emit)
	_close = add_button("RewardClose", "CHESTS_GREAT", 92.0, closed.emit)
	_close.theme_type_variation = &"PrimaryButton"
	_pack = PackOpening.new()
	add_child(_pack)
	_pack.finished.connect(_on_pack_opened)


func open(type: String, rewards: Dictionary) -> void:
	_type = type
	_rewards = rewards
	for child: Node in _cards.get_children():
		_cards.remove_child(child)
		child.queue_free()
	_amount.text = " "
	_close.visible = false
	_deck.visible = false
	_hint.visible = true
	show()
	busy = true
	_art.show_reward(_type, "ready", int(_rewards["gems"]) > 0)
	_art.opening = 0.0
	_art.charge = 0.0
	var gems: bool = int(_rewards["gems"]) > 0
	_cards.visible = not (_rewards["cards"] as Array).is_empty()
	_amount.visible = int(_rewards["coins"]) > 0 or gems
	_amount.add_theme_color_override("font_color", RewardTile.GEM_COLOR if gems else Color(1, 0.85, 0.35))
	var db: ContentDb = PlayerData.content()
	var holders: Array[Control] = []
	for c: Dictionary in reveal_order(_rewards["cards"], db):
		holders.append(_reward_holder(c, db))
	if _tween != null and _tween.is_valid():
		_tween.kill()
	center.visible = not _type.begins_with("pack")
	if _type.begins_with("pack"): # بسته را خود بازیکن باز می‌کند
		_pack.open(_type, reveal_order(_rewards["cards"], db), db)
		return
	if SettingsStore.light():
		_finish_reveal()
		return
	_tween = create_tween()
	_tween.tween_method(func(v: float) -> void: _art.charge = v, 0.0, 1.0, CHARGE_SECONDS).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_tween.parallel().tween_callback(func() -> void:
		Sfx.play("chest_shake")
		Haptics.buzz(12)).set_delay(CHARGE_SECONDS * 0.4)
	_tween.tween_method(func(v: float) -> void: _art.opening = v, 0.0, 1.0, OPEN_SECONDS).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_tween.parallel().tween_callback(func() -> void:
		Sfx.play("chest_open")
		Haptics.buzz(40)
		Juice.burst(_stage(), _art, RewardArt.color_of(_type))).set_delay(OPEN_SECONDS * 0.3)
	if int(_rewards["coins"]) > 0: # سکه‌ها می‌شمرند تا بالا
		_tween.tween_callback(Sfx.play.bind("coins"))
		_tween.tween_method(func(v: float) -> void:
			_amount.text = tr("CHESTS_COINS_FMT") % Fa.digits(roundi(v)), 0.0, float(_rewards["coins"]), COUNT_SECONDS).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	if gems: # خبر کمیاب: زمرد با نور سبز رو می‌شود
		_tween.tween_callback(func() -> void:
			_amount.text = _amount_text()
			Juice.flash_screen(_stage(), RewardTile.GEM_COLOR, 0.25)
			Juice.burst(_stage(), _art, RewardTile.GEM_COLOR)
			Sfx.play("gem")
			Haptics.buzz(45))
		_tween.tween_interval(COUNT_SECONDS)
	for holder: Control in holders:
		_tween.tween_interval(REVEAL_STEP)
		_tween.tween_callback(_reveal_holder.bind(holder, true))
	_tween.tween_callback(_finish_reveal)


## لمس هنگام نمایش، نمایش را کوتاه می‌کند (برای کسی که زیاد صندوق باز می‌کند)؛ بعد از آن بستن پنجره است.
func skip() -> void:
	if not busy:
		return
	if _pack.visible:
		_pack.skip()
		return
	if _tween != null and _tween.is_valid():
		_tween.kill()
	_finish_reveal()


static func brought_new_card(rewards: Dictionary) -> bool:
	return (rewards.get("cards", []) as Array).any(func(c: Dictionary) -> bool: return c.get("new", false))


## ترتیب رو شدن: از معمولی به افسانه‌ای، تا بهترین کارت آخر بیاید.
static func reveal_order(cards: Array, db: ContentDb) -> Array:
	var out: Array = []
	for rank: int in RARITY_ORDER.size():
		for c: Dictionary in cards:
			var rarity: String = (db.cards[c["id"]] as CardDef).rarity
			if RARITY_ORDER.find(rarity) == rank or (rank == 0 and RARITY_ORDER.find(rarity) < 0):
				out.append(c)
	return out


## جرقه و نور روی خود صفحه‌ی خانه می‌نشیند تا بالای همه‌ی پنجره‌ها دیده شود.
func _stage() -> Control:
	return get_parent() as Control


func _amount_text() -> String:
	if int(_rewards["gems"]) > 0:
		return tr("CHESTS_GEMS_FMT") % Fa.digits(_rewards["gems"])
	return tr("CHESTS_COINS_FMT") % Fa.digits(_rewards["coins"])


## خانه‌ی کارت جایزه (پشت‌رو)، با برچسب‌های ×تعداد و «جدید!» که با رو شدن دیده می‌شوند.
func _reward_holder(c: Dictionary, db: ContentDb) -> Control:
	var def: CardDef = db.cards[c["id"]]
	var holder: Control = Control.new()
	holder.custom_minimum_size = REWARD_CARD * REWARD_SCALE + Vector2(0, 40)
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cards.add_child(holder)
	var card: BoardCard = BOARD_CARD.instantiate()
	card.name = "RewardCard"
	card.theme = CARD_THEME
	holder.add_child(card)
	card.card_info = {"id": def.id, "name_fa": def.name_fa, "cost": def.cost, "power": def.power, "text_fa": def.text_fa, "rarity": def.rarity, "def": def}
	card.show_info()
	card.can_be_interacted_with = false
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.size = REWARD_CARD
	card.position = REWARD_CARD * (REWARD_SCALE - 1.0) / 2.0
	card.pivot_offset = card.size / 2.0
	card.scale = Vector2.ONE * REWARD_SCALE
	card.show_front = false
	card.modulate.a = 0.0
	var tags: HBoxContainer = HBoxContainer.new()
	tags.name = "Tags"
	tags.layout_direction = Control.LAYOUT_DIRECTION_LTR
	tags.alignment = BoxContainer.ALIGNMENT_CENTER
	tags.add_theme_constant_override("separation", 4)
	tags.position = Vector2(0, REWARD_CARD.y * REWARD_SCALE + 6)
	tags.size = Vector2(REWARD_CARD.x * REWARD_SCALE, 30)
	tags.visible = false
	tags.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tags.add_child(_tag("×" + Fa.digits(int(c["copies"])), HomeUi.GOLD))
	if bool(c["new"]):
		tags.add_child(_tag(tr("CHESTS_NEW"), Color(0.4, 0.9, 0.8)))
	holder.add_child(tags)
	holder.set_meta("rank", maxi(RARITY_ORDER.find(def.rarity), 0))
	return holder


func _tag(text: String, color: Color) -> Control:
	var pill: PanelContainer = PanelContainer.new()
	var style: StyleBoxFlat = HomeUi.box(color, Color(0.08, 0.06, 0.16), 12, 2)
	style.content_margin_left = 8
	style.content_margin_right = 8
	style.content_margin_top = 0
	style.content_margin_bottom = 2
	pill.add_theme_stylebox_override("panel", style)
	pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pill.add_child(HomeUi.label(text, 20, Color(0.08, 0.06, 0.16)))
	return pill


func _reveal_holder(holder: Control, animate: bool) -> void:
	var card: BoardCard = holder.get_node("RewardCard")
	var rank: int = int(holder.get_meta("rank"))
	card.show_front = true
	card.modulate.a = 1.0
	(holder.get_node("Tags") as Control).visible = true
	if animate:
		card.scale = Vector2.ONE * REWARD_SCALE * 0.6
		card.create_tween().tween_property(card, "scale", Vector2.ONE * REWARD_SCALE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		Sfx.play("card_reveal" if rank < 2 else "reward" if rank == 2 else "legendary")
		Haptics.buzz(10 + 10 * rank)
		Juice.burst(_stage(), card, RARITY_FX[rank])


## پایان نمایش: همه‌ی کارت‌ها رو، سکه نشان داده و دکمه‌ی «عالی» پیدا می‌شود.
func _finish_reveal() -> void:
	busy = false
	_art.charge = 1.0
	_art.opening = 1.0
	_amount.text = _amount_text()
	for holder: Node in _cards.get_children():
		_reveal_holder(holder as Control, false)
	_close.visible = true
	_deck.visible = brought_new_card(_rewards)
	_hint.visible = false


## همه‌ی کارت‌ها دیده شدند: ردیف کامل و دکمه‌ی «عالی!» با پرش پشت سر هم.
func _on_pack_opened() -> void:
	center.visible = true
	_finish_reveal()
	if SettingsStore.light():
		return
	var delay: float = 0.0
	for holder: Node in _cards.get_children():
		var card: Control = holder.get_node("RewardCard")
		card.scale = Vector2.ZERO
		card.create_tween().tween_property(card, "scale", Vector2.ONE * REWARD_SCALE, 0.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT).set_delay(delay)
		delay += 0.05
	Sfx.play("reward")
