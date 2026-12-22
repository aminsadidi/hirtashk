class_name WalletPill
extends RefCounted
## کیف سکه: قرص لاجوردی با لبه‌ی طلایی، سکه‌ی طلایی و موجودی. منو و فروشگاه از همین استفاده می‌کنند.

const BG: Color = Color(0.05, 0.06, 0.16, 0.85)
const BORDER: Color = Color(1.0, 0.78, 0.35, 0.8)
const TEXT: Color = Color(1.0, 0.88, 0.5)
const COIN: Vector2 = Vector2(44, 44)
const FONT_SIZE: int = 30
const BUMP_SCALE: Vector2 = Vector2(1.25, 1.25)


## برچسب را در جای خودش داخل قرص می‌گذارد و قرص را برمی‌گرداند.
static func wrap(label: Label, icon: Control = null) -> PanelContainer:
	var pill: PanelContainer = PanelContainer.new()
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = BG
	style.border_color = BORDER
	style.set_border_width_all(2)
	style.set_corner_radius_all(30)
	style.content_margin_left = 10
	style.content_margin_right = 18
	pill.add_theme_stylebox_override("panel", style)
	pill.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	pill.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	var coin: Control = icon if icon != null else RewardTile.coin()
	coin.custom_minimum_size = COIN
	label.add_theme_font_size_override("font_size", FONT_SIZE)
	label.add_theme_color_override("font_color", TEXT)
	var parent: Node = label.get_parent()
	var owner: Node = label.owner
	if parent != null:
		var index: int = label.get_index()
		parent.remove_child(label)
		parent.add_child(pill)
		parent.move_child(pill, index)
	row.add_child(coin)
	row.add_child(label)
	pill.add_child(row)
	# جابه‌جایی مالک را پاک می‌کند؛ find_child فقط از گره‌های مالک‌دار پایین می‌رود.
	if owner != null:
		pill.owner = owner
		row.owner = owner
		label.owner = owner
	return pill


## تپش کوتاه وقتی موجودی عوض می‌شود.
static func bump(pill: Control) -> void:
	pill.pivot_offset = pill.size * 0.5
	var tween: Tween = pill.create_tween()
	tween.tween_property(pill, "scale", BUMP_SCALE, 0.15).set_trans(Tween.TRANS_BACK)
	tween.tween_property(pill, "scale", Vector2.ONE, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
