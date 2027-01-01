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
| تصویر کارت‌ها، سنگرها، فرمانده‌ها، خوان‌ها و مقدمه‌ی داستان | `assets/art/cards`، `assets/art/locations`، `assets/art/story`، `assets/art/commanders`، `assets/art/faces`، `assets/art/avatars`، `assets/art/festival` (`yalda_*` و `nowruz_*`)، `assets/art/story/defeat.jpg` (`big_defeat_v01`)، `assets/art/commanders/pourya_vali.webp` (`pourya_vali_v05`)، `assets/art/faces/foe_*.webp` (`story_foe_1_v01`، `story_foe_2_v01`، `story_foe_3_v02`)، `assets/art/story/c2_khan_4.jpg` (فریدونِ بی‌گرز از `fereydun_calm_v02` روی پس‌زمینه‌ی کارت خودش)، `assets/art/story/sohrab_*.jpg` (نبرد رستم و سهراب از `rostam_sohrab_duel_*`، `land_battle_plain_*` و `it_rostam_armband_v01`)، `assets/art/tales` (`worm_*`، `skin_*` و `chess_*`، نقاشی‌های سه قصه‌ی شب)، `assets/art/prologue` (ورق‌ها، کتاب سه‌بعدی و بافت دود با `tools/story/` از همین نقاشی‌ها ساخته شده‌اند؛ پرِ سیمرغ `prologue/feather.webp` از نقاشی زال، و سنگرهای `ivan_madain`، `tabriz` و `zurkhaneh` از پس‌زمینه‌های انوشیروان، ستارخان و پهلوان زورخانه بریده شده‌اند) | ساخته‌ی صاحب بازی با هوش مصنوعی (ایجنت تصویر با پرامپت‌های `docs/art-agent-brief.md`) | پوشه‌ی درایو `hirtashk-art` |
| مدال‌های لیگ | `assets/ui/league/*.webp` | ساخت خود پروژه با Blender (`tools/icons3d`؛ بدون منبع بیرونی) | مال خود پروژه |
| بسته‌ها، کیسه‌ها، بازوبند پهلوانی و آیکن‌های نوار پایین | `assets/ui/rewards/*.webp`، `assets/ui/nav/*.webp` | ساخت خود پروژه با Blender (`tools/icons3d`؛ بدون منبع بیرونی) | مال خود پروژه |
| پلاک دکمه‌ها و پنجره‌ها | `assets/ui/plaques/*.png` | کشیده‌ی خود پروژه با کد (`tools/bake_plaques.gd`) | مال خود پروژه |
| آیکن‌های منو و دکمه‌ها | `assets/ui/icons/*.png` | کشیده‌ی خود پروژه با کد (PIL، شکل‌های ساده؛ بدون منبع بیرونی) | مال خود پروژه |

- پیش از انتشار باید شرایط ابزار تصویرساز برای **استفاده‌ی تجاری** دوباره بررسی و نام دقیق مدل اینجا ثبت شود.
- اندازه‌ی بازی: پس‌زمینه‌ها jpg با ۵۱۲×۷۶۸، پهلوان‌ها webp شفاف (سبز پیش‌تر پاک شده)، سنگرها ۱۲۸۰×۷۲۰.

## صداها

همه‌ی آهنگ‌ها و افکت‌ها، جز ردیف «جمنای» پایین، ساخته‌ی خود پروژه‌اند (آهنگ‌سازی و چیدمان در `tools/audio/`)، از ضبط سازها و صداهای واقعی با لایسنس **CC0 1.0** (دامنه‌ی عمومی: استفاده‌ی تجاری آزاد، بدون اجبار به نام بردن). تنها صداهای ساخته‌شده با هوش مصنوعی همان‌هایی‌اند که در ردیف «جمنای» نام برده شده‌اند.

