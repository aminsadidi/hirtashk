# Hirtashk: art production brief for the image agent

## بخش فارسی (برای امیر)

این فایل را کامل به ایجنت تصویرساز (مثلاً muse ai یا hark) بده. خودِ ایجنت گام‌به‌گام همه‌ی تصویرها را می‌سازد و در گوگل درایو می‌گذارد.

- برای هر کارت دو لایه ساخته می‌شود: پس‌زمینه بدون آدم، و کاراکتر روی پرده‌ی سبز یکدست. بازی خودش سبز را پاک می‌کند و دو لایه را جدا تکان می‌دهد تا عمق بگیرد.
- هر کارت ۴ رده‌ی ارتقا دارد. در رده‌ی ۱ و ۲ (سطح ۱ تا ۶) کاراکتر کامل داخل قاب کارت می‌ماند. از رده‌ی ۳ (سطح ۷) سر و سلاحش از قاب بیرون می‌زند و رده‌ی ۴ (سطح ۱۰) بزرگ‌تر و نزدیک‌تر است. بیرون زدن از قاب پاداش ارتقاست.
- از هر تصویر چند طرح (variant) ساخته می‌شود. تو بهترین را انتخاب می‌کنی یا ایجنت با فهرست بازبینی انتخاب می‌کند.
- گام صفر فقط رستم است. اول همان را ببین و تأیید کن تا سبک قفل شود و بعد بقیه ساخته شوند. این کار جلوی هدر رفتن توکن را می‌گیرد.
- پیش از شروع، شرایط ابزار را ببین: باید استفاده‌ی تجاری مجاز باشد (برای مایکت).
- قالب درایو دقیق است (بخش ۲): پوشه‌ی `hirtashk-art` در درایو خودت یا به اشتراک گذاشته با تو، نام‌های انگلیسی ثابت مثل `rostam_t1_fg_v03.png`، فقط PNG با اندازه‌ی دقیق، و فایل `manifest.csv` که برای هر تصویر پرامپت، مدل و دلیل انتخاب را ثبت می‌کند. من با همین فهرست تصویرها را از درایو می‌خوانم و می‌فهمم کدام برای کجاست.
- وقتی پوشه‌ی `final` در درایو پر شد، به من بگو. من فایل‌ها را برمی‌دارم و در بازی می‌گذارم. ارتقای رده‌ها را هم در کد وصل می‌کنم.

---

## 1. Mission

You are producing all card art for **Hirtashk**, a Persian mythic-historical mobile card game (portrait phone screen, cards about 100-130 px wide in battle, up to 720 px wide in the zoom view). The game builds 3D-looking cards from **two layers per image**: a background plate and a character on chroma green. The game keys out the green, keeps tier 1 and 2 characters inside the card's arch window, and from tier 3 draws the character in front of the card frame (so head and weapon break out of the frame; breaking out is the reward for upgrading), and moves both layers separately for parallax.

Work through the phases in section 8 in order. Save every image to Google Drive exactly as section 2 says, and keep `manifest.csv` and `progress.md` up to date. Quality bar: top-tier commercial collectible card game splash art. Every image in the set must look like it belongs to the same game.

## 2. Google Drive delivery spec (exact; the importer depends on it)

The owner's developer imports the files automatically through the Google Drive API, so names, formats and the manifest must follow this section exactly. Anything that breaks a rule here is treated as missing.

### 2.1 Where

One root folder named exactly `hirtashk-art`, in the owner's Google Drive or shared with the owner's account with at least "Viewer" access. Do not put the files in a zip. Do not use Google Docs/Slides to hold images. Upload the image files themselves.

```
hirtashk-art/
  README.md                   copy of section 2 of this brief (so the folder explains itself)
  manifest.csv                one row per image file in this tree (see 2.5)
  progress.md                 phase checklist, updated at the end of every phase (see 2.6)
  _style/                     phase 0 style-lock images, named like candidates
  cards/<card_id>/            every candidate for one card
  commanders/<commander_id>/  every candidate for one commander (and hirtashk_age<n>)
  locations/<location_id>/    every candidate for one location
  final/cards/                only the chosen image for each slot, renamed to its final name
  final/commanders/
  final/locations/
```

Use the ids exactly as written in this brief (lowercase ASCII, words joined by `_`). Never Persian, spaces, capitals or extra words in folder or file names.

### 2.2 File names

Pattern for candidates (regular expression, must match the whole name):

```
cards:       ^[a-z_]+_t[1-4]_(bg|fg)_v[0-9]{2}\.png$        e.g. rostam_t1_fg_v03.png
commanders:  ^[a-z_]+(_age[1-7])?_v[0-9]{2}\.png$            e.g. zal_v01.png, hirtashk_age3_v02.png
locations:   ^[a-z_]+_v[0-9]{2}\.png$                         e.g. damavand_v02.png
```

- `t1`..`t4` = upgrade tier (section 5). `bg` = background plate, `fg` = character on green.
- `v01`, `v02`, ... = variant number, always two digits, never reused. A fixed/edited image gets a new number; write the number it was made from in `notes`.
- Every tier has both `bg` and `fg`.

Final names (copies of the chosen candidate, nothing else in `final/`):

| Tier | Background | Character |
|---|---|---|
| 1 | `final/cards/<id>_bg.png` | `final/cards/<id>_fg.png` |
| 2 | `final/cards/<id>_t2_bg.png` | `final/cards/<id>_t2_fg.png` |
| 3 | `final/cards/<id>_t3_bg.png` | `final/cards/<id>_t3_fg.png` |
| 4 | `final/cards/<id>_t4_bg.png` | `final/cards/<id>_t4_fg.png` |

Commanders: `final/commanders/<id>.png`, Hirtashk ages: `final/commanders/hirtashk_age<1-7>.png`. Locations: `final/locations/<id>.png`.

### 2.3 Image format

| Kind | Aspect | Exact pixel size | Format |
|---|---|---|---|
| card `bg`, card `fg` | 2:3 portrait | **1024x1536** (or exactly 2048x3072 if the model makes it natively) | PNG |
| commander, Hirtashk age | 1:1 | **1024x1024** | PNG |
| location | 16:9 landscape | **1920x1080** | PNG |

- PNG, 8 bits per channel, sRGB color, RGB. No transparency: the `fg` background is solid #00FF00, not alpha.
- Never JPEG, WEBP or HEIC, and never a screenshot of the image. Never resave a PNG through a lossy step.
- If the model outputs another size: upscale with a quality upscaler, then crop to the exact ratio by trimming the background, never by cutting the character, and never stretch. For `fg` the crop must keep the framing rules of section 3.
- Keep the file's own pixels free of borders, padding bars or rounded corners.

### 2.4 One image, one file

Each file holds one image: no grids, no contact sheets, no before/after pairs. If the model returns a grid of 4, split it into 4 files (`v01`..`v04`).

### 2.5 manifest.csv (exact format)

UTF-8, comma separated, first line is the header below, one row per image file anywhere in the tree (candidates and finals). Quote a field with double quotes if it contains a comma; double any quote inside it.

```
file,kind,id,tier,layer,variant,status,final_name,width,height,model,generation_id,reference_files,prompt,date,notes
```

