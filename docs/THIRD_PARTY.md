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
| تصویر کارت‌ها و سنگرها | `assets/art/cards`، `assets/art/locations` | ساخته‌ی صاحب بازی با هوش مصنوعی (ایجنت تصویر با پرامپت‌های `docs/art-agent-brief.md`) | پوشه‌ی درایو `hirtashk-art` |

- پیش از انتشار باید شرایط ابزار تصویرساز برای **استفاده‌ی تجاری** دوباره بررسی و نام دقیق مدل اینجا ثبت شود.
- اندازه‌ی بازی: پس‌زمینه‌ها jpg با ۵۱۲×۷۶۸، پهلوان‌ها webp شفاف (سبز پیش‌تر پاک شده)، سنگرها ۱۲۸۰×۷۲۰.

## صداها

| صدا | مسیر | سازنده | لایسنس |
| --- | --- | --- | --- |
| همه‌ی افکت‌های صوتی (کارت، رجز، برد و باخت، صندوق، دکمه) | `assets/audio/sfx/*.ogg` | ساخته‌ی خود پروژه با کد `tools/make_sfx.py` (سنتز از صفر: سیم زخمه‌ای شبیه سنتور و تار، دف، نویز؛ بدون هیچ نمونه‌ی صوتی بیرونی) | مال خود پروژه |

- برای ساختن دوباره: `python3 tools/make_sfx.py` (به numpy و ffmpeg با libvorbis نیاز دارد).
- موسیقی هنوز نداریم. هر موسیقی بیرونی باید لایسنس CC0 یا تجاری آزاد داشته باشد و اینجا ثبت شود (قرارداد مایکت، بند مالکیت معنوی).
