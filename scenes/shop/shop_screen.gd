extends SubScreen
## «فروشگاه»: کارت محصول‌ها با قیمت از مایکت، پیام وضعیت و «بازیابی خریدها».

const STATUS_KEYS: Dictionary = {
	"purchasing": "SHOP_STATUS_PURCHASING", "success": "SHOP_STATUS_SUCCESS", "cancelled": "SHOP_STATUS_CANCELLED",
	"failed": "SHOP_STATUS_FAILED", "full": "SHOP_STATUS_FULL", "owned": "SHOP_STATUS_OWNED",
	"restored": "SHOP_STATUS_RESTORED", "nothing_to_restore": "SHOP_STATUS_NOTHING_TO_RESTORE",
	"rejected": "SHOP_STATUS_REJECTED", "closed": "NEWS_SHOP_CLOSED", "ended": "SHOP_STATUS_ENDED",
}
const ICON_SIZE: Vector2 = Vector2(110, 92)
const CHEST_ICON_SIZE: Vector2 = Vector2(110, 124)
const OFFER_GOLD: Color = Color(1.0, 0.8, 0.36)
const LOOK_SIZE: Vector2 = Vector2(120, 168)
const BUY_SIZE: Vector2 = Vector2(190, 68)
const OFFER_BRIGHT: Color = Color(1.22, 1.18, 1.1)
const OFFER_PULSE: float = 1.1
const STACK_STEP: Vector2 = Vector2(14, 12)
const COINS_PER_STACK_STEP: int = 300
const GEMS_PER_STACK_STEP: int = 120

const GREEN: Color = Color(0.6, 1.0, 0.8)
const SHADE: Color = Color(0.04, 0.03, 0.12)
const BANNER_HEIGHT: float = 250.0
const OCCASION_HEIGHT: float = 340.0
## چند قهرمان در نقاشی‌شان پایین‌تر ایستاده‌اند؛ بالاتر می‌آیند تا دکمه‌ی قیمت روی صورتشان نیفتد.
const FIGURE_TOP: Dictionary = {"takhti": -0.62, "dariush": -0.42, "sattar_khan": -0.38, "raisali_delvari": -0.38, "arash": -0.38, "simorgh": -0.44, "nader_shah": -0.6}
## نقاشی هر بنر؛ at جای شخصیت است به کسر قاب.
const BANNERS: Dictionary = {
	Store.STARTER_PACK: {"back": "cards/rostam_bg.jpg", "figure": "cards/rostam_fg.webp", "at": Rect2(-0.02, -0.3, 0.54, 2.3)},
	Store.MONTH_CARD: {"back": "cards/simorgh_bg.jpg", "figure": "cards/simorgh_fg.webp", "at": Rect2(0.0, -0.52, 0.54, 2.1)},
	Store.GOLD_CHEST: {"back": "locations/takht_jamshid.jpg"},
}

## درگاه و مسیر ذخیره؛ تست‌ها پیش از ورود به درخت می‌گذارند. store خالی = انتخاب خودکار.
var store: Store
var save_path: String = ""
var rows: Dictionary = {}  # sku -> {"button": Button}؛ متن دکمه همان قیمت است
var last_status: String = ""
var sky_buttons: Dictionary = {}  # شناسه‌ی آسمان -> دکمه
var occasion: Dictionary = {} # مناسبت امروز؛ خالی = بخش مناسبت نیست
var gift_button: Button
var _wallet: Control
var _gems: Label

@onready var _products: VBoxContainer = %Products
@onready var _coins: Label = %CoinsLabel
@onready var _status: Label = %StatusLabel
@onready var _restore: Button = %RestoreButton
@onready var _back: Button = %BackButton


## "نوع:شناسه" -> دکمه‌ی انتخاب ظاهر.
var look_buttons: Dictionary[String, Button] = {}