| Column | Value |
|---|---|
| `file` | path from the root, e.g. `cards/rostam/rostam_t1_fg_v03.png` |
| `kind` | `card`, `commander`, `location` or `style` |
| `id` | card / commander / location id, e.g. `rostam` (Hirtashk ages: `hirtashk_age3`) |
| `tier` | `1`..`4` for cards, empty otherwise |
| `layer` | `bg` or `fg` for cards, empty otherwise |
| `variant` | `v03` |
| `status` | `candidate`, `final` or `rejected` |
| `final_name` | the `final/...` path if chosen, else empty |
| `width`,`height` | pixels of the saved file |
| `model` | tool and model name and version, e.g. `muse-ai / <model name>` |
| `generation_id` | the tool's seed or generation id, if it has one |
| `reference_files` | `;`-separated paths of reference images attached, else empty |
| `prompt` | the full prompt text actually used |
| `date` | `YYYY-MM-DD` |
| `notes` | why chosen or rejected (one short line), fixes applied, edited from which variant |

Example rows:

```
cards/rostam/rostam_t1_fg_v03.png,card,rostam,1,fg,v03,final,final/cards/rostam_fg.png,1024,1536,muse-ai / model-x,8812,_style/rostam_t1_fg_v02.png,"Premium collectible card game ...",2026-12-18,best silhouette; green spill fixed from v02
cards/rostam/rostam_t1_fg_v01.png,card,rostam,1,fg,v01,rejected,,1024,1536,muse-ai / model-x,8809,,"Premium collectible card game ...",2026-12-18,mace cut off at top
```

Finals in `final/` also get a row each, with `status` = `final` and `notes` = `copy of <candidate path>`.

### 2.6 progress.md

Markdown checklist, one line per phase of section 8 with done/total finals, plus a "Problems" list of slots that are weak or missing and why. Update it at the end of each phase.

## 3. Technical spec (every image)

- PNG, vertical **2:3**, exactly **1024x1536** (see 2.3).
- Cards are shown inside an arch-shaped window. The card name band covers the **bottom 25%**, the cost star sits top-right and the power shield bottom-left, so keep faces and key details in the **middle 60% of the width, from 10% to 70% of the height**.
- **Background plates (`bg`)**: no people, no animals, no figures at all. Horizon in the lower third. Bottom quarter darker and calm.
- **Characters (`fg`)**: flat pure **#00FF00** background, no cast shadow, no floor, no gradient, no green on the character at all (no green clothes, gems, glows or reflections; use teal/turquoise or olive-brown instead). Clean, sharp outline with no motion blur. Tiers 1-2: the whole character inside the image with calm green space above, head and weapon below the **top 10%**. Tier 3: head and raised weapon inside the **top 12%** (they break out of the frame). Tier 4: top 6%. Tiers 3-4 keep the **top-right corner** free (the cost badge covers it). Body cut at the waist exactly at the bottom edge. Nothing touches the left/right edges.
- Light: warm key light from the **upper right**, cool turquoise rim light from the **left**, on every image, so layers match.
- Never: text, letters, numbers, logos, watermarks, signatures, frames, borders, UI, modern objects, real flags or political symbols, gore, a living person's likeness, or another game's characters or style by name.

## 4. Style lock

Every prompt below already starts with the same style line. Do not change it. After phase 0, attach the approved `_style` images as **reference images** for every later generation (for characters: the approved tier 1 character of the same card as the identity reference for tiers 3 and 4).

```
Premium collectible card game splash art, bold stylized semi-realistic digital painting with clean confident comic inking, Persian miniature-inspired ornament, rich lapis blue, turquoise, saffron gold and crimson palette, warm key light from the upper right and cool turquoise rim light from the left, high contrast, crisp readable silhouette at small size, teen-friendly, epic, no gore.
```

## 5. Upgrade tiers (card levels 1-10)

| Tier | Card levels | Background | Character |
|---|---|---|---|
| 1 Recruit | 1-3 | base scene | base pose, **whole character inside the frame** (no break-out), head below the top 10% |
| 2 Veteran | 4-6 | same place, dramatic golden-hour/storm sky, gold embers, faint glowing tile patterns | **same pose as tier 1**; adds crimson war cape, bronze armor pieces, upgraded weapon, one trophy item |
| 3 Champion | 7-9 | night version with turquoise-gold aurora | **new, stronger pose that starts to break out of the frame**; gold-and-lapis armor, tall crest or plume, masterwork weapon with turquoise glow, a few light ribbons |
| 4 Legend | 10 | sky lit by gold/turquoise 'farr' light | **new epic signature pose that breaks out of the frame**, closer and larger; weapon charged with farr light, gold rim glow. **No wings, halo, light crown or glowing eyes** (kept for future 'ascended' upgrades and skins) |

**One person, four stages.** Every tier shows the same character: same face, beard or hair, body, signature items (for Rostam: leopard-head helmet, tiger skin, ox-headed mace) and color scheme. Never a different-looking person. Tiers 1 and 2 share the pose; tiers 3 and 4 get new, more powerful poses. The gear grows step by step: each tier keeps the previous tier's upgrades and adds more.

**Every tier must change the character visibly.** A player who levels a card up must see the difference at a glance, even on a 100 px card in the hand: the silhouette must change (cape, crest, pose), not only the colors. If a candidate looks almost the same as the tier below, reject it. **Tier 4 must not be maxed out:** keep it heroic, not godlike, so the game can add higher upgrades and cosmetic skins later. For animals and creatures (rakhsh, simorgh, elephant_rider, the horses of chapar and sasanian_rider), put the upgrades on the barding, harness, saddle, crest and feathers instead of clothes.

How to make tiers, always waist-up like tier 1 (never full body):
- Tier 2: an **image edit** of the chosen tier 1 `fg` (attach it as the input image), same pose, gear added.
- Tier 3: a new pose, with the chosen tier 1 and tier 2 `fg` attached as **identity references** (same face, body and items).
- Tier 4: a new pose, with the chosen tier 1 and tier 3 `fg` attached as identity references.
Before saving the finals of a card, place its tiers side by side and check that each one is clearly more powerful than the one before.

## 6. Variants and choosing the final

- Make **3 variants of every `fg`** and **2 variants of every `bg`** (phase 0: 4 of each), numbered `v01`, `v02`, ...
- Pick the final with this checklist, in order:
  1. Silhouette: shrink the image to 100 px wide. The character and action must still read instantly.
  2. Green: the background is pure #00FF00 everywhere, with no green on or fringing the character. If there is spill, edit it with: `Make the background pure flat #00FF00 and remove all green spill and green reflections from the character's edges. Change nothing else.`
  3. Framing: tiers 1-2 head and weapon below the top 10% and away from the top corners; tier 3 head and weapon in the top 12%, tier 4 in the top 6%, both with the top-right corner clear; waist cut at the bottom edge; no side contact.
  4. Hands and anatomy: correct fingers, weapon held properly, no extra limbs.
  5. No text-like marks, no watermark, no symbols.
  6. Consistency with the style references and with the same card's other tiers.
- Copy the winner to `final/...` with its final name and mark it `final` in the manifest. If no variant passes, generate 2 more; after 3 rounds, keep the best and note the problem in `notes`.

## 7. Prompt rules

- Use each prompt below **as is**, one prompt per image. Do not merge the background and the character into one image.
- For tiers 2, 3 and 4 of a character, attach the chosen lower-tier `fg` images as section 5 says (tier 2 = edit of tier 1; tiers 3 and 4 = new pose with identity references).
- If the model refuses a historical figure, keep the description but drop the name (for example "a 19th-century Persian reform chancellor in a Qajar coat and tall hat") and note it.

## 8. Phases (do them in this order)

