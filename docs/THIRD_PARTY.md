# ابزارها و لایسنس‌ها

همه ابزارهای زیر استفاده تجاری را مجاز می‌کنند. متن کامل هر لایسنس کنار خود ابزار است و
در بازی در صفحه‌ی «درباره‌ی بازی» (از «تماس با ما») نشان داده می‌شود: لایسنس گودو از `Engine.get_license_text()`
و بقیه از `assets/legal/third_party_licenses.txt`. هر ابزار یا فونت تازه باید به آن فایل هم اضافه شود.

| ابزار | مسیر | نسخه | لایسنس | منبع |
| --- | --- | --- | --- | --- |
| Card Framework | `addons/card-framework` | 1.4.0 | MIT | https://github.com/chun92/card-framework |
| gdUnit4 | `addons/gdUnit4` | 7.0.0 | MIT | https://github.com/godot-gdunit-labs/gdUnit4 |
| Myket IAP for Godot | `addons/MyketInAppBilling` | 2.0.0 | MIT (SDK مایکت: شرایط خود مایکت) | https://github.com/itzmiadm/Myket-IAP-Godot |
| Maaack's Game Template و افزونه‌های همراه | `addons/maaacks_*` | 1.8.1 | MIT | https://github.com/Maaack/Godot-Game-Template |
| وزیرمتن | `assets/fonts/vazirmatn` | 33 | OFL 1.1 | https://github.com/rastikerdar/vazirmatn |
| لاله‌زار | `assets/fonts/lalezar` | 1.0 | OFL 1.1 | https://github.com/google/fonts/tree/main/ofl/lalezar |
| استعداد | `assets/fonts/estedad` | - | OFL 1.1 | https://github.com/aminabedi68/Estedad |

## نکته‌ها

- **مایکت:** افزونه برای گودو ۴.۷.۲ ساخته شده و باید روی ۴.۸ با برنامه مایکت روی گوشی تست شود.
  این افزونه وابستگی `play-services-ads-identifier` را اضافه می‌کند؛ پیش از انتشار باید بررسی شود
  که با قانون «کمترین مجوز» قرارداد مایکت جور است یا نه.
- **قالب Maaack:** افزونه‌ها کپی شده‌اند ولی هنوز فعال نیستند. وقتی سراغ منوها رفتیم، در ادیتور
  فعال می‌شوند و نصب‌کننده خودش صحنه‌های نمونه منو را در پروژه کپی می‌کند.
- **نام بسته اندروید** فعلاً `ir.hirtashk.game` است. بعد از اولین انتشار در مایکت قابل تغییر نیست.

## تصویرهای بازی

| تصویر | مسیر | سازنده | منبع |
| --- | --- | --- | --- |
| تصویر کارت‌ها، سنگرها و خوان‌های داستان | `assets/art/cards`، `assets/art/locations`، `assets/art/story` | ساخته‌ی صاحب بازی با هوش مصنوعی (ایجنت تصویر با پرامپت‌های `docs/art-agent-brief.md`) | پوشه‌ی درایو `hirtashk-art` |
| آیکن‌های منو و دکمه‌ها | `assets/ui/icons/*.png` | کشیده‌ی خود پروژه با کد (PIL، شکل‌های ساده؛ بدون منبع بیرونی) | مال خود پروژه |

- پیش از انتشار باید شرایط ابزار تصویرساز برای **استفاده‌ی تجاری** دوباره بررسی و نام دقیق مدل اینجا ثبت شود.
- اندازه‌ی بازی: پس‌زمینه‌ها jpg با ۵۱۲×۷۶۸، پهلوان‌ها webp شفاف (سبز پیش‌تر پاک شده)، سنگرها ۱۲۸۰×۷۲۰.

## صداها

افکت‌های «syn» ساخته‌ی خود پروژه‌اند؛ بقیه از بسته‌های **CC0** (دامنه‌ی عمومی، استفاده‌ی تجاری آزاد و بدون اجبار به نام بردن) که روی OpenGameArt با فیلد لایسنس CC0 ثبت شده‌اند. جدول کامل هر صدا و منبعش در `assets/audio/sfx/README.md`.