func _ready() -> void:
	TapScroll.pass_through(get_node("Column/Scroll") as ScrollContainer)
	DayStats.add("shop")
	if store == null:
		store = Store.new(null, save_path)
	_build_cards()
	_wallet = WalletPill.wrap(_coins)
	_gems = Label.new()
	_gems.name = "GemsLabel"
	var purse: HBoxContainer = HBoxContainer.new() # سکه و جم کنار هم، تا بالای صفحه جا نگیرند
	purse.alignment = BoxContainer.ALIGNMENT_CENTER
	purse.add_theme_constant_override("separation", 14)
	_wallet.add_sibling(purse)
	_wallet.reparent(purse, false)
	purse.add_child(_gems)
	WalletPill.wrap(_gems, RewardTile.gem())
	_back.pressed.connect(go_back)
	_restore.pressed.connect(store.restore)
	for b: Button in [_back, _restore]:
		UiMotion.add_press_bounce(b)
	store.status_changed.connect(_on_status)
	store.prices_changed.connect(_refresh)
	_refresh()
	store.start()
	UiMotion.play_intro([%Title, _products, _restore, _back])


## پیشنهادهای ویژه بنر پهن با نقاشی‌اند؛ بسته‌های جم و سکه کاشی‌های دوتایی.
func _build_cards() -> void:
	_build_occasion()
	var pair: HBoxContainer = null
	for sku: String in store.skus():
		if Store.PRODUCTS[sku].get("occasion", false) or sku == SeasonPass.SKU: # بازوبند در صفحه‌ی راه هفت‌خوان است
			continue
		if BANNERS.has(sku):
			_products.add_child(_banner(sku))
			continue
		if pair == null or pair.get_child_count() == 2:
			pair = HBoxContainer.new()
			pair.add_theme_constant_override("separation", 14)
			_products.add_child(pair)
		pair.add_child(_tile(sku))
	_products.add_child(OddsCard.new())
	_build_skies()
	_build_looks()
	# بازیابی آخر فهرست است، نه دکمه‌ی همیشه حاضر: کمتر لازم می‌شود و جای کالاها را می‌گرفت
	_restore.reparent(_products, false)
	_restore.theme_type_variation = &"GhostButton"


## بخش مناسبت بالای فروشگاه: نام و روزهای مانده، بسته‌ی بزرگ با نقاشی قهرمان، هدیه‌ی رایگان و بسته‌ی کوچک.
func _build_occasion() -> void:
	occasion = Occasion.today(store.clock())
	if occasion.is_empty():
		return
	var title: Label = _text(tr("OCCASION_%s" % String(occasion["id"]).to_upper()), 42, OFFER_GOLD)
	title.name = "OccasionTitle"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_products.add_child(title)
	var why: Label = _text(tr("OCCASION_WHY_%s" % String(occasion["id"]).to_upper()), 26, Color.WHITE)
	why.name = "OccasionWhy"
	why.add_theme_constant_override("outline_size", 10) # روی ماهِ زمینه هم خوانا بماند
	why.add_theme_color_override("font_outline_color", Color(SHADE, 0.85))
	why.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_products.add_child(why)
	var left: Label = _text(tr("OCCASION_LEFT_FMT") % Fa.digits(occasion["left"]) if int(occasion["left"]) > 1 else tr("OCCASION_LAST_DAY"), 28, GREEN)
	left.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_products.add_child(left)
	_products.add_child(_banner(Occasion.PACK_BIG))
	var pair: HBoxContainer = HBoxContainer.new()
	pair.add_theme_constant_override("separation", 14)
	pair.add_child(_gift_tile())
	pair.add_child(_tile(Occasion.PACK))
	_products.add_child(pair)


func _gift_tile() -> Control:
	var panel: PanelContainer = PanelContainer.new()
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var column: VBoxContainer = VBoxContainer.new()
	column.add_theme_constant_override("separation", 8)
	var icon: Control = _product_icon({"chest": "", "gems": 0, "coins": Occasion.GIFT["coins"]})
	icon.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	column.add_child(icon)
	for line: Label in [_text(tr("OCCASION_GIFT"), 34, OFFER_GOLD), _text(tr("OCCASION_GEMS_COINS_FMT") % [Fa.digits(Occasion.GIFT["gems"]), Fa.digits(Occasion.GIFT["coins"])], 26, Color.WHITE)]:
		line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		column.add_child(line)
	var gap: Control = Control.new()
	gap.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(gap)
	gift_button = Button.new()
	gift_button.custom_minimum_size = BUY_SIZE
	gift_button.add_theme_font_size_override("font_size", 32)
	gift_button.theme_type_variation = &"PrimaryButton"
	gift_button.pressed.connect(_on_gift)
	UiMotion.add_press_bounce(gift_button)
	column.add_child(gift_button)
	panel.add_child(column)
	return panel