0. **Style lock (stop here for approval).** Make `rostam` tier 1 `bg` and `fg`, 4 variants each, into `_style/` and `cards/rostam/`. If your platform lets you wait for a human, stop and wait for the owner to approve one of each. If it cannot wait, pick the best by section 6 and continue.
1. **Tier 1 for all 39 cards**, in the order of section 9 (legendary first).
2. **Tier 4 for the 8 legendary cards** (the most visible break-out art).
3. **Commanders and Hirtashk age stages** (section 10).
4. **Tier 4 for the other 31 cards.**
5. **Tier 3 for all cards**, then **tier 2 (bg and fg)** for all cards.
6. **Locations** (section 11).

After each phase, make sure every slot of the phase has a file in `final/` and the manifest is up to date.

Image count for the full job: 39 cards x 20 images (each tier: 2 bg + 3 fg) = 780, plus 36 for commanders and 18 for locations, about **834 images**. If the budget runs out, stop at the end of a phase, not in the middle.

## 9. Cards

Each card has three fields: **CHARACTER**, **SCENE** and **ACTION**. Build every prompt for a card by pasting its fields into these 8 templates, word for word. (A second file, `hirtashk-art-all-prompts.md`, has every prompt already filled in, if you prefer copy-paste.)


**Template t1_bg** → candidates `{id}_t1_bg_v01.png`, `_v02`, ..., final `{id}_bg.png`
```
Premium collectible card game splash art, bold stylized semi-realistic digital painting with clean confident comic inking, Persian miniature-inspired ornament, rich lapis blue, turquoise, saffron gold and crimson palette, warm key light from the upper right and cool turquoise rim light from the left, high contrast, crisp readable silhouette at small size, teen-friendly, epic, no gore. Background plate only, NO people, NO animals, NO characters, NO figures. Vertical 2:3 portrait (1024x1536). Horizon in the lower third; strongest light and detail in the upper two-thirds; the bottom quarter darker and calm. Soft depth haze between near, middle and far layers. Scene: {SCENE}. No text, no letters, no numbers, no logo, no watermark, no signature, no card frame, no border, no UI, no modern objects, no flags or political symbols.
```

**Template t1_fg** → candidates `{id}_t1_fg_v01.png`, `_v02`, ..., final `{id}_fg.png`
```
Premium collectible card game splash art, bold stylized semi-realistic digital painting with clean confident comic inking, Persian miniature-inspired ornament, rich lapis blue, turquoise, saffron gold and crimson palette, warm key light from the upper right and cool turquoise rim light from the left, high contrast, crisp readable silhouette at small size, teen-friendly, epic, no gore. Single character cutout. Waist-up, three-quarter view, leaning toward the viewer, energetic diagonal pose. The whole character stays inside the image with calm green space above: the top of the head and any raised weapon, crown or wings stay below the top 10% of the image and away from the top corners; the body is cut at the waist exactly at the bottom edge; nothing touches the left or right edges. Character: {CHARACTER}. Background: perfectly flat solid pure chroma green #00FF00 filling everything behind the character, no shadow on the background, no floor, no gradient, no green anywhere on the character (no green clothes, gems, glow or reflections), clean sharp edges, no motion blur on the outline. Vertical 2:3 portrait (1024x1536). No text, no letters, no numbers, no logo, no watermark, no signature, no card frame, no border, no UI, no modern objects, no flags or political symbols.
```

**Template t2_bg** → candidates `{id}_t2_bg_v01.png`, `_v02`, ..., final `{id}_t2_bg.png`
```
Premium collectible card game splash art, bold stylized semi-realistic digital painting with clean confident comic inking, Persian miniature-inspired ornament, rich lapis blue, turquoise, saffron gold and crimson palette, warm key light from the upper right and cool turquoise rim light from the left, high contrast, crisp readable silhouette at small size, teen-friendly, epic, no gore. Background plate only, NO people, NO animals, NO characters, NO figures. Vertical 2:3 portrait (1024x1536). Horizon in the lower third; strongest light and detail in the upper two-thirds; the bottom quarter darker and calm. Soft depth haze between near, middle and far layers. Scene: {SCENE}. Upgraded version of the same place: dramatic golden-hour or storm sky, deeper perspective, floating gold embers, faint Persian tile and girih patterns glowing in the clouds, richer detail. No text, no letters, no numbers, no logo, no watermark, no signature, no card frame, no border, no UI, no modern objects, no flags or political symbols.
```

**Template t2_fg** → candidates `{id}_t2_fg_v01.png`, `_v02`, ..., final `{id}_t2_fg.png (edit of the final tier 1 fg)`
```
Premium collectible card game splash art, bold stylized semi-realistic digital painting with clean confident comic inking, Persian miniature-inspired ornament, rich lapis blue, turquoise, saffron gold and crimson palette, warm key light from the upper right and cool turquoise rim light from the left, high contrast, crisp readable silhouette at small size, teen-friendly, epic, no gore. Single character cutout. Waist-up, three-quarter view, leaning toward the viewer, energetic diagonal pose. The whole character stays inside the image with calm green space above: the top of the head and any raised weapon, crown or wings stay below the top 10% of the image and away from the top corners; the body is cut at the waist exactly at the bottom edge; nothing touches the left or right edges. Character: {CHARACTER}. TIER 2 VETERAN UPGRADE of the character in the reference image: same person, same face, same pose and framing, but clearly better equipped. Required visible changes: (1) a long war cape in deep crimson with a gold-embroidered border flowing behind the shoulders, changing the silhouette; (2) polished bronze shoulder guards and bracers replacing plain ones; (3) the main weapon or held item upgraded with gold inlay and a crimson cloth tassel; (4) one trophy item added on the body (a gold medallion on the chest or a feather on the helmet). No glow yet. The change must be obvious even as a 100-pixel thumbnail. Background: perfectly flat solid pure chroma green #00FF00 filling everything behind the character, no shadow on the background, no floor, no gradient, no green anywhere on the character (no green clothes, gems, glow or reflections), clean sharp edges, no motion blur on the outline. Vertical 2:3 portrait (1024x1536). No text, no letters, no numbers, no logo, no watermark, no signature, no card frame, no border, no UI, no modern objects, no flags or political symbols.
```

**Template t3_bg** → candidates `{id}_t3_bg_v01.png`, `_v02`, ..., final `{id}_t3_bg.png`
```
Premium collectible card game splash art, bold stylized semi-realistic digital painting with clean confident comic inking, Persian miniature-inspired ornament, rich lapis blue, turquoise, saffron gold and crimson palette, warm key light from the upper right and cool turquoise rim light from the left, high contrast, crisp readable silhouette at small size, teen-friendly, epic, no gore. Background plate only, NO people, NO animals, NO characters, NO figures. Vertical 2:3 portrait (1024x1536). Horizon in the lower third; strongest light and detail in the upper two-thirds; the bottom quarter darker and calm. Soft depth haze between near, middle and far layers. Scene: {SCENE}. Night version of the same place: deep lapis night sky with a turquoise and gold aurora of light ribbons, glowing windows or fires, stars, magical atmosphere. No text, no letters, no numbers, no logo, no watermark, no signature, no card frame, no border, no UI, no modern objects, no flags or political symbols.
```

