# شبیه‌سازی سنگین (GitHub Actions)

ورک‌فلو `.github/workflows/heavy-sim.yml` سه چیز را هم‌زمان می‌سنجد: Elo بات‌ها (قدرت کامل و با سقف شبیه‌سازی مثل Cloudflare)،
بالانس کارت/فرمانده/نامه/سنگر، و ظرفیت سرور Cloudflare (`wss://play.botikamin.ir`). روی PR و `main` اجرا نمی‌شود.

## شروع

- **push یک شاخه دیگر آن را اجرا نمی‌کند:** پروژه خصوصی است و یک اجرای کامل چند برابر زمان رایگان ماه (۲۰۰۰ دقیقه) می‌برد. اگر لازم شد، با `workflow_dispatch` و عددهای کوچک.
- **با dispatch:** Actions ← Heavy simulation ← Run workflow؛ ورودی‌ها: `seeds_per_pair`، `cf_max_sims`، `balance_matches`،
  `load_phases`، `load_phase_sec`، `load_url`، `load_max_conns`، `skip_load`.

## مقیاس پیش‌فرض (و زمان تقریبی هر job)

| job | تعداد | کار | زمان |
|---|---|---|---|
| `bots` | ۱۶ شارد | `calibrate_bots.gd -- run 400 <shard> 16` (۴۰۰ seed برای هر جفت؛ ۱۲ بازیکن؛ + دسته‌ها) | ≈ ۶۵–۹۰ دقیقه |
| `bots_cfcap` | ۶ شارد | همان با `HZ_BOT_MAX_SIMS=400`؛ سطح ۷..۱۰ + Hard + Greedy (لنگر) | ≈ ۵۰–۷۰ دقیقه |
| `balance` | ۱۲ شارد | `balance_sim.gd -- 3000 <seed> hard` (جمعاً ۳۶٬۰۰۰ مسابقه) | ≈ ۳۰–۴۵ دقیقه |
| `load` | ۱۰ runner | `tools/loadtest/load.mjs`؛ ۴ فاز × ۱۵ دقیقه با ۲، ۵، ۱۰، ۲۰ مسابقه‌ی هم‌زمان برای هر runner (جمعاً ۲۰…۲۰۰) | ≈ ۶۵ دقیقه |
| `merge` / `aggregate` | ۱ | merge با Godot، سپس `tools/heavy_sim/summary.py` و انتشار | ≈ ۱۰ دقیقه |

حدود ۴۴ job است؛ روی حساب رایگان فقط ۲۰ job هم‌زمان اجرا می‌شود، پس کل زمان ≈ ۲٫۵–۳ ساعت.
تست بار عمداً اول فایل است تا runnerهایش زودتر گرفته شوند.

## تست بار

- پروتکل: `docs/online-protocol.md`. هر مسابقه‌ی دوستانه (`create_room`/`join_room`)، بازیکن‌های تنها در صف (بعد از ≈ ۲۰ ثانیه بات سرور)،
  و `resume` بعد از قطع عمدی سوکت در نوبت ۳. دسته‌ی شروع (starter) با فرمانده/نامه‌ی تصادفی.
- هر runner یک IP است. سقف سوکت هر runner `load_max_conns` (پیش‌فرض ۵۰) و نرخ اتصال جدید ۳ بر ثانیه است؛ اگر سرور
  `too_many_connections`/`rate_limited`/`server_full` بدهد سقف خودش پایین می‌آید. سقف هر IP در مستندات پروتکل عدد مشخصی ندارد؛
  اگر به آن خوردید `load_max_conns` را کم کنید.
- اگر خطاهای سهمیه (HTTP 429، ۱۰۱۵، ۱۱۰۱/۱۱۰۲، «exceeded») بیش از نیمِ اتصال‌های اخیر شد، آن runner مرتب متوقف می‌شود و دلیلش در `stop_reason` است.
- معیارها: p50/p95/p99 تأخیر (connect، hello→welcome، create/join، submit→turn، resume، تأخیر قفل‌شدن بات و submit→turn در بازی با بات)، خطا به تفکیک `code`،
  کدهای بسته‌شدن WebSocket، و سهمیه جدا. `bad_actions` یعنی بازیکن ساده‌ی تست سنگر ممنوع انتخاب کرده؛ بی‌اهمیت است.
- اجرای محلی کوچک: `node tools/loadtest/load.mjs --phases 3 --phase-sec 40 --think 300,800 --drain-sec 60 --out /tmp/l.json` (Node ≥ 22، بدون وابستگی).

## نتیجه کجاست

- Artifact `heavy-sim-result` (و artifactهای خام هر job).
- شاخه‌ی **`sim-results`**: `runs/<run_id>/` شامل `summary.md` (کمتر از ۳۰۰ خط)، `bot_calibration.md`، `levels.json`/`decks.json` (مقدارهای پیشنهادی elo و tier_elo)،
  `*.diff`، `balance_merged.md`، `load-*.json`، `cal_records.tar.gz`. بدون دانلود artifact: `git fetch origin sim-results && git show origin/sim-results:runs/<run_id>/summary.md`.
- مقدارهای پیشنهادی را خودکار به `data/bots` اعمال نمی‌کند؛ باید جداگانه با PR وارد شوند.
