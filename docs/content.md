# Starter content (from the design doc; numbers are first guesses)

## Changing data without an app update

1. Change files in `data/`, then run `godot --headless --path . -s res://tools/data_revision.gd` (raises `data/revision.json`; a test fails if forgotten).
2. In the server repo: `node scripts/sync-data.mjs <game repo>`, `npm run cf:gen`, tests, deploy.
3. The server names its revision in `welcome.content` (`rev`, `sha`, `size`). A game with an older revision shows "wait a few moments",
   downloads `GET /content` once, checks the SHA-256 and that this version can read every file, keeps it in `user://` and then queues.

Only JSON and card or location pictures (server repo folder `content_art/assets/art/...`) travel this way, never code. A pack that uses a rule this version
does not know is refused and the player is asked to update the app. A newer installed app drops an older pack.

Columns: id | name_fa | kind (hero/soldier) | rarity | era | cost | power | ability (Persian, as designed)

Rarity: common / rare (soldiers), epic / legendary (heroes). Eras: `myth` اسطوره, `kings` شاهان, `modern` معاصر.

## Cards

| id | name_fa | kind | rarity | era | cost | power | ability |
|---|---|---|---|---|---|---|---|
| kaveh | کاوه‌ی آهنگر | hero | epic | myth | 2 | 1 | ورود: کارت بعدی‌ات در این سنگر +۲ |
| tahmineh | تهمینه | hero | epic | myth | 2 | 2 | ورود: هزینه‌ی سهراب در دستت −۱ |
| rakhsh | رخش | hero | epic | myth | 2 | 3 | پیوند: کنار رستم +۳ |
| simorgh | سیمرغ | hero | legendary | myth | 3 | 4 | پایدار: اولین کارت نابودشده‌ات به دستت برمی‌گردد |
| sohrab | سهراب | hero | epic | myth | 4 | 7 | اگر رستمِ حریف در همین سنگر باشد −۴ |
| esfandiyar | اسفندیار | hero | epic | myth | 4 | 6 | پایدار: قدرتش کم نمی‌شود |
| fereydun | فریدون | hero | epic | myth | 5 | 6 | ورود: قوی‌ترین کارت حریف در این سنگر −۳ |
| arash | آرش کمانگیر | hero | legendary | myth | 4 | 3 | ورود: خودش ۰ می‌شود و هر کارت دیگرت در این سنگر +۳ |
| rostam | رستم | hero | legendary | myth | 6 | 10 | پایدار: کارت‌های حریف در این سنگر قدرت اضافه نمی‌گیرند |
| ayyar | عیار | soldier | common | myth | 1 | 1 | اگر نوبت بعد کارت دیگری اینجا نگذاری +۱ |
| alborz_archer | کمانگیر البرز | soldier | common | myth | 1 | 1 | ورود: یک کارت حریف در این سنگر −۱ |
| zurkhaneh_pahlavan | پهلوان زورخانه | soldier | common | myth | 2 | 2 | پیوند: کنار یک قهرمان اسطوره +۲ |
| divband | دیوبند | soldier | rare | myth | 3 | 4 | ورود: یک کارت ۱ قدرتی حریف در این سنگر نابود شود |
| yaqub_leys | یعقوب لیث | hero | epic | kings | 3 | 4 | ورود: اگر در این سنگر عقب باشی +۳ |
| shapur | شاپور | hero | epic | kings | 4 | 3 | ورود: یک کارت حریف در این سنگر به دستش برمی‌گردد |
| anushirvan | انوشیروان | hero | epic | kings | 3 | 4 | پایدار: قدرت کارت‌های تو در این سنگر کم نمی‌شود |
| ariobarzan | آریوبرزن | hero | epic | kings | 4 | 5 | پایدار: حریف اینجا بیشتر از ۲ کارت نمی‌گذارد |
| nader_shah | نادرشاه | hero | legendary | kings | 4 | 6 | ورود: یک کارت حریف را به سنگر دیگر ببر |
| shah_abbas | شاه‌عباس | hero | epic | kings | 4 | 6 | ورود: یک کارت بکش |
| kourosh | کوروش | hero | legendary | kings | 5 | 6 | پایدار: کارت‌های تو از هر دوره در این سنگر +۱ |
| dariush | داریوش | hero | legendary | kings | 6 | 11 | پایدار: کارت‌های دیگر شاهان در این سنگر +۱ |
| parsi_archer | کماندار پارسی | soldier | common | kings | 1 | 1 | ورود: یک کارت حریف در این سنگر −۱ |
| persepolis_architect | معمار تخت جمشید | soldier | rare | kings | 2 | 2 | ورود: این سنگر برای تو یک خانه‌ی اضافه می‌گیرد |
| javidan | جاویدان | soldier | common | kings | 2 | 3 | بار اول که نابود شود با قدرت ۱ برمی‌گردد |
| sasanian_rider | سوار ساسانی | soldier | rare | kings | 3 | 4 | ورود: به سنگری با جای خالی بیشتر برو و +۱ |
| elephant_rider | فیل‌سوار | soldier | rare | kings | 5 | 8 | - |
| qaem_magham | قائم‌مقام فراهانی | hero | epic | modern | 1 | 1 | ورود: کارت بعدی‌ات ۱ فرّ ارزان‌تر، همین نوبت هم |
| sattar_khan | ستارخان | hero | epic | modern | 2 | 2 | پایدار: اگر تنها کارت تو در این سنگر باشد +۴ |
| bagher_khan | باقرخان | hero | epic | modern | 2 | 3 | پیوند: کنار ستارخان هر دو +۲ |
| takhti | غلامرضا تختی | hero | epic | modern | 2 | 2 | ورود: ضعیف‌ترین کارت تو در هر سنگر +۱ |
| amir_kabir | امیرکبیر | hero | legendary | modern | 3 | 3 | ورود: نوبت بعد +۱ فرّ |
| mirza_kuchak_khan | میرزا کوچک‌خان | hero | legendary | modern | 3 | 4 | پایدار: در سنگر جنگل گیلان +۳ |
| raisali_delvari | رئیسعلی دلواری | hero | epic | modern | 3 | 4 | پایدار: در سنگر ساحلی +۳ |
| bibi_maryam | بی‌بی مریم بختیاری | hero | epic | modern | 4 | 5 | ورود: همه‌ی سربازهای تو در این سنگر +۱ |
| chapar | چاپار | soldier | common | modern | 1 | 1 | ورود: یک کارت بکش |
| jangali_fighter | مجاهد جنگلی | soldier | common | modern | 1 | 1 | پیوند: کنار میرزا کوچک‌خان +۲ |
| mashruteh_fadai | فدایی مشروطه | soldier | common | modern | 2 | 2 | ورود: اگر ستارخان یا باقرخانِ تو روی زمین باشد +۲ |
| tangestani_rifleman | تفنگچی تنگستانی | soldier | common | modern | 2 | 3 | پایدار: در سنگر ساحلی +۲ |
| topchi | توپچی | soldier | rare | modern | 4 | 5 | ورود: یک کارت حریف در سنگر کناری −۲ |