func _on_gift() -> void:
	var data: SaveData = PlayerData.load(save_path)
	if not Occasion.claim_gift(data.player, store.clock()).is_empty() and PlayerData.save(data, save_path) == OK:
		Sfx.play("gem")
		Juice.burst(self, gift_button, OFFER_GOLD)
	_refresh()


## نام محصول؛ بسته‌های مناسبت نام همان مناسبت را می‌گیرند.
func _title_of(sku: String) -> String:
	var title: String = tr(Store.PRODUCTS[sku]["name"])
	return title % tr("OCCASION_SHORT_%s" % String(occasion["id"]).to_upper()) if Store.PRODUCTS[sku].get("occasion", false) else title


func _banner(sku: String) -> Control:
	var product: Dictionary = Store.PRODUCTS[sku]
	var look: Dictionary = BANNERS[sku] if BANNERS.has(sku) else {"back": "cards/%s_bg.jpg" % occasion["card"],
		"figure": "cards/%s_fg.webp" % occasion["card"], "at": Rect2(-0.04, FIGURE_TOP.get(occasion["card"], -0.26), 0.56, 2.0)}
	var panel: PanelContainer = PanelContainer.new()
	panel.custom_minimum_size = Vector2(0, BANNER_HEIGHT if BANNERS.has(sku) else OCCASION_HEIGHT)
	var canvas: Control = Control.new() # برش نقاشی داخل قاب
	canvas.clip_contents = true
	canvas.layout_direction = Control.LAYOUT_DIRECTION_LTR
	canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(canvas)
	canvas.add_child(_art(look["back"], Rect2(0, 0, 1, 1), Color(0.62, 0.6, 0.78)))
	if look.has("figure"):
		canvas.add_child(_art(look["figure"], look["at"], Color.WHITE))
	var shade: TextureRect = TextureRect.new() # تیرگی سمت نوشته
	var g: GradientTexture2D = GradientTexture2D.new()
	g.width = 128
	g.height = 4
	g.gradient = Gradient.new()
	g.gradient.offsets = PackedFloat32Array([0.0, 0.3, 0.62, 1.0])
	g.gradient.colors = PackedColorArray([Color(SHADE, 0.0), Color(SHADE, 0.12), Color(SHADE, 0.82), Color(SHADE, 0.95)])
	shade.texture = g
	shade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	canvas.add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var line: HBoxContainer = HBoxContainer.new()
	line.add_theme_constant_override("separation", 6)
	var info: VBoxContainer = VBoxContainer.new()
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.alignment = BoxContainer.ALIGNMENT_CENTER
	info.add_child(_text(_title_of(sku), 40, OFFER_GOLD))
	info.add_child(_text(_occasion_text(sku) if product.get("occasion", false) else _contents_text(product), 26, Color.WHITE))
	var note: Label = _note()
	info.add_child(note)
	if not product["consumable"]:
		info.add_child(_text(tr("SHOP_ONCE"), 24, GREEN))
	var button: Button = _buy_button(sku)
	button.size_flags_vertical = Control.SIZE_SHRINK_END
	line.add_child(info)
	if product["chest"] != "" and not look.has("figure"):
		var icon: Control = _product_icon(product)
		icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		line.add_child(icon)
	line.add_child(button)
	var margin: MarginContainer = MarginContainer.new()
	for side: String in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 12)
	margin.add_child(line)
	panel.add_child(margin)
	if sku == Store.STARTER_PACK or sku == Occasion.PACK_BIG:
		panel.ready.connect(func() -> void: # قاب پایه از تم بازی می‌آید، پس بعد از ورود به درخت
			var offer: StyleBox = _offer_style(panel.get_theme_stylebox("panel"))
			panel.add_theme_stylebox_override("panel", offer)
			_pulse_offer(offer), CONNECT_ONE_SHOT)
	rows[sku] = {"button": button, "note": note}
	return panel