**Template t3_fg** → candidates `{id}_t3_fg_v01.png`, `_v02`, ..., final `{id}_t3_fg.png (identity refs: final tier 1 and tier 2 fg)`
```
Premium collectible card game splash art, bold stylized semi-realistic digital painting with clean confident comic inking, Persian miniature-inspired ornament, rich lapis blue, turquoise, saffron gold and crimson palette, warm key light from the upper right and cool turquoise rim light from the left, high contrast, crisp readable silhouette at small size, teen-friendly, epic, no gore. Single character cutout. Waist-up, three-quarter view, leaning toward the viewer, energetic diagonal pose. The top of the head and any raised weapon, crown or wings sit inside the top 12% of the image; the body is cut at the waist exactly at the bottom edge; nothing touches the left or right edges. Keep the top-right corner (the top 20% of the right quarter) free of the head and weapon, because the game's cost badge covers it; let the action rise toward the top center or the top-left. Character: {CHARACTER}. TIER 3 CHAMPION of the character in the reference image: the SAME person (same face, beard, body, tiger-skin and color scheme as the reference), in a NEW, stronger heroic pose (attacking or charging, more dynamic than the reference), same waist-up framing. Keep every tier 2 upgrade (cape, bronze pieces, trophy) and add: (1) gold-and-lapis ornate armor with Persian tile patterns (no letters); (2) a taller headpiece: gold helmet crest or plume that raises the silhouette; (3) the main weapon or held item becomes a masterwork with a turquoise gem and a soft turquoise glow; (4) a few thin turquoise 'farr' light ribbons around one arm. The step up from tier 2 must be obvious even as a 100-pixel thumbnail. Background: perfectly flat solid pure chroma green #00FF00 filling everything behind the character, no shadow on the background, no floor, no gradient, no green anywhere on the character (no green clothes, gems, glow or reflections), clean sharp edges, no motion blur on the outline. Vertical 2:3 portrait (1024x1536). No text, no letters, no numbers, no logo, no watermark, no signature, no card frame, no border, no UI, no modern objects, no flags or political symbols.
```

**Template t4_bg** → candidates `{id}_t4_bg_v01.png`, `_v02`, ..., final `{id}_t4_bg.png`
```
Premium collectible card game splash art, bold stylized semi-realistic digital painting with clean confident comic inking, Persian miniature-inspired ornament, rich lapis blue, turquoise, saffron gold and crimson palette, warm key light from the upper right and cool turquoise rim light from the left, high contrast, crisp readable silhouette at small size, teen-friendly, epic, no gore. Background plate only, NO people, NO animals, NO characters, NO figures. Vertical 2:3 portrait (1024x1536). Horizon in the lower third; strongest light and detail in the upper two-thirds; the bottom quarter darker and calm. Soft depth haze between near, middle and far layers. Scene: {SCENE}. Legendary version of the same place: a dramatic sky lit by swirling gold and turquoise 'farr' light, a faint Persian sun-and-star pattern in the clouds, floating light particles, epic scale but not overwhelming. No text, no letters, no numbers, no logo, no watermark, no signature, no card frame, no border, no UI, no modern objects, no flags or political symbols.
```

**Template t4_fg** → candidates `{id}_t4_fg_v01.png`, `_v02`, ..., final `{id}_t4_fg.png (identity refs: final tier 1 and tier 3 fg)`
```
Premium collectible card game splash art, bold stylized semi-realistic digital painting with clean confident comic inking, Persian miniature-inspired ornament, rich lapis blue, turquoise, saffron gold and crimson palette, warm key light from the upper right and cool turquoise rim light from the left, high contrast, crisp readable silhouette at small size, teen-friendly, epic, no gore. Single character cutout, hero shot for the maximum upgrade. The character is larger and closer than usual and fills about 90% of the image height. The head and the action element reach into the top 6% of the image; one arm, weapon, wing or cloth may reach to within 3% of the left or right edge but never touches it; the body is cut at the waist or chest exactly at the bottom edge. Strong foreshortening toward the viewer. Nothing is cropped: the whole head and action element stay inside the image (the game itself makes them break out of the card frame). Keep the top-right corner (the top 20% of the right quarter) free of the head and weapon, because the game's cost badge covers it; let the action rise toward the top center or the top-left. Character: {CHARACTER}. Pose: {ACTION}. TIER 4 LEGEND of the character in the reference image: the SAME person (same face, beard, body and color scheme), in a NEW epic signature pose, closer to the viewer and larger in the frame. Keep the tier 3 gear and add, with restraint: (1) gold-white armor accents with a few glowing turquoise lines; (2) the main weapon or held item charged with gold-turquoise 'farr' light (bright, but not a full fire storm); (3) a soft gold rim glow and some sparks around the action. Do NOT add wings, halos, crowns of light, glowing eyes or a full-body aura: those are kept for later 'ascended' upgrades and cosmetic skins, so tier 4 must leave room to grow. It should feel like the peak of a great hero, not a god. Background: perfectly flat solid pure chroma green #00FF00 filling everything behind the character, no shadow on the background, no floor, no gradient, no green anywhere on the character (no green clothes, gems, glow or reflections), clean sharp edges, no motion blur on the outline. Vertical 2:3 portrait (1024x1536). No text, no letters, no numbers, no logo, no watermark, no signature, no card frame, no border, no UI, no modern objects, no flags or political symbols.
```

### Card list (in production order)

#### `rostam`: رستم (legendary, myth)
- **CHARACTER:** Rostam, legendary Persian champion: huge bearded warrior with fierce but kind eyes, leopard-head helmet, tiger-skin cloak (babr-e bayan) over scaled armor, ox-headed mace
- **SCENE:** snowy Alborz peaks at sunrise behind a ruined stone watchtower, gold embers drifting, tattered plain banners
- **ACTION:** swinging the ox-headed mace down toward the viewer from above his head, the mace head and his helmet reaching the very top of the image, tiger-skin cloak flaring sideways

#### `arash`: آرش کمانگیر (legendary, myth)
- **CHARACTER:** Arash the archer: young lean hero in simple Parthian clothes, giant bow, determined face
- **SCENE:** endless mountain ridges at sunrise seen from a high peak, a streak of light across the sky toward the east
- **ACTION:** drawing the giant glowing bow straight up, the arrow tip and bow limb reaching the very top of the image, light trails

#### `simorgh`: سیمرغ (legendary, myth)
- **CHARACTER:** The Simorgh, majestic giant mythical bird with a peacock-like crest, turquoise, gold and crimson feathers, wise glowing golden eyes
- **SCENE:** the sacred Alborz summit above a sea of clouds at dawn, a giant ancient tree with glowing turquoise leaves, light rays
- **ACTION:** wings spread wide upward and outward, wing tips and crest reaching close to the top and both side edges, healing light sparks

#### `kourosh`: کوروش (legendary, kings)
- **CHARACTER:** Cyrus the Great, wise and calm Achaemenid king, simple crown, plain noble robe, open hand holding a glowing clay cylinder
- **SCENE:** Pasargadae palace columns and gardens at golden hour, long shadows
- **ACTION:** lifting the glowing clay cylinder high in an open palm, its light and his crown reaching the very top of the image

#### `dariush`: داریوش (legendary, kings)
- **CHARACTER:** Darius the Great: tall crenellated crown, royal purple and gold robes, commanding stance, staff in hand
- **SCENE:** the Apadana staircase of Persepolis with lion-and-bull reliefs glowing gold at sunset
- **ACTION:** pointing the royal staff forward at the viewer, crown and staff top reaching the very top of the image, robe sweeping sideways

