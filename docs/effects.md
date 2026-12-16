# قالب اثر (ability) در JSON

هر کارت یک آرایه‌ی `abilities` دارد؛ هر عضو یک شیء است:

```json
{"trigger": "on_reveal", "effect": "add_power", "target": "next_card_mine_this_location", "amount": 2, "condition": {}}
```

| فیلد | الزامی | معنی |
|---|---|---|
| `trigger` | بله | `on_reveal` (یک بار هنگام رو شدن) / `ongoing` (تا وقتی روی زمین است) / `bond` (مشروط به دوره یا کارت‌های دیگر) |
| `effect` | بله | نام اثر عمومی: `add_power`, `draw`, `add_farr`, `destroy`, `move`, `cost_mod`, `extra_slot`, `prevent_power_loss`, `block_power_gain`, `revive_once`, ... |
| `target` | معمولاً | چه کسی/چه چیزی اثر می‌گیرد، مثل `self`, `player_mine`, `other_cards_mine_this_location`, `random_enemy_this_location` |
| `amount` | اختیاری | مقدار صحیح (منفی مجاز) |
| `condition` | اختیاری | شرط‌ها، مثل `{"era": "kings"}`, `{"card_in_this_location": "rostam", "side": "mine"}`, `{"only_card_mine_this_location": true}` |
| پارامترهای اضافه | اختیاری | مثل `delay_turns` — هر اثر پارامترهای خودش را دارد |

فقط اعداد صحیح؛ هیچ عدد اعشاری در داده نیست. موتور هنوز این‌ها را اجرا نمی‌کند (کار ۰۴ به بعد)؛ در کار ۰۱ فقط ساختار اعتبارسنجی می‌شود (`trigger` در سه مقدار مجاز و `effect` غیرخالی).

## سنگر و فرمانده

- سنگر: `rule` همین قالب است؛ `trigger` اختیاری و یکی از `ongoing` / `on_reveal` / `end_of_turn`. سنگر بدون قانون ویژه `{"effect": "none"}` دارد (تعداد خانه فقط در `slots` است). `slots` تعداد خانه‌ی هر طرف و `tags` مثل `coastal`.
- فرمانده: `farman` همین قالب است (بدون `trigger`، یک‌بار در هر مسابقه).

## توانایی‌های ۱۲ کارت شروع

| کارت | trigger | effect | target | amount | شرط/پارامتر |
|---|---|---|---|---|---|
| kaveh | on_reveal | add_power | next_card_mine_this_location | 2 | |
| rakhsh | bond | add_power | self | 3 | رستم خودی در همین سنگر |
| esfandiyar | ongoing | prevent_power_loss | self | | |
| rostam | ongoing | block_power_gain | enemy_cards_this_location | | |
| parsi_archer | on_reveal | add_power | random_enemy_this_location | -1 | |
| javidan | ongoing | revive_once | self | 1 | قدرت بازگشت |
| shah_abbas | on_reveal | draw | player_mine | 1 | |
| dariush | ongoing | add_power | other_cards_mine_this_location | 1 | era = kings |
| chapar | on_reveal | draw | player_mine | 1 | |
| sattar_khan | ongoing | add_power | self | 4 | تنها کارت خودی در سنگر |
| amir_kabir | on_reveal | add_farr | player_mine | 1 | delay_turns = 1 |
| topchi | on_reveal | add_power | random_enemy_adjacent_location | -2 | |

اثرهای تصادفی (`random_*`) در موتور فقط با `Pcg32` انتخاب می‌شوند.