func _tile(sku: String) -> Control:
	var product: Dictionary = Store.PRODUCTS[sku]
	var panel: PanelContainer = PanelContainer.new()
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var column: VBoxContainer = VBoxContainer.new()
	column.add_theme_constant_override("separation", 8)
	var icon: Control = _product_icon(product)
	icon.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	column.add_child(icon)
	var title: Label = _text(_title_of(sku), 34 if product.get("occasion", false) else 38, OFFER_GOLD)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(title)
	if product.get("occasion", false):
		var contents: Label = _text(_occasion_text(sku), 26, Color.WHITE)
		contents.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		column.add_child(contents)
	var note: Label = _note()
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(note)
	var gap: Control = Control.new()
	gap.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(gap)
	var button: Button = _buy_button(sku)
	column.add_child(button)
	panel.add_child(column)
	rows[sku] = {"button": button, "note": note}
	return panel


## نقاشی در قاب نسبی box (کسر قاب بنر)، پوشاننده و بدون کشیدگی.
func _art(path: String, box: Rect2, tint: Color) -> TextureRect:
	var t: TextureRect = TextureRect.new()
	t.texture = load(TaleReader.ART_DIR + path) as Texture2D
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	t.modulate = tint
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	t.anchor_left = box.position.x
	t.anchor_top = box.position.y
	t.anchor_right = box.end.x
	t.anchor_bottom = box.end.y
	return t


func _text(content: String, font_size: int, color: Color) -> Label:
	var l: Label = Label.new()
	l.text = content
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", color)
	return l


## روزهای مانده‌ی کارت ماه یا هدیه‌ی خرید اول و بعد از آن تخفیف واقعی بسته‌ی بزرگ.
func _note() -> Label:
	var l: Label = _text("", 24, GREEN)
	l.name = "Note"
	l.visible = false
	return l


func _buy_button(sku: String) -> Button:
	var button: Button = Button.new()
	button.custom_minimum_size = BUY_SIZE
	button.add_theme_font_size_override("font_size", 32)
	button.theme_type_variation = &"PrimaryButton"
	button.pressed.connect(_on_pressed.bind(sku))
	UiMotion.add_press_bounce(button)
	return button


## نماد محصول: صندوق (اگر صندوق دارد) یا سکه‌ی طلایی.
static func _product_icon(product: Dictionary) -> Control:
	if product["chest"] != "":
		# قاب ثابت به اندازه‌ی نماد سکه؛ صندوق بلندتر است و پرتوهایش از بالای قاب بیرون می‌زند.
		# بدون این، ردیف بلندتر صندوق را کش می‌داد و ردیف کوتاه‌تر آن را بی‌پرتو و کوچک نشان می‌داد.
		var holder: Control = Control.new()
		holder.name = "ChestIcon"
		holder.custom_minimum_size = ICON_SIZE
		holder.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var chest: RewardArt = RewardArt.make(CHEST_ICON_SIZE)
		chest.show_reward(product["chest"], "ready")
		chest.position = Vector2(0, ICON_SIZE.y - CHEST_ICON_SIZE.y)
		holder.add_child(chest)
		return holder
	var stack: Control = Control.new()
	stack.name = "CoinStack"
	stack.custom_minimum_size = ICON_SIZE
	stack.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	stack.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var gems: int = int(product["gems"])
	var count: int = coin_count(int(product["coins"])) if gems == 0 else clampi(1 + gems / GEMS_PER_STACK_STEP, 1, 4)
	var side: float = ICON_SIZE.y - STACK_STEP.y * (count - 1)
	for i in count:
		var coin: Control = RewardTile.coin() if gems == 0 else RewardTile.gem()
		coin.layout_direction = Control.LAYOUT_DIRECTION_LTR
		coin.custom_minimum_size = Vector2(side, side)
		coin.size = coin.custom_minimum_size
		# سکه‌ی آخر (بالا و جلو) روی بقیه کشیده می‌شود.
		coin.position = Vector2((ICON_SIZE.x - side) * 0.5, 0) + STACK_STEP * Vector2(i - (count - 1) * 0.5, count - 1 - i)
		stack.add_child(coin)
	return stack


