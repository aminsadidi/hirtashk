# هیرتاشک

بازی کارتی موبایل با موتور **Godot 4.8** (GDScript، رندرر Compatibility)، برای انتشار در مایکت.

## ساختار

| پوشه | محتوا |
| --- | --- |
| `scenes/` | صحنه‌های بازی (فعلاً فقط صفحه شروع آزمایشی) |
| `src/` | کد قوانین بازی و سیستم‌ها (هنوز خالی) |
| `test/` | تست‌های gdUnit4 |
| `assets/fonts/` | فونت‌های فارسی با لایسنس OFL |
| `addons/` | ابزارهای آماده (جدول پایین) |

## اجرا روی لپ‌تاپ

1. مخزن را کلون کن و پوشه را در گودو ۴.۸ باز کن (Import).
2. F5 را بزن. صفحه شروع باید «هیرتاشک» را راست‌به‌چپ و با فونت لاله‌زار نشان بدهد.

## APK آزمایشی

روی هر PR، گردش کار **CI** در GitHub Actions تست‌ها را اجرا می‌کند و یک APK آزمایشی می‌سازد.
از صفحه Actions، اجرای مربوطه را باز کن و `hirtashk-debug-apk` را دانلود کن.

## تست‌ها

```bash
godot --headless --path . -s -d --remote-debug tcp://127.0.0.1:0 \
  res://addons/gdUnit4/bin/GdUnitCmdTool.gd -a res://test --ignoreHeadlessMode
```

## ابزارهای آماده

جزئیات لایسنس‌ها در [docs/THIRD_PARTY.md](docs/THIRD_PARTY.md) است.
