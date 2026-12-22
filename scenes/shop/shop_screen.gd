extends SubScreen
## «فروشگاه»: کارت محصول‌ها با قیمت از مایکت، پیام وضعیت و «بازیابی خریدها».

const STATUS_KEYS: Dictionary = {
	"purchasing": "SHOP_STATUS_PURCHASING", "success": "SHOP_STATUS_SUCCESS", "cancelled": "SHOP_STATUS_CANCELLED",
	"failed": "SHOP_STATUS_FAILED", "full": "SHOP_STATUS_FULL", "owned": "SHOP_STATUS_OWNED",
	"restored": "SHOP_STATUS_RESTORED", "nothing_to_restore": "SHOP_STATUS_NOTHING_TO_RESTORE",
	"rejected": "SHOP_STATUS_REJECTED",
}
const CHEST_NAMES: Dictionary = {"wood": "CHEST_WOOD", "silver": "CHEST_SILVER", "gold": "CHEST_GOLD"}
const ICON_SIZE: Vector2 = Vector2(110, 92)
const CHEST_ICON_SIZE: Vector2 = Vector2(110, 124)
const OFFER_GOLD: Color = Color(1.0, 0.8, 0.36)
const BUY_SIZE: Vector2 = Vector2(190, 68)
const OFFER_GLOW_MIN: int = 10
const OFFER_GLOW_MAX: int = 24
const OFFER_PULSE: float = 1.1
const STACK_STEP: Vector2 = Vector2(14, 12)
const COINS_PER_STACK_STEP: int = 250

## درگاه و مسیر ذخیره؛ تست‌ها پیش از ورود به درخت می‌گذارند. store خالی = انتخاب خودکار.
var store: Store
var save_path: String = ""
var rows: Dictionary = {}  # sku -> {"button": Button}؛ متن دکمه همان قیمت است
var last_status: String = ""
var _wallet: Control

@onready var _products: VBoxContainer = %Products
@onready var _coins: Label = %CoinsLabel
@onready var _status: Label = %StatusLabel
@onready var _restore: Button = %RestoreButton
@onready var _back: Button = %BackButton


func _ready() -> void:
	if store == null:
		store = Store.new(null, save_path)
	_build_cards()
	_wallet = WalletPill.wrap(_coins)
	_back.pressed.connect(go_back)
	_restore.pressed.connect(store.restore)
	for b: Button in [_back, _restore]:
		UiMotion.add_press_bounce(b)
	store.status_changed.connect(_on_status)
	store.prices_changed.connect(_refresh)
	_refresh()
	store.start()
	UiMotion.play_intro([%Title, _products, _restore, _back])


func _build_cards() -> void:
	for sku: String in store.skus():
		var product: Dictionary = Store.PRODUCTS[sku]
		var panel: PanelContainer = PanelContainer.new()
		var line: HBoxContainer = HBoxContainer.new()
		line.add_theme_constant_override("separation", 16)
		var info: VBoxContainer = VBoxContainer.new()
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var name_label: Label = Label.new()
		name_label.text = tr(product["name"])
		name_label.add_theme_font_size_override("font_size", 40)
		name_label.add_theme_color_override("font_color", Color(1, 0.85, 0.35))
		var contents: Label = Label.new()
		contents.text = _contents_text(product)
		contents.add_theme_font_size_override("font_size", 26)
		contents.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		info.add_child(name_label)
		if contents.text != name_label.text:
			info.add_child(contents)
		else:
			contents.free()
		if not product["consumable"]:
			var once: Label = Label.new()
			once.text = tr("SHOP_ONCE")
			once.add_theme_font_size_override("font_size", 24)
			once.add_theme_color_override("font_color", Color(0.6, 1.0, 0.8))
			info.add_child(once)
		var button: Button = Button.new()
		button.custom_minimum_size = BUY_SIZE
		button.add_theme_font_size_override("font_size", 34)
		button.theme_type_variation = &"PrimaryButton"
		button.pressed.connect(store.buy.bind(sku))
		UiMotion.add_press_bounce(button)
		button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		line.add_child(_product_icon(product))
		line.add_child(info)
		line.add_child(button)
		panel.add_child(line)
		_products.add_child(panel)
		if sku == Store.STARTER_PACK:
			# بعد از ورود به درخت، تا قاب پایه از تم بازی بیاید (با حاشیه‌ی درونی‌اش)، نه تم پیش‌فرض.
			var offer: StyleBox = _offer_style(panel.get_theme_stylebox("panel"))
			panel.add_theme_stylebox_override("panel", offer)
			_pulse_offer(offer)
		rows[sku] = {"button": button}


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
		var chest: ColorRect = ChestLook.make(CHEST_ICON_SIZE)
		ChestLook.style(chest, product["chest"], "ready")
		chest.layout_direction = Control.LAYOUT_DIRECTION_LTR # جای مطلق؛ در فارسی آینه نشود
		chest.position = Vector2(0, ICON_SIZE.y - CHEST_ICON_SIZE.y)
		holder.add_child(chest)
		return holder
	var stack: Control = Control.new()
	stack.name = "CoinStack"
	stack.custom_minimum_size = ICON_SIZE
	stack.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	stack.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var count: int = coin_count(int(product["coins"]))
	var side: float = ICON_SIZE.y - STACK_STEP.y * (count - 1)
	for i in count:
		var coin: Control = RewardTile.coin()
		coin.layout_direction = Control.LAYOUT_DIRECTION_LTR
		coin.custom_minimum_size = Vector2(side, side)
		coin.size = coin.custom_minimum_size
		# سکه‌ی آخر (بالا و جلو) روی بقیه کشیده می‌شود.
		coin.position = Vector2((ICON_SIZE.x - side) * 0.5, 0) + STACK_STEP * Vector2(i - (count - 1) * 0.5, count - 1 - i)
		stack.add_child(coin)
	return stack