#### `nader_shah`: نادرشاه (legendary, kings)
- **CHARACTER:** Nader Shah, fierce conqueror with a tall four-cornered feathered cap, curved sword, battle cloak
- **SCENE:** a mountain road lined with army banners and campfires, storm sky
- **ACTION:** raising the curved sword above his head in a battle cry, sword and cap reaching the very top of the image

#### `amir_kabir`: امیرکبیر (legendary, modern)
- **CHARACTER:** Amir Kabir, reformer chancellor in a 19th-century Qajar coat and tall hat, holding a book, determined
- **SCENE:** the Dar ul-Funun school courtyard with tiled arches, morning light
- **ACTION:** lifting an open glowing book forward, pages reaching the very top of the image

#### `mirza_kuchak_khan`: میرزا کوچک‌خان (legendary, modern)
- **CHARACTER:** Mirza Kuchak Khan, leader of the Jangal movement: long hair and full beard, simple cap, rifle, calm resolve
- **SCENE:** misty Hyrcanian forest of Gilan with rain, moss and light rays
- **ACTION:** stepping forward with the rifle held across the body, cap and rifle barrel reaching the very top of the image, mist swirling

#### `rakhsh`: رخش (epic, myth)
- **CHARACTER:** Rakhsh, Rostam's legendary rose-red stallion, fiery mane, light armored barding with gold studs, intelligent eyes
- **SCENE:** a wide golden steppe under a storm sky, lightning far away, wind in tall grass
- **ACTION:** rearing up on hind legs toward the viewer, front hooves and blazing mane reaching the very top of the image, sparks from the hooves

#### `sohrab`: سهراب (epic, myth)
- **CHARACTER:** Sohrab, young fearless warrior and son of Rostam: bright polished armor, wind-swept dark hair, proud yet tragic look, sword
- **SCENE:** a Turanian army camp on a hill at dusk, tents and distant campfires, red sky
- **ACTION:** lunging forward with the sword thrust straight at the viewer, blade tip and hair reaching the top-left corner area of the image

#### `tahmineh`: تهمینه (epic, myth)
- **CHARACTER:** Tahmineh, princess of Samangan: noble young woman in royal Persian robes, jeweled crown, holding Rostam's onyx armband (mohreh) that glows softly
- **SCENE:** a moonlit palace balcony in Samangan with carved arches, hanging lamps and a starry sky
- **ACTION:** raising the glowing armband high above her head, its light and her veil reaching the very top of the image

#### `esfandiyar`: اسفندیار (epic, myth)
- **CHARACTER:** Esfandiyar, invulnerable prince glowing with holy light: bronze armor, spear, golden aura, calm confidence
- **SCENE:** a sacred fire temple courtyard at dawn, golden light pillars, white smoke
- **ACTION:** holding the spear vertically overhead in both hands like a lightning rod, the spear and golden aura reaching the very top of the image

#### `fereydun`: فریدون (epic, myth)
- **CHARACTER:** Fereydun, the righteous king: young crowned hero holding a cow-headed mace (gorz-e gavsar) high
- **SCENE:** the dark mountain prison of Damavand with broken chains glowing on the rocks, storm clouds parting
- **ACTION:** raising the cow-headed mace overhead in triumph, mace and crown reaching the very top of the image, broken chain links flying sideways

#### `kaveh`: کاوه‌ی آهنگر (epic, myth)
- **CHARACTER:** Kaveh the blacksmith: muscular smith with soot on his arms, leather apron tied to a spear as a banner (derafsh), hammer in the other hand
- **SCENE:** a blacksmith quarter at night, forge glow, anvils and sparks, many torches glowing in the far streets
- **ACTION:** thrusting the leather-apron banner on the spear up and forward, the banner reaching the very top of the image, sparks flying

#### `ariobarzan`: آریوبرزن (epic, kings)
- **CHARACTER:** Ariobarzanes, Persian commander making a heroic last stand: spear and round shield, battered armor, unbroken will
- **SCENE:** the narrow Persian Gates mountain pass with steep cliffs, falling rocks and storm light
- **ACTION:** raising the shield and spear overhead in a defiant roar, spear tip reaching the very top of the image

#### `shapur`: شاپور (epic, kings)
- **CHARACTER:** Shapur, Sasanian king with a winged korymbos crown, sword at his side, victorious pose
- **SCENE:** the Naqsh-e Rostam rock reliefs glowing at dusk, royal banners
- **ACTION:** raising his sword high in victory, the winged crown and sword reaching the very top of the image

#### `anushirvan`: انوشیروان (epic, kings)
- **CHARACTER:** Anushirvan the Just: kind king with a crescent crown, glowing scales of justice in his hand
- **SCENE:** a palace gate with the great bell-chain of justice and the arch of Ctesiphon at golden hour
- **ACTION:** holding the glowing scales of justice high, scales and crown reaching the very top of the image

#### `yaqub_leys`: یعقوب لیث (epic, kings)
- **CHARACTER:** Yaqub Leys, coppersmith who became a commander: simple armor, hammer and sword, rugged face
- **SCENE:** a desert fort of Sistan at sunset, wind and dust
- **ACTION:** swinging the hammer overhead with sparks, hammer head reaching the very top of the image

#### `shah_abbas`: شاه‌عباس (epic, kings)
- **CHARACTER:** Shah Abbas, Safavid king in a red turban with plumes, rich brocade robe, confident gaze
- **SCENE:** Naqsh-e Jahan square with turquoise domes and minarets at sunset
- **ACTION:** opening one arm wide toward the viewer, turban plumes reaching the very top of the image

#### `qaem_magham`: قائم‌مقام فراهانی (epic, modern)
- **CHARACTER:** Qaem-Magham Farahani, Qajar statesman and poet with a quill pen, thoughtful
- **SCENE:** a scholar's room with tall windows, ink pots and swirling Persian calligraphy shapes made of light (no readable letters)
- **ACTION:** sweeping the quill in a big arc, a ribbon of light calligraphy (no readable letters) reaching the very top of the image

#### `sattar_khan`: ستارخان (epic, modern)
- **CHARACTER:** Sattar Khan, national hero of the Constitutional Revolution: thick mustache, bandoliers across the chest, rifle
- **SCENE:** Tabriz rooftops and bazaar domes under a dramatic sky
- **ACTION:** holding the rifle raised high in one hand, rifle and cap reaching the very top of the image

#### `bagher_khan`: باقرخان (epic, modern)
- **CHARACTER:** Bagher Khan, comrade of Sattar Khan: sturdy fighter with a rifle and cartridge belts, warm grin
- **SCENE:** the arches of the Tabriz bazaar, sun rays through dust
- **ACTION:** swinging the rifle forward on his shoulder, barrel reaching the very top of the image

#### `raisali_delvari`: رئیسعلی دلواری (epic, modern)
- **CHARACTER:** Raisali Delvari, southern freedom fighter: scarf around the head, rifle, sun-tanned brave face
- **SCENE:** the Bushehr coast with palm trees, old houses and bright sea
- **ACTION:** raising the rifle high toward the sky, rifle and scarf tail reaching the very top of the image

#### `bibi_maryam`: بی‌بی مریم بختیاری (epic, modern)
- **CHARACTER:** Bibi Maryam Bakhtiari, brave tribal noblewoman in colorful Bakhtiari dress and headscarf, rifle on her shoulder
- **SCENE:** the Zagros mountains with a tribal black tent camp, golden light
- **ACTION:** raising the rifle overhead with one hand, rifle and headscarf reaching the very top of the image

