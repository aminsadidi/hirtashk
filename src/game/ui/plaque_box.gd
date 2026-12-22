@tool
class_name PlaqueBox
extends StyleBox
## لوح کتیبه‌ای برای تم: همان ظاهر Plaque، ولی از عکس آماده (tools/bake_plaques.gd) تا هر دکمه و قاب بازی بدون شیدر جدا یکدست باشد.
## عکس دو برابر اندازه‌ی طراحی است تا روی گوشی‌های پرتراکم تیز بماند (StyleBoxTexture این مقیاس را ندارد).

const SCALE: float = 2.0

@export var texture: Texture2D
## اندازه‌ی گوشه به واحد طراحی، با حاشیه‌ی سایه.
@export var corner: float = 40.0
## جای سایه و درخشش بیرون از کادر گره.
@export var pad: float = 14.0
## رنگی که در عکس ضرب می‌شود (بیش از ۱ = روشن‌تر)؛ برای تپش.
@export var tint: Color = Color.WHITE:
	set(v):
		tint = v
		emit_changed()


## قاب پنل با عکس دیگر (panel_ready، panel_boss) و همان حاشیه‌های درونی base.
static func panel(look: String, base: StyleBox) -> PlaqueBox:
	var box: PlaqueBox = PlaqueBox.new()
	box.texture = load("res://assets/ui/plaques/%s.png" % look)
	box.corner = 46.0
	for side: Side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
		box.set_content_margin(side, base.get_content_margin(side))
	return box


func _draw(item: RID, rect: Rect2) -> void:
	if texture == null:
		return
	var out: Rect2 = rect.grow(pad)
	var source: Vector2 = texture.get_size()
	# لوح کوتاه‌تر از دو گوشه: گوشه‌ها با هم کوچک می‌شوند
	var k: float = minf(1.0, minf(out.size.x, out.size.y) / (corner * 2.0))
	var c: float = corner * k
	var from: float = corner * SCALE
	var xs: Array[Vector2] = [Vector2(out.position.x, c), Vector2(out.position.x + c, out.size.x - c * 2.0), Vector2(out.end.x - c, c)]
	var ys: Array[Vector2] = [Vector2(out.position.y, c), Vector2(out.position.y + c, out.size.y - c * 2.0), Vector2(out.end.y - c, c)]
	var us: Array[Vector2] = [Vector2(0.0, from), Vector2(from, source.x - from * 2.0), Vector2(source.x - from, from)]
	var vs: Array[Vector2] = [Vector2(0.0, from), Vector2(from, source.y - from * 2.0), Vector2(source.y - from, from)]
	for i: int in 3:
		for j: int in 3:
			if xs[i].y > 0.0 and ys[j].y > 0.0:
				texture.draw_rect_region(item, Rect2(xs[i].x, ys[j].x, xs[i].y, ys[j].y), Rect2(us[i].x, vs[j].x, us[i].y, vs[j].y), tint)


func _get_draw_rect(rect: Rect2) -> Rect2:
	return rect.grow(pad)
