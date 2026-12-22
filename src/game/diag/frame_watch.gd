class_name FrameWatch
extends Node
## روانیِ نبرد را روی همین گوشی می‌سنجد؛ اگر بیشتر فریم‌ها کند بودند، منو یک بار «جلوه‌های سبک» را پیشنهاد می‌دهد.
## چیزی به بیرون نمی‌فرستد و خودش هیچ تنظیمی را عوض نمی‌کند.

const SAMPLES: int = 450
const WARMUP: int = 60 # ساخته شدن صحنه و سایه‌زن‌ها در آغاز نبرد حساب نیست
const SLOW_USEC: int = 38_000 # کمتر از حدود ۲۶ فریم در ثانیه
const PAUSE_USEC: int = 400_000 # بازی در پس‌زمینه بود
const SLOW_SHARE: float = 0.5

## نبردی در این اجرا کند بود.
static var slow_seen: bool = false

var _last: int = 0
var _frames: int = 0
var _slow: int = 0


func _process(_delta: float) -> void:
	var now: int = Time.get_ticks_usec()
	if _last > 0:
		add_frame(now - _last)
	_last = now


func add_frame(usec: int) -> void:
	if usec > PAUSE_USEC:
		return
	_frames += 1
	if _frames <= WARMUP:
		return
	if usec > SLOW_USEC:
		_slow += 1
	if _frames >= WARMUP + SAMPLES:
		if float(_slow) / SAMPLES > SLOW_SHARE:
			slow_seen = true
		set_process(false)