#### `takhti`: غلامرضا تختی (epic, modern)
- **CHARACTER:** Gholamreza Takhti, legendary wrestler and champion of chivalry: kind strong face, wrestling singlet, humble posture
- **SCENE:** a traditional wrestling arena with warm golden spotlights, an empty mat and rows of empty seats
- **ACTION:** lifting both arms in a humble victory greeting, hands reaching the very top of the image, golden glow

#### `divband`: دیوبند (rare, myth)
- **CHARACTER:** Div-binder hero: fierce warrior holding glowing enchanted chains, confident smile
- **SCENE:** a misty mountain gorge with huge broken stone shackles and glowing magic chains hanging from the cliffs
- **ACTION:** whipping a glowing chain in a big arc over his head, the chain loop reaching the very top of the image

#### `persepolis_architect`: معمار تخت جمشید (rare, kings)
- **CHARACTER:** architect of Persepolis: wise craftsman in a simple robe holding glowing plan scrolls and a measuring rod
- **SCENE:** giant stone columns being raised with wooden scaffolds and ropes, sunrise
- **ACTION:** holding the measuring rod high like a staff with a glowing plan scroll reaching the very top of the image

#### `elephant_rider`: فیل‌سوار (rare, kings)
- **CHARACTER:** armored war elephant with a rider in a decorated howdah, banners, tusks with gold caps
- **SCENE:** a dusty battlefield with fallen banners and broken chariots, late afternoon light
- **ACTION:** the elephant raising its trunk and trumpeting toward the viewer, trunk and rider's banner reaching the very top of the image

#### `sasanian_rider`: سوار ساسانی (rare, kings)
- **CHARACTER:** Sasanian heavy cavalryman (clibanarius) in full mail and a face mask, lance, armored horse
- **SCENE:** a wide plain with Sasanian rock relief cliffs in the distance, dust clouds
- **ACTION:** charging with the lance lowered diagonally toward the viewer, lance tip and horse head reaching the top-left corner area of the image

#### `topchi`: توپچی (rare, modern)
- **CHARACTER:** Qajar-era artillery gunner with a bronze cannon, smoke and sparks, determined face
- **SCENE:** a fortress wall with cannons firing, smoke clouds
- **ACTION:** lighting the cannon fuse with a burning rod raised high, rod flame reaching the very top of the image, smoke bursting sideways

#### `alborz_archer`: کمانگیر البرز (common, myth)
- **CHARACTER:** young archer of the Alborz mountains, fur-lined cloak, bow drawn, sharp eyes
- **SCENE:** a snowy cliff ledge with pine trees and wind-blown snow, cold blue morning
- **ACTION:** aiming the bow diagonally up toward the viewer, bow tip reaching the very top of the image

#### `ayyar`: عیار (common, myth)
- **CHARACTER:** Ayyar, nimble rogue hero in dark hooded clothes with a red sash, twin daggers, playful grin
- **SCENE:** flat mud-brick rooftops of an old Persian city at night, wind catchers (badgir) and a big moon
- **ACTION:** leaping toward the viewer with both daggers forward, hood tail and one dagger reaching the very top of the image

#### `zurkhaneh_pahlavan`: پهلوان زورخانه (common, myth)
- **CHARACTER:** Pahlavan of the zurkhaneh: strong athlete in traditional embroidered tonban shorts, swinging heavy wooden meel clubs
- **SCENE:** the domed interior of a traditional zurkhaneh with a sunken octagonal pit, drum (zarb) and warm lamp light
- **ACTION:** swinging both meel clubs high over his shoulders, the clubs reaching the very top of the image

#### `javidan`: جاویدان (common, kings)
- **CHARACTER:** Immortal guard of the Achaemenid army: ornate patterned robe, tall spear with a golden apple butt, wicker shield, stern face
- **SCENE:** the Gate of All Nations of Persepolis in golden dust, rows of tall spears planted in the ground
- **ACTION:** spear thrust forward past the viewer's shoulder, spear head reaching the top-left corner area of the image, shield reaching toward the side edge

#### `parsi_archer`: کماندار پارسی (common, kings)
- **CHARACTER:** Persian archer of ancient Persepolis: patterned robe, quiver of arrows, composite bow drawn
- **SCENE:** a wide plain at dawn with a cloud of arrows rising into the sky, war drums and banners on the ground
- **ACTION:** drawing the bow straight up, arrow tip and bow limb reaching the very top of the image

#### `mashruteh_fadai`: فدایی مشروطه (common, modern)
- **CHARACTER:** young constitutionalist volunteer with a rifle and a plain cloth banner without symbols, brave and hopeful
- **SCENE:** a barricaded city alley at dawn, smoke clearing
- **ACTION:** waving the plain banner high above his head, banner cloth reaching the very top of the image

#### `jangali_fighter`: مجاهد جنگلی (common, modern)
- **CHARACTER:** Jangali forest fighter in simple clothes and cap, rifle, alert
- **SCENE:** a rain-soaked green forest path with mist
- **ACTION:** crouching and aiming the rifle diagonally upward, rifle barrel reaching the very top of the image

#### `tangestani_rifleman`: تفنگچی تنگستانی (common, modern)
- **CHARACTER:** Tangestani rifleman: southern clothes, head scarf, rifle
- **SCENE:** palm trunks on a hot southern coast, waves and haze
- **ACTION:** aiming the rifle straight at the viewer, barrel and scarf reaching the top-left corner area of the image

#### `chapar`: چاپار (common, modern)
- **CHARACTER:** Chapar, royal courier galloping at full speed on a horse, holding a message scroll
- **SCENE:** a desert caravan road with a chapar-khaneh relay station behind, dust trail
- **ACTION:** the horse leaping toward the viewer with the scroll raised, scroll and horse ears reaching the very top of the image

## 10. Commanders and Hirtashk age stages

Commanders appear in a round gold medallion and on full-screen commander pages. Make **3 variants** each, square **1:1**, **1024x1024**.


`hirtashk_vNN.png → final commanders/hirtashk.png`
```
Premium collectible card game splash art, bold stylized semi-realistic digital painting with clean confident comic inking, Persian miniature-inspired ornament, rich lapis blue, turquoise, saffron gold and crimson palette, warm key light from the upper right and cool turquoise rim light from the left, high contrast, crisp readable silhouette at small size, teen-friendly, epic, no gore. Square 1:1 bust portrait, head and shoulders centered, the face filling the middle third, regal and calm, three-quarter view, simple dark lapis-blue background with a faint gold Persian star pattern. Character: Hirtashk, the player's hero: guardian of Iranian farr, teen warrior with a turquoise scarf, light armor, holding a sealed letter, confident smile. No text, no letters, no numbers, no logo, no watermark, no signature, no card frame, no border, no UI, no modern objects, no flags or political symbols.
```

`gordafarid_vNN.png → final commanders/gordafarid.png`
```
Premium collectible card game splash art, bold stylized semi-realistic digital painting with clean confident comic inking, Persian miniature-inspired ornament, rich lapis blue, turquoise, saffron gold and crimson palette, warm key light from the upper right and cool turquoise rim light from the left, high contrast, crisp readable silhouette at small size, teen-friendly, epic, no gore. Square 1:1 bust portrait, head and shoulders centered, the face filling the middle third, regal and calm, three-quarter view, simple dark lapis-blue background with a faint gold Persian star pattern. Character: Gordafarid, warrior heroine in armor with long hair flowing from under the helmet, bow and spear, castle wall behind. No text, no letters, no numbers, no logo, no watermark, no signature, no card frame, no border, no UI, no modern objects, no flags or political symbols.
```

