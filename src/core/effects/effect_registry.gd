class_name EffectRegistry
extends RefCounted
## نام effect -> پیاده‌سازی. اثر ناشناخته (هنوز پیاده نشده) هیچ کاری نمی‌کند و false برمی‌گرداند.


static func apply(ctx: EffectContext, ab: Dictionary) -> bool:
	match ab.get("effect", ""):
		"add_power":
			AddPowerEffect.apply(ctx, ab)
		"draw":
			DrawEffect.apply(ctx, ab)
		"destroy":
			DestroyEffect.apply(ctx, ab)
		"cost_mod":
			CostModEffect.apply(ctx, ab)
		"add_farr":
			AddFarrEffect.apply(ctx, ab)
		_:
			return false
	return true