| منبع | لایسنس | کجا |
| --- | --- | --- |
| VSCO 2 Community Edition (Versilian Studios) — https://versilian-studios.com/vsco-community/ | CC0 1.0 | زهی، برنجی، تیمپانی، هارپ، سنج، گونگ |
| Versilian Community Sample Library (VCSL) — https://versilian-studios.com/vcsl/ | CC0 1.0 | طبل قاب‌دار (دف)، دارابوکا (تمبک)، سالتری (سنتور)، استرام‌استیک (تار)، رکوردر (نی) |
| unsheath_sword.wav by Qat — https://freesound.org/people/Qat/sounds/107589/ | CC0 1.0 | افکت |
| whoosh+boom.wav by Capashen — https://freesound.org/people/Capashen/sounds/118934/ | CC0 1.0 | افکت |
| Arrow Release and Hit.wav by calvarychurchatlanta — https://freesound.org/people/calvarychurchatlanta/sounds/179996/ | CC0 1.0 | افکت |
| Horse Gallop - Loopable.mp3 by HebronTheatre — https://freesound.org/people/HebronTheatre/sounds/197212/ | CC0 1.0 | افکت |
| fire-whoosh.wav by hnhnh — https://freesound.org/people/hnhnh/sounds/244926/ | CC0 1.0 | افکت |
| Santur Phrase I by nsmusic — https://freesound.org/people/nsmusic/sounds/258090/ | CC0 1.0 | ضربه‌ی سنتور در موسیقی و افکت‌ها |
| Basic Fire Whoosh 2 by LookIMadeAThing — https://freesound.org/people/LookIMadeAThing/sounds/260555/ | CC0 1.0 | افکت |
| Swing.mp3 by XxChr0nosxX — https://freesound.org/people/XxChr0nosxX/sounds/268227/ | CC0 1.0 | افکت |
| Unsheathed blade by deleted_user_2906614 — https://freesound.org/people/deleted_user_2906614/sounds/320521/ | CC0 1.0 | افکت |
| arrow hitting target.wav by dleigh — https://freesound.org/people/dleigh/sounds/321129/ | CC0 1.0 | افکت |
| tinfoil 05.wav by Anthousai — https://freesound.org/people/Anthousai/sounds/337524/ | CC0 1.0 | افکت |
| Swish Single 4 by deleted_user_6479820 — https://freesound.org/people/deleted_user_6479820/sounds/393811/ | CC0 1.0 | افکت |
| sound aluminum foil unroll tear wrap put down - homemade.wav by buzzatsea — https://freesound.org/people/buzzatsea/sounds/431219/ | CC0 1.0 | افکت |
| Sword Hit by qubodup — https://freesound.org/people/qubodup/sounds/442769/ | CC0 1.0 | افکت |
| cannon.mp3 by Kneeling — https://freesound.org/people/Kneeling/sounds/448002/ | CC0 1.0 | افکت |
| big stone door suddenly slamming shut by PaceHeart — https://freesound.org/people/PaceHeart/sounds/465807/ | CC0 1.0 | افکت |
| Bass Impact - Ki_01.mp3 by Kievinay — https://freesound.org/people/Kievinay/sounds/512389/ | CC0 1.0 | افکت |
| purse_coin by cupido-1 — https://freesound.org/people/cupido-1/sounds/519645/ | CC0 1.0 | افکت |
| Foley_Impact_Smash_Tiles_Stereo.wav by Nox_Sound — https://freesound.org/people/Nox_Sound/sounds/554367/ | CC0 1.0 | افکت |
| Shuffling Through Gold Coins on a Soft Surface.wav by The_Frisbee_of_Peace — https://freesound.org/people/The_Frisbee_of_Peace/sounds/575584/ | CC0 1.0 | افکت |
| SFX_STICKERRIPPER_foilBooms_04.wav by MrFossy — https://freesound.org/people/MrFossy/sounds/590363/ | CC0 1.0 | افکت |
| Sword Contact (with swipe) by ultraaxvii — https://freesound.org/people/ultraaxvii/sounds/591155/ | CC0 1.0 | افکت |
| Large Wings Flapping - Foley.wav by tothrec2 — https://freesound.org/people/tothrec2/sounds/596541/ | CC0 1.0 | افکت |
| Swing grunt.mp3 by DeqstersLab — https://freesound.org/people/DeqstersLab/sounds/661242/ | CC0 1.0 | ورود رستم |
| 2022-01-14-crystal-bell-08.flac by arseniiv — https://freesound.org/people/arseniiv/sounds/614832/ | CC0 1.0 | افکت |
| Card.wav by CaptainYulef — https://freesound.org/people/CaptainYulef/sounds/638697/ | CC0 1.0 | افکت |
| bamboo1.wav by PercussionFiend — https://freesound.org/people/PercussionFiend/sounds/66220/ | CC0 1.0 | افکت |
| Woodblock-soft.wav by hollandm — https://freesound.org/people/hollandm/sounds/692828/ | CC0 1.0 | افکت |
| Eagle s.mp3 by GrayEpic — https://freesound.org/people/GrayEpic/sounds/697363/ | CC0 1.0 | افکت |
| War Horn Dark Cinematic Sound Effect by anderson91santos — https://freesound.org/people/anderson91santos/sounds/714562/ | CC0 1.0 | افکت |
| Paper Page Flip by OnlyOz — https://freesound.org/people/OnlyOz/sounds/828802/ | CC0 1.0 | افکت |
| whoosh low by MeanRaccoon — https://freesound.org/people/MeanRaccoon/sounds/830856/ | CC0 1.0 | افکت |
| flipCard.wav by Splashdust — https://freesound.org/people/Splashdust/sounds/84322/ | CC0 1.0 | افکت |
| Gem Sparkle by Qvantor — https://freesound.org/people/Qvantor/sounds/878614/ | CC0 1.0 | افکت |