`zal_vNN.png → final commanders/zal.png`
```
Premium collectible card game splash art, bold stylized semi-realistic digital painting with clean confident comic inking, Persian miniature-inspired ornament, rich lapis blue, turquoise, saffron gold and crimson palette, warm key light from the upper right and cool turquoise rim light from the left, high contrast, crisp readable silhouette at small size, teen-friendly, epic, no gore. Square 1:1 bust portrait, head and shoulders centered, the face filling the middle third, regal and calm, three-quarter view, simple dark lapis-blue background with a faint gold Persian star pattern. Character: Zal, wise white-haired hero raised by the Simorgh, holding a glowing feather, a huge Simorgh wing behind him. No text, no letters, no numbers, no logo, no watermark, no signature, no card frame, no border, no UI, no modern objects, no flags or political symbols.
```

`pourya_vali_vNN.png → final commanders/pourya_vali.png`
```
Premium collectible card game splash art, bold stylized semi-realistic digital painting with clean confident comic inking, Persian miniature-inspired ornament, rich lapis blue, turquoise, saffron gold and crimson palette, warm key light from the upper right and cool turquoise rim light from the left, high contrast, crisp readable silhouette at small size, teen-friendly, epic, no gore. Square 1:1 bust portrait, head and shoulders centered, the face filling the middle third, regal and calm, three-quarter view, simple dark lapis-blue background with a faint gold Persian star pattern. Character: Pourya-ye Vali, legendary wrestler-poet, humble robe over a strong body, prayer beads, calm eyes. No text, no letters, no numbers, no logo, no watermark, no signature, no card frame, no border, no UI, no modern objects, no flags or political symbols.
```

`artemisia_vNN.png → final commanders/artemisia.png`
```
Premium collectible card game splash art, bold stylized semi-realistic digital painting with clean confident comic inking, Persian miniature-inspired ornament, rich lapis blue, turquoise, saffron gold and crimson palette, warm key light from the upper right and cool turquoise rim light from the left, high contrast, crisp readable silhouette at small size, teen-friendly, epic, no gore. Square 1:1 bust portrait, head and shoulders centered, the face filling the middle third, regal and calm, three-quarter view, simple dark lapis-blue background with a faint gold Persian star pattern. Character: Artemisia, ancient Carian naval commander, bronze armor, standing on a ship's prow, sea and sails behind. No text, no letters, no numbers, no logo, no watermark, no signature, no card frame, no border, no UI, no modern objects, no flags or political symbols.
```

Hirtashk ages through 7 stages in the story and ends as 'Hirtash'. Use the final `hirtashk.png` as the identity reference for every stage: same face shape, eyes and turquoise scarf, getting older.

`hirtashk_age1_vNN.png → final commanders/hirtashk_age1.png`
```
Premium collectible card game splash art, bold stylized semi-realistic digital painting with clean confident comic inking, Persian miniature-inspired ornament, rich lapis blue, turquoise, saffron gold and crimson palette, warm key light from the upper right and cool turquoise rim light from the left, high contrast, crisp readable silhouette at small size, teen-friendly, epic, no gore. Square 1:1 bust portrait, head and shoulders centered, the face filling the middle third, regal and calm, three-quarter view, simple dark lapis-blue background with a faint gold Persian star pattern. Character: Hirtashk, guardian of Iranian farr, same person as the reference image, now a child (about 8), turquoise scarf, armor and gear growing richer with age, holding a sealed letter. No text, no letters, no numbers, no logo, no watermark, no signature, no card frame, no border, no UI, no modern objects, no flags or political symbols.
```

`hirtashk_age2_vNN.png → final commanders/hirtashk_age2.png`
```
Premium collectible card game splash art, bold stylized semi-realistic digital painting with clean confident comic inking, Persian miniature-inspired ornament, rich lapis blue, turquoise, saffron gold and crimson palette, warm key light from the upper right and cool turquoise rim light from the left, high contrast, crisp readable silhouette at small size, teen-friendly, epic, no gore. Square 1:1 bust portrait, head and shoulders centered, the face filling the middle third, regal and calm, three-quarter view, simple dark lapis-blue background with a faint gold Persian star pattern. Character: Hirtashk, guardian of Iranian farr, same person as the reference image, now a young boy (about 12), turquoise scarf, armor and gear growing richer with age, holding a sealed letter. No text, no letters, no numbers, no logo, no watermark, no signature, no card frame, no border, no UI, no modern objects, no flags or political symbols.
```

`hirtashk_age3_vNN.png → final commanders/hirtashk_age3.png`
```
Premium collectible card game splash art, bold stylized semi-realistic digital painting with clean confident comic inking, Persian miniature-inspired ornament, rich lapis blue, turquoise, saffron gold and crimson palette, warm key light from the upper right and cool turquoise rim light from the left, high contrast, crisp readable silhouette at small size, teen-friendly, epic, no gore. Square 1:1 bust portrait, head and shoulders centered, the face filling the middle third, regal and calm, three-quarter view, simple dark lapis-blue background with a faint gold Persian star pattern. Character: Hirtashk, guardian of Iranian farr, same person as the reference image, now a teen (about 15), turquoise scarf, armor and gear growing richer with age, holding a sealed letter. No text, no letters, no numbers, no logo, no watermark, no signature, no card frame, no border, no UI, no modern objects, no flags or political symbols.
```

`hirtashk_age4_vNN.png → final commanders/hirtashk_age4.png`
```
Premium collectible card game splash art, bold stylized semi-realistic digital painting with clean confident comic inking, Persian miniature-inspired ornament, rich lapis blue, turquoise, saffron gold and crimson palette, warm key light from the upper right and cool turquoise rim light from the left, high contrast, crisp readable silhouette at small size, teen-friendly, epic, no gore. Square 1:1 bust portrait, head and shoulders centered, the face filling the middle third, regal and calm, three-quarter view, simple dark lapis-blue background with a faint gold Persian star pattern. Character: Hirtashk, guardian of Iranian farr, same person as the reference image, now a young man (about 20), turquoise scarf, armor and gear growing richer with age, holding a sealed letter. No text, no letters, no numbers, no logo, no watermark, no signature, no card frame, no border, no UI, no modern objects, no flags or political symbols.
```

`hirtashk_age5_vNN.png → final commanders/hirtashk_age5.png`
```
Premium collectible card game splash art, bold stylized semi-realistic digital painting with clean confident comic inking, Persian miniature-inspired ornament, rich lapis blue, turquoise, saffron gold and crimson palette, warm key light from the upper right and cool turquoise rim light from the left, high contrast, crisp readable silhouette at small size, teen-friendly, epic, no gore. Square 1:1 bust portrait, head and shoulders centered, the face filling the middle third, regal and calm, three-quarter view, simple dark lapis-blue background with a faint gold Persian star pattern. Character: Hirtashk, guardian of Iranian farr, same person as the reference image, now a grown warrior (about 30), turquoise scarf, armor and gear growing richer with age, holding a sealed letter. No text, no letters, no numbers, no logo, no watermark, no signature, no card frame, no border, no UI, no modern objects, no flags or political symbols.
```