## چند سکه در نماد: بسته‌ی بزرگ‌تر = توده‌ی بلندتر (۱ تا ۳)، تا ارزش‌ها از هم پیدا باشند.
static func coin_count(coins: int) -> int:
	return clampi(1 + coins / COINS_PER_STACK_STEP, 1, 3)


## بسته‌ی شروع: قاب طلایی پهن با درخشش.
static func _offer_style(base: StyleBox) -> StyleBox:
	var style: StyleBox = base.duplicate()
	if style is StyleBoxFlat:
		var flat: StyleBoxFlat = style as StyleBoxFlat
		flat.border_color = OFFER_GOLD
		flat.set_border_width_all(4)
		flat.shadow_color = Color(OFFER_GOLD, 0.35)
		flat.shadow_size = OFFER_GLOW_MIN
		flat.bg_color = Color(0.12, 0.1, 0.28, 0.95)
		flat.set_corner_radius_all(26)
		flat.content_margin_top = 10
		flat.content_margin_bottom = 12
	return style


## درخشش آرام قاب بسته‌ی شروع (تپش سایه‌ی طلایی) تا چشم به پیشنهاد ویژه برود.
func _pulse_offer(offer: StyleBox) -> void:
	if not offer is StyleBoxFlat or SettingsStore.light():
		return
	var tween: Tween = create_tween().set_loops()
	tween.tween_property(offer, "shadow_size", OFFER_GLOW_MAX, OFFER_PULSE).set_trans(Tween.TRANS_SINE)
	tween.tween_property(offer, "shadow_size", OFFER_GLOW_MIN, OFFER_PULSE).set_trans(Tween.TRANS_SINE)


func _contents_text(product: Dictionary) -> String:
	var parts: Array[String] = []
	if int(product["coins"]) > 0:
		parts.append(tr("SHOP_CONTENT_COINS_FMT") % Fa.digits(product["coins"]))
	if product["chest"] != "":
		parts.append(tr("SHOP_CONTENT_CHEST_FMT") % tr(CHEST_NAMES[product["chest"]]))
	return "\n+ ".join(parts) # هر قلم در سطری جدا، تا متن وسط نام نشکند


func _refresh() -> void:
	_coins.text = tr("SHOP_COINS_FMT") % Fa.digits(PlayerData.load(save_path).player.collection.coins)
	var owned: bool = PurchaseLedger.load_from(store.ledger_path).starter_pack
	for sku: String in rows:
		var price: String = store.price_of(sku)
		var button: Button = rows[sku]["button"]
		var is_owned: bool = sku == Store.STARTER_PACK and owned
		button.text = tr("SHOP_OWNED") if is_owned else (Fa.digits(price) if price != "" else tr("SHOP_NO_PRICE"))
		button.disabled = is_owned or not store.is_available()
	_restore.disabled = not store.is_available()


func _on_status(code: String) -> void:
	last_status = code
	if code == "unavailable":
		_status.text = tr("SHOP_STATUS_UNAVAILABLE" if store.backend.unavailable_reason() == "not_installed" else "SHOP_STATUS_UNAVAILABLE_GENERIC")
	else:
		_status.text = tr(STATUS_KEYS[code])
	_refresh()
	if code == "success" or code == "restored":
		_celebrate()


## خرید موفق: جرقه‌ی طلایی و نور روی موجودی سکه، شمارنده می‌تپد.
func _celebrate() -> void:
	Juice.flash_screen(self, OFFER_GOLD, 0.18)
	Juice.burst(self, _wallet, OFFER_GOLD)
	Haptics.buzz(25)
	Sfx.play("power_up")
	WalletPill.bump(_wallet)