## چند سکه در نماد: بسته‌ی بزرگ‌تر = توده‌ی بلندتر (۱ تا ۴)، تا ارزش‌ها از هم پیدا باشند.
static func coin_count(coins: int) -> int:
	return clampi(1 + coins / COINS_PER_STACK_STEP, 1, 4)


## بسته‌ی شروع: قاب طلایی پهن با درخشش.
static func _offer_style(base: StyleBox) -> StyleBox:
	var style: PlaqueBox = PlaqueBox.panel("panel_ready", base)
	style.content_margin_top = 14
	style.content_margin_bottom = 16
	return style


## درخشش آرام قاب بسته‌ی شروع (تپش سایه‌ی طلایی) تا چشم به پیشنهاد ویژه برود.
func _pulse_offer(offer: StyleBox) -> void:
	if SettingsStore.light():
		return
	var tween: Tween = create_tween().set_loops()
	tween.tween_property(offer, "tint", OFFER_BRIGHT, OFFER_PULSE).set_trans(Tween.TRANS_SINE)
	tween.tween_property(offer, "tint", Color.WHITE, OFFER_PULSE).set_trans(Tween.TRANS_SINE)


func _contents_text(product: Dictionary) -> String:
	var parts: Array[String] = []
	if int(product["coins"]) > 0:
		parts.append(tr("SHOP_CONTENT_COINS_FMT") % Fa.digits(product["coins"]))
	if int(product["gems"]) > 0:
		parts.append(tr("SHOP_CONTENT_GEMS") if not product.get("month", false) else tr("SHOP_CONTENT_MONTH_FMT") % [
			Fa.digits(product["gems"]), Fa.digits(MonthCard.DAILY_GEMS), Fa.digits(MonthCard.DAYS)])
	if product["chest"] != "":
		# بسته‌ی تنها: نامش بالاتر آمده، پس محتوایش نوشته می‌شود تا خریدار بداند چه می‌گیرد
		parts.append(RewardArt.contents(product["chest"]) if parts.is_empty() else tr("SHOP_CONTENT_CHEST_FMT") % RewardArt.title(product["chest"]))
	return "\n+ ".join(parts) # هر قلم در سطری جدا، تا متن وسط نام نشکند


func _occasion_text(sku: String) -> String:
	var product: Dictionary = Store.PRODUCTS[sku]
	var player: Profile = PlayerData.load(save_path).player
	var card: String = occasion["card"]
	var parts: Array[String] = [tr("OCCASION_CARD_FMT") % [(player.db.cards[card] as CardDef).name_fa, Fa.digits(Occasion.copies(player, sku, card))],
		tr("OCCASION_GEMS_COINS_FMT") % [Fa.digits(product["gems"]), Fa.digits(product["coins"])]]
	if product["chest"] != "":
		parts.append(RewardArt.title(product["chest"]))
	return "\n+ ".join(parts)


func _refresh() -> void:
	var data: SaveData = PlayerData.load(save_path)
	var player: Profile = data.player
	_refresh_skies(data)
	_coins.text = tr("SHOP_COINS_FMT") % Fa.digits(player.collection.coins)
	_gems.text = Fa.digits(player.gems)
	var owned: bool = PurchaseLedger.load_from(store.ledger_path).starter_pack
	for sku: String in rows:
		var price: String = store.price_of(sku)
		var button: Button = rows[sku]["button"]
		var is_owned: bool = (sku == Store.STARTER_PACK and owned) \
			or (Store.PRODUCTS[sku].get("occasion", false) and Occasion.bought(player, sku, store.clock()))
		button.text = tr("SHOP_OWNED") if is_owned else (Fa.digits(price) if price != "" else tr("SHOP_NO_PRICE"))
		button.disabled = is_owned or not store.is_available()
		var note: Label = rows[sku]["note"]
		var saving: int = store.saving_percent(sku)
		var times: int = Store.first_times(sku, player)
		if times > 1:
			var product: Dictionary = Store.PRODUCTS[sku]
			note.text = tr("SHOP_FIRST_FMT") % Fa.digits((int(product["gems"]) + int(product["coins"])) * times)
		elif saving > 0:
			note.text = tr("SHOP_SAVING_FMT") % Fa.digits(saving)
		note.visible = times > 1 or saving > 0
		if sku == Store.MONTH_CARD:
			_refresh_card(player, button, note)
	if gift_button != null:
		var ready: bool = Occasion.gift_ready(player, store.clock())
		gift_button.text = tr("OCCASION_TAKE") if ready else tr("OCCASION_TAKEN")
		gift_button.disabled = not ready
		UiMotion.nudge(gift_button, ready)
	_restore.disabled = not store.is_available()