- ضبط‌های Freesound «پیش‌نمایش hq» همان صفحه‌اند. لایسنس هرکدام از صفحه‌ی خودش خوانده شده است.
- هر موسیقی یا صدای بیرونی دیگر باید لایسنس CC0 یا تجاری آزاد داشته باشد و اینجا ثبت شود (قرارداد مایکت، بند مالکیت معنوی).
- جمنای (Google Gemini): `legendary.ogg`، `legendary_2.ogg` و لایه‌ی موسیقی `chest_open.ogg` از فایل `hero_rostam_1.mp3` بریده شده‌اند که صاحب بازی در ۲۹ دسامبر ۲۰۲۶ با حساب پولی گوگل وان خودش و متن خود پروژه ساخت (ضربه‌های ثانیه‌ی ۶٫۸، ۱۴٫۹ و ۲۲٫۹؛ یک نیم‌پرده پایین‌تر تا با رِ موسیقی بازی بخواند). از همان حساب و همان روز: `menu.ogg` از `menu_2.mp3`، و `battle.ogg` با `battle_high.ogg` از `battle_a_1.mp3` (بریده و یکدست‌شده با `tools/audio/gemini_music.py`). از همان حساب و متن‌ها (۲۹ و ۳۰ دسامبر ۲۰۲۶، وارد شده ۱ ژانویه‌ی ۲۰۲۷): `battle_b.ogg` و `battle_b_high.ogg` از `battle_b_4.mp3`، `boss.ogg` از `boss_3.mp3`، `story.ogg` از `story_1.mp3` و `yalda.ogg` از `yalda_1.mp3` (با `tools/audio/gemini_music_2.py`). هر صدای جمنای دیگری هم همین‌جا ثبت شود.
- ElevenLabs: به گفته‌ی صاحب بازی (۲۹ دسامبر ۲۰۲۶)، پشتیبانی ElevenLabs به او اجازه داده خروجی همین حساب رایگان را تجاری به کار ببرد. شرایط عمومی سایت برای پلن رایگان چنین اجازه‌ای ندارد، پس متن پاسخ پشتیبانی باید نزد صاحب بازی بماند. هر صدای ElevenLabs که وارد بازی شود همین‌جا ثبت شود (فعلاً هیچ).
- Game logo (`assets/brand/logo.webp`, outlines in `tools/brand/wordmark.json`): lettering shaped with Rubik Black, SIL OFL 1.1 (https://github.com/googlefonts/rubik). Launcher icon and launch screen pictures (`boot.png`, `splash_*.png`): our own Hirtashk paintings (project Drive, folder hirtashk-art: `hirtashk_angry_v02`, `hirtashk_young_hero_v02`, `hirtashk_victory_v02`, `big_all_heroes_v01`), also used for `launch.webp`, `clash_enter.webp`, `clash_leave.webp` and `home_hirtashk.webp`; recipes in `tools/brand/` (`key_hero.py`, `make_brand.cjs`, `make_splash.cjs`, `make_launch.cjs`).
- Shahnameh verses in `data/story/tales.json`: Ferdowsi (public domain), text as published by Ganjoor (https://ganjoor.net/ferdousi/shahname). The prose retelling is ours.
- `assets/art/festival/weather_*.webp` (petal, leaf, snow, drop): drawn by us. The occasion stories in `assets/story/occasions.json` are our own prose, retelling history and the Shahnameh.
- `assets/art/looks/back_nowruz.webp`: cut from our own Nowruz painting by `tools/looks/nowruz_back.py`.
- Story pictures of chapters 5 and 6 (`assets/art/story/c5_*`, `c6_*`, `assets/art/faces/c5_*`, `c6_*`): composed from our own card and place paintings by `tools/story/make_chapters56.py` and `make_faces.py`.
- Card backs and board rugs (`assets/art/looks/`): drawn by our own script `tools/looks/season_looks.py` from Iranian craft patterns; no outside picture. The same script draws the eight signs of the witness code (`mark_*.webp`) and the `back_witness` card back; the witness stories in `data/story/witness.json` are our own prose. The season stories in `assets/story/seasons.json` are our own prose.
- Occasion posters (`assets/art/occasion/`): composed by `tools/posters/make_posters.cjs` from the game's own card, location, tale and prologue paintings with our own motifs. The names are lettered with SIL OFL 1.1 fonts from Fontsource (https://fontsource.org): Rakkas, Kufam, Gulzar, Katibeh, El Messiri, Lemonada, Reem Kufi, Mirza, Marhey, Baloo Bhaijaan 2, Jomhuria, Changa, Harmattan, Markazi Text, Noto Nastaliq Urdu, Noto Sans Old Persian. Only pictures ship, not the fonts.
