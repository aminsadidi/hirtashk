# راهنمای کد برای برنامه‌نویس تازه

این صفحه می‌گوید هر چیز کجاست و از کجا شروع کنی. قاعده‌های کدنویسی در [AGENTS.md](../AGENTS.md) است.

## سه لایه

1. **قوانین بازی** در `src/core/`. هیچ گره، صحنه، فایل یا ساعتی نمی‌شناسد و نتیجه‌اش با یک `seed` همیشه یکی است. سرور آنلاین همین قوانین را به TypeScript دارد، پس هر تغییر این‌جا باید آن‌جا هم بیاید.
2. **چسب بازی** در `src/game/` و `src/platform/`: ذخیره، نبرد، آنلاین، صدا، خرید و تکه‌های آماده‌ی رابط.
3. **صفحه‌ها** در `scenes/`: هر پوشه یک صفحه.

محتوا (کارت، سنگر، فرمانده، داستان، معما) داده است و در `data/` می‌ماند. نوشته‌های رابط در `assets/i18n/strings.csv` است و با `tr("KEY")` خوانده می‌شود.

## راه بازیکن در صفحه‌ها

`launch` (پرده‌ی آغاز) ← `menu/main_menu` (خانه) ← `board` (نبرد) ← `match/result_screen` (نتیجه) ← خانه

بار اول، خانه یک‌راست به `prologue` و بعد `tutorial` می‌رود. رفتن بین صفحه‌ها همیشه با `ScreenTransition.go()` است.

## می‌خواهم ... را عوض کنم

| کار | فایل |
| --- | --- |
| قدرت یا توانایی یک کارت | `data/cards/`، بعد تراز را بسنج (پایین صفحه) |
| یک اثر تازه برای کارت | `src/core/effects/` و `docs/effects.md` |
| ترتیب اتفاق‌های یک نوبت | `src/core/rules_engine.gd` |
| محتوای بسته‌ها و جایزه‌ی شروع | `src/core/progress/chest_roll.gd` و `profile.gd` |
| هزینه‌ی ارتقا | `src/core/progress/collection.gd` و `docs/progression-spec.md` |
| چیدمان خانه | `scenes/menu/home/`؛ هر بخش یک فایل |
| ورق زدن خانه و وصل کردن بخش‌ها | `scenes/menu/main_menu.gd` |
| صفحه‌ی کارت‌ها | `scenes/collection/`: صفحه، خانه‌ی کارت (`card_cell`) و پنجره‌ی جزئیات (`card_detail`) |
| شکل کارت | `src/game/board/board_card.gd` و `card_look.gd` |
| نمایش اتفاق‌های نبرد | `src/game/board/event_animator.gd` |
| هوش حریف | `src/ai/` |
| ذخیره‌ی بازیکن | `src/game/save/`: `PlayerData.load()` و `PlayerData.save()` |
| بازی آنلاین | `src/game/online/` و `docs/online-protocol.md` |
| خرید مایکت | `src/platform/store/` و `docs/platform.md` |
| قاب و دکمه‌ها | `src/game/ui/plaque.gd` |

## چند نکته که وقت می‌گیرد

- **راست‌به‌چپ:** جایی که با `position` می‌گذاری، پیش از ورود گره به صفحه آینه می‌شود. یا `layout_direction = LTR` بگذار، یا جا را در `_ready` بده.
- **`free()` نزن:** موتور نسخه‌ی گوشی آن را روی بعضی گره‌ها نمی‌پذیرد. `queue_free()` بزن.
- **آزمون سبز کافی نیست:** آزمون‌ها با موتور آزمایشی اجرا می‌شوند. بسته‌ی آخر را با `tools/release_check.sh` روی موتور نسخه‌ی گوشی هم باز کن.
- **ذخیره‌ی کهنه:** چند صفحه هم‌زمان در خانه زنده‌اند. پیش از هر تغییر، `PlayerData.load()` بزن.
- **`_refresh`ها زیاد صدا می‌شوند:** قلم و رنگ (`add_theme_*_override`) را فقط وقتی عوض شده بگذار؛ هر بارش چیدمان را از نو می‌سازد.
- **کار سنگین:** زیر پرده‌ی آغاز یا گذار انجام بده، یا نقاشی را با `ArtWarmup` در پس‌زمینه بخوان.

## سنجیدن

| چه چیزی | دستور |
| --- | --- |
| همه‌ی آزمون‌ها | در [README](../README.md) |
| بیرون زدن از صفحه | `godot --headless --path . -s res://tools/layout_check.gd -- 720 1600` |
| رسیدن لمس به همه‌ی دکمه‌ها | `godot --headless --path . -s res://tools/touch_check.gd -- 720 1600` |
| نوشته‌های ریز | `godot --headless --path . -s res://tools/text_size_check.gd -- 720 1280` |
| بسته روی موتور گوشی | `sh tools/release_check.sh hirtashk.apk` |
| تراز کارت‌ها | `tools/balance_sim.gd` و `docs/balance-report.md` |

اگر داده‌ی کارت عوض شد، `data/deck_strength.json`، نبردهای ضبط‌شده در `test/golden/`، معماها (`tools/puzzle/`) و داده‌ی سرور هم باید تازه شوند.