## بخش «آسمان بازی»: زمینه‌ها با پیش‌نمایش زنده؛ بی‌نیاز از درگاه پرداخت.
func _build_skies() -> void:
	var title: Label = _text(tr("SKY_TITLE"), 42, OFFER_GOLD)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_products.add_child(title)
	var pair: HBoxContainer = null
	for id: String in Skies.ALL:
		if pair == null or pair.get_child_count() == 2:
			pair = HBoxContainer.new()
			pair.add_theme_constant_override("separation", 14)
			_products.add_child(pair)
		var panel: PanelContainer = PanelContainer.new()
		panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var column: VBoxContainer = VBoxContainer.new()
		column.add_theme_constant_override("separation", 10)
		column.add_child(SkyLook.preview(id, Vector2(230, 150)))
		var label: Label = _text(tr("SKY_%s" % id.to_upper()), 30, Color.WHITE)
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		column.add_child(label)
		var button: Button = Button.new()
		button.custom_minimum_size = Vector2(0, 76)
		button.add_theme_font_size_override("font_size", 28)
		button.pressed.connect(_pick_sky.bind(id))
		UiMotion.add_press_bounce(button)
		column.add_child(button)
		panel.add_child(column)
		pair.add_child(panel)
		sky_buttons[id] = button


## پشت کارت‌ها و فرش‌های بازیکن؛ تازه‌ها با بازوبند پهلوانی می‌رسند.
func _build_looks() -> void:
	var data: SaveData = PlayerData.load(save_path)
	for kind: String in Looks.KINDS:
		var title: Label = _text(tr("LOOK_TITLE_" + kind.to_upper()), 42, OFFER_GOLD)
		title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_products.add_child(title)
		var grid: GridContainer = GridContainer.new()
		grid.name = "Looks_" + kind
		grid.columns = 3
		grid.add_theme_constant_override("h_separation", 12)
		grid.add_theme_constant_override("v_separation", 12)
		_products.add_child(grid)
		var ids: Array[String] = [""]
		ids.append_array(Looks.owned(data.player, kind))
		for id: String in ids:
			grid.add_child(_look_tile(kind, id))
	var hint: Label = _text(tr("LOOK_HINT"), 24, Color.WHITE)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_products.add_child(hint)
	_refresh_looks()


func _look_tile(kind: String, id: String) -> Control:
	var panel: PanelContainer = PanelContainer.new()
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var column: VBoxContainer = VBoxContainer.new()
	column.add_theme_constant_override("separation", 8)
	panel.add_child(column)
	var picture: Control = LookArt.picture(id if id != "" else kind, LOOK_SIZE)
	picture.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	column.add_child(picture)
	var label: Label = _text(LookArt.title(id), 24, Color.WHITE)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(label)
	var button: Button = Button.new()
	button.custom_minimum_size = Vector2(0, 68)
	button.add_theme_font_size_override("font_size", 26)
	button.pressed.connect(_wear.bind(kind, id))
	UiMotion.add_press_bounce(button)
	column.add_child(button)
	look_buttons[kind + ":" + id] = button
	return panel


func _refresh_looks() -> void:
	var player: Profile = PlayerData.load(save_path).player
	for key: String in look_buttons:
		var kind: String = key.get_slice(":", 0)
		var on: bool = Looks.worn(player, kind) == key.get_slice(":", 1)
		look_buttons[key].disabled = on
		look_buttons[key].text = tr("SKY_CHOSEN" if on else "SKY_PICK")


