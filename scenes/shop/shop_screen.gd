extends SubScreen
## «فروشگاه»: کارت محصول‌ها با قیمت از مایکت، پیام وضعیت و «بازیابی خریدها».

const STATUS_KEYS: Dictionary = {
	"purchasing": "SHOP_STATUS_PURCHASING", "success": "SHOP_STATUS_SUCCESS", "cancelled": "SHOP_STATUS_CANCELLED",
	"failed": "SHOP_STATUS_FAILED", "full": "SHOP_STATUS_FULL", "owned": "SHOP_STATUS_OWNED",
	"restored": "SHOP_STATUS_RESTORED", "nothing_to_restore": "SHOP_STATUS_NOTHING_TO_RESTORE",
	"rejected": "SHOP_STATUS_REJECTED",
}
const CHEST_NAMES: Dictionary = {"wood": "CHEST_WOOD", "silver": "CHEST_SILVER", "gold": "CHEST_GOLD"}

## درگاه و مسیر ذخیره؛ تست‌ها پیش از ورود به درخت می‌گذارند. store خالی = انتخاب خودکار.
var store: Store
var save_path: String = ""
var rows: Dictionary = {}  # sku -> {"button": Button}؛ متن دکمه همان قیمت است
var last_status: String = ""

@onready var _products: VBoxContainer = %Products
@onready var _coins: Label = %CoinsLabel
@onready var _status: Label = %StatusLabel
@onready var _restore: Button = %RestoreButton
@onready var _back: Button = %BackButton


func _ready() -> void:
	if store == null:
		store = Store.new(null, save_path)
	_build_cards()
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
		contents.add_theme_font_size_override("font_size", 28)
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
		button.custom_minimum_size = Vector2(230, 68)
		button.add_theme_font_size_override("font_size", 34)
		button.theme_type_variation = &"PrimaryButton"
		button.pressed.connect(store.buy.bind(sku))
		UiMotion.add_press_bounce(button)
		button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		line.add_child(info)
		line.add_child(button)
		panel.add_child(line)
		_products.add_child(panel)
		rows[sku] = {"button": button}


func _contents_text(product: Dictionary) -> String:
	var parts: Array[String] = []
	if int(product["coins"]) > 0:
		parts.append(tr("SHOP_CONTENT_COINS_FMT") % Fa.digits(product["coins"]))
	if product["chest"] != "":
		parts.append(tr("SHOP_CONTENT_CHEST_FMT") % tr(CHEST_NAMES[product["chest"]]))
	return " + ".join(parts)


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