Starter 12 (task 01): `kaveh, rakhsh, esfandiyar, rostam, parsi_archer, javidan, shah_abbas, dariush, chapar, sattar_khan, amir_kabir, topchi`.

## Locations

| id | name_fa | tags | rule |
|---|---|---|---|
| damavand | دماوند | mountain | کارت‌های اسطوره اینجا +۲ |
| takht_jamshid | تخت جمشید | | اولین کارتی که هر طرف اینجا بگذارد +۳ |
| gilan_forest | جنگل گیلان | forest | کارت‌ها پس از گذاشته شدن جابه‌جا یا نابود نمی‌شوند |
| tange_pars | تنگه‌ی پارس | | فقط ۳ خانه برای هر طرف |
| bisotun | بیستون | | فقط کارت‌های «پایدار» دو برابر اثر می‌کنند؛ «ورود» یک بار |
| kavir_lut | کویر لوت | desert | در نوبت ۴ و ۵ اینجا کارت گذاشته نمی‌شود |
| persian_gulf | خلیج فارس | coastal | در پایان هر نوبت، کارت ۱ فرّی هر طرف +۱ |
| arg_bam | ارگ بم | | قدرت کارت‌ها اینجا کم نمی‌شود |
| chahkooh | دره‌ی چاهکوه | | قدرت کارت‌ها اینجا بالا نمی‌رود |
| lavan | ساحل لاوان | coastal | کارت‌های ۱ و ۲ فرّی اینجا +۱ |
| gahar | دریاچه‌ی گهر | | قهرمان‌ها اینجا +۱ |
| sahand | کوه سهند | | همه‌ی کارت‌ها اینجا −۱ |
| shushtar_mills | آسیاب‌های شوشتر | | پایان هر نوبت: همه‌ی کارت‌های اینجا +۱ |
| narin_castle | نارین‌قلعه‌ی میبد | desert | کارت‌های ۶ فرّی اینجا +۳ |
| white_div_cave | غار دیو سپید | cave | کارت‌های اسطوره‌ی هر دو طرف اینجا −۱ (فقط داستان: `story_only`، خوان ۷) |

"ساحلی" (coastal) in card text = any location with tag `coastal`.

## Commanders (one farman per match)

| id | name_fa | farman |
|---|---|---|
| hirtashk | هیرتاشک | from the chosen letter (default letter: `simorgh_letter` = one card +3) |
| gordafarid | گردآفرید | یک کارت حریف تا نوبت بعد رو نمی‌شود |
| pourya_vali | پوریای ولی | همه‌ی کارت‌های ۱ و ۲ فرّی‌ات +۱ |
| artemisia | آرتمیس | یک کارت خودت را بین دو سنگر جابه‌جا کن |
| zal | زال | همه‌ی کارت‌های اسطوره‌ای‌ات +۱ |