| منبع | سازنده | لایسنس | صفحه‌ی منبع | فایل اصلی | کجا استفاده شده |
| --- | --- | --- | --- | --- | --- |
| Casino Audio (54 casino sound effects) | Kenney (kenney.nl) | CC0 1.0 | https://opengameart.org/content/54-casino-sound-effects-cards-dice-chips | `kenney_casino-audio.zip`: card-place-2, card-slide-1, card-slide-3, card-shove-1, chips-stack-3 (`.ogg`) | card_place, card_return, card_move, card_hide, purchase |
| Interface Sounds | Kenney (kenney.nl) | CC0 1.0 | https://opengameart.org/content/interface-sounds | `kenney_interfaceSounds.zip`: error_001, error_003, maximize_004, pluck_002, click_004, toggle_002, back_002 | invalid, error, zoom, select, tab, toggle, back |
| 50 RPG sound effects | Kenney (kenney.nl) | CC0 1.0 | https://opengameart.org/content/50-rpg-sound-effects | `RPGsounds_Kenney.zip`: metalLatch, clothBelt2, handleCoins, handleCoins2 | end_turn, retreat, coins, reward, purchase |
| 75 CC0 breaking / falling / hit sfx | rubberduck | CC0 1.0 | https://opengameart.org/content/75-cc0-breaking-falling-hit-sfx | `sfx_breaking_and_falling.zip`: bfh1_rock_breaking_02.ogg | destroy (لایه‌ی زیرین) |
| Santur.wav (سنتورنوازی ایرانی؛ نوازنده Peyman Heydarian، ضبط ۲۰۱۱ در SOAS لندن) | xserra (Freesound) | **CC BY 4.0** (نام بردن اجباری؛ در «درباره‌ی بازی» آمده) | https://freesound.org/people/xserra/sounds/125654/ | `Santur.wav` (پیش‌نمایش hq همان صفحه) | موسیقی منو و نبرد (`assets/audio/music/*.ogg`)؛ تغییر: برش، سرعت ۹۲٪ و ۱۱۲٪، EQ، ریورب، لایه‌ی دورون، لوپ بی‌درز |
| Middle East Ethnic Tribal Percussion (90 bpm) | RastSound (Freesound) | CC0 1.0 | https://freesound.org/people/RastSound/sounds/322327/ | `Middle East Ethnic Tribal Percussion (90 bpm)` (پیش‌نمایش hq) | بستر ضرب موسیقی نبرد |
| ساخته‌ی خود پروژه | پروژه | مال خود پروژه | `tools/make_sfx.py` | - | همه‌ی افکت‌های «syn» (سنتز از صفر: سیم زخمه‌ای شبیه سنتور و تار، دف، گنگ، نویز) |

- همه را `tools/build_audio.py` پردازش می‌کند (بریدن سکوت، هم‌سطح کردن بلندی، تک‌کاناله ۴۴٫۱ کیلوهرتز Ogg Vorbis؛ موسیقی استریو ۸۰kbps).
- برای ساختن دوباره: `python3 tools/make_sfx.py <rawdir>`، `python3 tools/make_music.py <fsdir> <rawdir>` و بعد `python3 tools/build_audio.py <rawdir> <srcdir>` (به numpy و ffmpeg با libvorbis نیاز دارد).
- هر موسیقی یا صدای بیرونی دیگر باید لایسنس CC0 یا تجاری آزاد داشته باشد و اینجا ثبت شود (قرارداد مایکت، بند مالکیت معنوی).
- موسیقی نبرد روی ضرب واقعی RastSound یک الگوی دف/تمبک ساخته‌ی خود پروژه (`tools/make_music.py`) هم دارد. هیچ ملودی‌ای ساخته نشده؛ فقط ضبط سنتور ویرایش شده است.
- ضبط‌ها «پیش‌نمایش» Freesound هستند (MP3 با کیفیت بالا)، چون دانلود فایل اصلی حساب کاربری می‌خواهد. اگر نسخه‌ی اصلی WAV گرفته شد، `make_music.py` را دوباره اجرا کنید.