func _wear(kind: String, id: String) -> void:
	var data: SaveData = PlayerData.load(save_path)
	if not Looks.wear(data.player, kind, id) or PlayerData.save(data, save_path) != OK:
		return
	Sfx.play("select")
	LookArt.set_worn(kind, id)
	_refresh_looks()


func _refresh_skies(save: SaveData) -> void:
	var now_id: String = Skies.current(save.player, save.story_khan)
	for id: String in sky_buttons:
		var button: Button = sky_buttons[id]
		var rule: Dictionary = Skies.ALL[id]
		var mine: bool = Skies.owned(save.player, save.story_khan, id)
		button.disabled = id == now_id or (not mine and rule.has("khan"))
		button.theme_type_variation = &"PrimaryButton" if not mine and rule.has("gems") else &""
		if id == now_id:
			button.text = tr("SKY_CHOSEN")
		elif mine:
			button.text = tr("SKY_PICK")
		else:
			button.text = tr("PATH_GEMS_FMT") % Fa.digits(rule["gems"]) if rule.has("gems") else tr("SKY_KHAN_FMT") % Fa.digits(rule["khan"])


func _pick_sky(id: String) -> void:
	var data: SaveData = PlayerData.load(save_path)
	var fail: String = Skies.pick(data.player, data.story_khan, id)
	if fail == "no_gems":
		Sfx.play("error")
		_status.text = tr("SKY_NO_GEMS")
		return
	if fail != "" or PlayerData.save(data, save_path) != OK:
		return
	Sfx.play("select")
	SkyLook.set_current(id)
	SkyLook.refresh($Background)
	if Music.instance() != null:
		Music.instance().play(Music.home_track())
	_refresh()


## کارت ماه: اگر جمی مانده باشد، دکمه همان را می‌دهد؛ وگرنه خرید یا تمدید است.
func _refresh_card(player: Profile, button: Button, note: Label) -> void:
	var now: int = store.clock()
	var gems: int = MonthCard.due(player, now)
	var left: int = MonthCard.days_left(player, now)
	note.visible = left > 0
	note.text = tr("SHOP_CARD_LEFT_FMT") % Fa.digits(left)
	if gems > 0:
		button.text = tr("SHOP_CARD_CLAIM_FMT") % Fa.digits(gems)
		button.disabled = false
	UiMotion.nudge(button, gems > 0)


func _on_pressed(sku: String) -> void:
	if sku == Store.MONTH_CARD:
		var data: SaveData = PlayerData.load(save_path)
		if MonthCard.claim(data.player, store.clock()) > 0:
			if PlayerData.save(data, save_path) == OK:
				Sfx.play("gem")
				Juice.burst(self, rows[sku]["button"], OFFER_GOLD)
			_refresh()
			return
	if GameNews.is_off("shop"): # بازیابی خرید و جم ماهانه باز می‌ماند
		_on_status("closed")
		return
	if Store.PRODUCTS[sku].get("occasion", false) and Occasion.today(store.clock()).get("key", "") != occasion["key"]:
		_on_status("ended") # صفحه از مناسبت قبلی باز مانده؛ قهرمان روی صفحه دیگر همان نیست
		return
	store.buy(sku)


func _on_status(code: String) -> void:
	last_status = code
	if code == "unavailable":
		_status.text = tr("SHOP_STATUS_UNAVAILABLE" if store.backend.unavailable_reason() == "not_installed" else "SHOP_STATUS_UNAVAILABLE_GENERIC")
	else:
		_status.text = tr(STATUS_KEYS[code])
	_refresh()
	if code in ["failed", "rejected", "unavailable", "full", "ended", "closed"]:
		Sfx.play("error")
	if code == "success":
		DayStats.add("buys")
	if code == "success" or code == "restored":
		_celebrate()


## خرید موفق: جرقه‌ی طلایی و نور روی موجودی سکه، شمارنده می‌تپد.
func _celebrate() -> void:
	Juice.flash_screen(self, OFFER_GOLD, 0.18)
	Juice.burst(self, _wallet, OFFER_GOLD)
	Haptics.buzz(25)
	Sfx.play("purchase")
	WalletPill.bump(_wallet)