`hirtashk_age6_vNN.png → final commanders/hirtashk_age6.png`
```
Premium collectible card game splash art, bold stylized semi-realistic digital painting with clean confident comic inking, Persian miniature-inspired ornament, rich lapis blue, turquoise, saffron gold and crimson palette, warm key light from the upper right and cool turquoise rim light from the left, high contrast, crisp readable silhouette at small size, teen-friendly, epic, no gore. Square 1:1 bust portrait, head and shoulders centered, the face filling the middle third, regal and calm, three-quarter view, simple dark lapis-blue background with a faint gold Persian star pattern. Character: Hirtashk, guardian of Iranian farr, same person as the reference image, now a seasoned hero (about 45, grey at temples), turquoise scarf, armor and gear growing richer with age, holding a sealed letter. No text, no letters, no numbers, no logo, no watermark, no signature, no card frame, no border, no UI, no modern objects, no flags or political symbols.
```

`hirtashk_age7_vNN.png → final commanders/hirtashk_age7.png`
```
Premium collectible card game splash art, bold stylized semi-realistic digital painting with clean confident comic inking, Persian miniature-inspired ornament, rich lapis blue, turquoise, saffron gold and crimson palette, warm key light from the upper right and cool turquoise rim light from the left, high contrast, crisp readable silhouette at small size, teen-friendly, epic, no gore. Square 1:1 bust portrait, head and shoulders centered, the face filling the middle third, regal and calm, three-quarter view, simple dark lapis-blue background with a faint gold Persian star pattern. Character: Hirtashk, guardian of Iranian farr, same person as the reference image, now a old sage-warrior 'Hirtash' (about 70, white beard, glowing turquoise eyes), turquoise scarf, armor and gear growing richer with age, holding a sealed letter. No text, no letters, no numbers, no logo, no watermark, no signature, no card frame, no border, no UI, no modern objects, no flags or political symbols.
```

## 11. Locations

Wide **16:9**, **1920x1080**, 2 variants each. These are the battlefields that cards are played on.


`damavand_vNN.png → final locations/damavand.png`
```
Epic environment concept art for a mobile card game, stylized painterly digital art, dramatic sky, volumetric light, saturated lapis blue, turquoise, saffron gold and crimson palette, Persian ornamental details, sense of scale and adventure. No people in focus. Wide 16:9 composition (1920x1080), the main landmark in the middle, the lower half simpler and darker so cards can sit on top. Scene: Mount Damavand, snow-capped volcano above clouds at sunrise. No text, no letters, no numbers, no logo, no watermark, no signature, no card frame, no border, no UI, no modern objects, no flags or political symbols.
```

`takht_jamshid_vNN.png → final locations/takht_jamshid.png`
```
Epic environment concept art for a mobile card game, stylized painterly digital art, dramatic sky, volumetric light, saturated lapis blue, turquoise, saffron gold and crimson palette, Persian ornamental details, sense of scale and adventure. No people in focus. Wide 16:9 composition (1920x1080), the main landmark in the middle, the lower half simpler and darker so cards can sit on top. Scene: Persepolis ruins at golden hour, great stairway and columns, long shadows. No text, no letters, no numbers, no logo, no watermark, no signature, no card frame, no border, no UI, no modern objects, no flags or political symbols.
```

`bisotun_vNN.png → final locations/bisotun.png`
```
Epic environment concept art for a mobile card game, stylized painterly digital art, dramatic sky, volumetric light, saturated lapis blue, turquoise, saffron gold and crimson palette, Persian ornamental details, sense of scale and adventure. No people in focus. Wide 16:9 composition (1920x1080), the main landmark in the middle, the lower half simpler and darker so cards can sit on top. Scene: Bisotun cliff with ancient rock reliefs, mountain road, dramatic clouds. No text, no letters, no numbers, no logo, no watermark, no signature, no card frame, no border, no UI, no modern objects, no flags or political symbols.
```

`arg_bam_vNN.png → final locations/arg_bam.png`
```
Epic environment concept art for a mobile card game, stylized painterly digital art, dramatic sky, volumetric light, saturated lapis blue, turquoise, saffron gold and crimson palette, Persian ornamental details, sense of scale and adventure. No people in focus. Wide 16:9 composition (1920x1080), the main landmark in the middle, the lower half simpler and darker so cards can sit on top. Scene: Arg-e Bam mud-brick citadel in the desert at sunset, warm orange light. No text, no letters, no numbers, no logo, no watermark, no signature, no card frame, no border, no UI, no modern objects, no flags or political symbols.
```

`kavir_lut_vNN.png → final locations/kavir_lut.png`
```
Epic environment concept art for a mobile card game, stylized painterly digital art, dramatic sky, volumetric light, saturated lapis blue, turquoise, saffron gold and crimson palette, Persian ornamental details, sense of scale and adventure. No people in focus. Wide 16:9 composition (1920x1080), the main landmark in the middle, the lower half simpler and darker so cards can sit on top. Scene: Lut desert, giant wind-carved kaluts, starry sky and heat haze. No text, no letters, no numbers, no logo, no watermark, no signature, no card frame, no border, no UI, no modern objects, no flags or political symbols.
```

`gilan_forest_vNN.png → final locations/gilan_forest.png`
```
Epic environment concept art for a mobile card game, stylized painterly digital art, dramatic sky, volumetric light, saturated lapis blue, turquoise, saffron gold and crimson palette, Persian ornamental details, sense of scale and adventure. No people in focus. Wide 16:9 composition (1920x1080), the main landmark in the middle, the lower half simpler and darker so cards can sit on top. Scene: Misty green Hyrcanian forest of Gilan, rain, moss and light rays. No text, no letters, no numbers, no logo, no watermark, no signature, no card frame, no border, no UI, no modern objects, no flags or political symbols.
```

`persian_gulf_vNN.png → final locations/persian_gulf.png`
```
Epic environment concept art for a mobile card game, stylized painterly digital art, dramatic sky, volumetric light, saturated lapis blue, turquoise, saffron gold and crimson palette, Persian ornamental details, sense of scale and adventure. No people in focus. Wide 16:9 composition (1920x1080), the main landmark in the middle, the lower half simpler and darker so cards can sit on top. Scene: Persian Gulf coast, turquoise water, dhow boats, palm trees, bright sun. No text, no letters, no numbers, no logo, no watermark, no signature, no card frame, no border, no UI, no modern objects, no flags or political symbols.
```

`tange_pars_vNN.png → final locations/tange_pars.png`
```
Epic environment concept art for a mobile card game, stylized painterly digital art, dramatic sky, volumetric light, saturated lapis blue, turquoise, saffron gold and crimson palette, Persian ornamental details, sense of scale and adventure. No people in focus. Wide 16:9 composition (1920x1080), the main landmark in the middle, the lower half simpler and darker so cards can sit on top. Scene: Narrow mountain pass of Pars, steep cliffs, storm light. No text, no letters, no numbers, no logo, no watermark, no signature, no card frame, no border, no UI, no modern objects, no flags or political symbols.
```

`white_div_cave_vNN.png → final locations/white_div_cave.png`
```
Epic environment concept art for a mobile card game, stylized painterly digital art, dramatic sky, volumetric light, saturated lapis blue, turquoise, saffron gold and crimson palette, Persian ornamental details, sense of scale and adventure. No people in focus. Wide 16:9 composition (1920x1080), the main landmark in the middle, the lower half simpler and darker so cards can sit on top. Scene: Dark mythic cave of the White Div, glowing eyes in the darkness, torches, bones (no gore). No text, no letters, no numbers, no logo, no watermark, no signature, no card frame, no border, no UI, no modern objects, no flags or political symbols.
```

## 12. When you finish

Post a short report: how many finals exist per phase, which slots are missing or weak, and the tool and model used, so the owner can record the license. Do not delete rejected candidates.
