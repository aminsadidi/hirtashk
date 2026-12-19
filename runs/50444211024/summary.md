# Heavy simulation summary (run 50444211024)

## 1. Bot Elo (Greedy = 1000; 95% bootstrap CI over pair-tasks)

Games (full): 52800 (26400 pair-tasks); CF-capped (sim cap 400): 12000

| player | Elo full (all 12) | CI | current levels.json | Elo full (same 6-player pool) | Elo CF-capped | CI capped | delta capped-full | ms/dec full | ms/dec capped |
|---|---|---|---|---|---|---|---|---|---|
| L1 | 1087 | 1074..1099 | 1087 | - | - | - | - | 9 | - |
| L2 | 1106 | 1094..1119 | 1106 | - | - | - | - | 8 | - |
| L3 | 1130 | 1119..1143 | 1130 | - | - | - | - | 15 | - |
| L4 | 1186 | 1175..1198 | 1186 | - | - | - | - | 19 | - |
| L5 | 1209 | 1197..1218 | 1209 | - | - | - | - | 27 | - |
| L6 | 1252 | 1239..1263 | 1252 | - | - | - | - | 32 | - |
| L7 | 1269 | 1256..1279 | 1269 | 1304 | 1292 | 1274..1309 | -12 | 38 | 37 |
| L8 | 1290 | 1279..1301 | 1290 | 1315 | 1302 | 1283..1322 | -13 | 56 | 58 |
| L9 | 1290 | 1279..1301 | 1290 | 1323 | 1318 | 1301..1335 | -5 | 56 | 59 |
| L10 | 1309 | 1297..1320 | 1309 | 1337 | 1313 | 1299..1330 | -23 | 89 | 79 |
| Greedy | 1000 | 1000..1000 |  | 1000 | 1000 | 1000..1000 | -0 | 3 | 3 |
| Hard | 1173 | 1161..1185 |  | 1191 | 1186 | 1168..1203 | -5 | 18 | 21 |

### Proposed values (output of `calibrate_bots.gd merge` on the full-strength records)

levels.json elo: L1=1087, L2=1106, L3=1130, L4=1186, L5=1209, L6=1252, L7=1269, L8=1290, L9=1290, L10=1309

decks.json tier_elo: {'1': -183, '2': -69, '3': 0, '4': 91, '5': 125}

## 2. Deck tiers and personalities

Level 7 vs level 7, deck X vs random tier-3 deck (both seat orders).

| deck | tier | style | score | 95% CI | games |
|---|---|---|---|---|---|
| clunky_control | 1 | defensive_control | 37.5% | 27.7-48.5 | 80 |
| low_curve | 1 | weak_curve | 17.5% | 10.7-27.3 | 80 |
| scattered_mix | 2 | mixed_curve | 47.5% | 36.9-58.3 | 80 |
| slow_kings | 2 | late_bomb | 34.4% | 24.9-45.3 | 80 |
| starter_mixed | 3 | mixed_curve | 53.1% | 42.3-63.7 | 80 |
| kings_bond | 3 | kings_bond | 51.9% | 41.1-62.5 | 80 |
| mixed_curve | 3 | mixed_curve | 46.9% | 36.3-57.7 | 80 |
| myth_heavy | 4 | myth_heavy | 71.2% | 60.5-80.0 | 80 |
| modern_elite | 4 | modern_swarm | 60.6% | 49.7-70.6 | 80 |
| late_bomb | 4 | late_bomb | 57.5% | 46.6-67.7 | 80 |
| modern_swarm | 5 | modern_swarm | 72.5% | 61.9-81.1 | 80 |
| myth_rostam | 5 | myth_heavy | 62.5% | 51.5-72.3 | 80 |

Personalities: not measured (calibrate_bots.gd only plays the `balanced` personality).

## 3. Balance outliers (Hard vs Hard, random decks/commanders/letters)

Matches: 36000; seat-0 score 49.7%. z = (rate - baseline)/sqrt(p0(1-p0)/n); |z| >= 3.3 flagged (~Bonferroni for ~55 tests).

Cards: WR-when-played baseline = pooled 51.1% (playing cards correlates with winning); WR-in-deck baseline 50%. Top 12 by |z| (played):

| card | n played | WR played | 95% CI | z played | n deck | WR deck | z deck |
|---|---|---|---|---|---|---|---|
| dariush **FLAG** | 12823 | 45.3% | 44.5-46.2 | -13.1 | 22147 | 47.8% | -6.5 |
| arash **FLAG** | 9278 | 44.7% | 43.7-45.7 | -12.5 | 22050 | 46.9% | -9.2 |
| topchi **FLAG** | 14829 | 55.7% | 54.9-56.5 | +11.1 | 22140 | 53.3% | +9.9 |
| nader_shah **FLAG** | 12143 | 46.2% | 45.3-47.1 | -10.9 | 22175 | 48.9% | -3.4 |
| ayyar **FLAG** | 13595 | 55.3% | 54.5-56.2 | +9.8 | 22285 | 52.4% | +7.3 |
| simorgh **FLAG** | 9183 | 46.3% | 45.3-47.3 | -9.3 | 21890 | 47.2% | -8.4 |
| jangali_fighter **FLAG** | 14179 | 55.0% | 54.1-55.8 | +9.1 | 21945 | 52.5% | +7.5 |
| kaveh **FLAG** | 13355 | 54.7% | 53.8-55.5 | +8.2 | 22163 | 52.1% | +6.2 |
| sattar_khan **FLAG** | 14499 | 54.4% | 53.6-55.2 | +7.8 | 22163 | 52.2% | +6.7 |
| shapur **FLAG** | 15383 | 54.2% | 53.4-55.0 | +7.6 | 22167 | 53.1% | +9.3 |
| esfandiyar **FLAG** | 10206 | 47.5% | 46.5-48.4 | -7.4 | 21976 | 48.1% | -5.7 |
| anushirvan **FLAG** | 8134 | 47.3% | 46.2-48.4 | -6.9 | 21957 | 47.5% | -7.4 |

Cards flagged on WR-when-played: 26 of 39: dariush, arash, topchi, nader_shah, ayyar, simorgh, jangali_fighter, kaveh, sattar_khan, shapur, esfandiyar, anushirvan, rostam, ariobarzan, shah_abbas, chapar, kourosh, sohrab, takhti, bagher_khan, amir_kabir, tahmineh, bibi_maryam, parsi_archer, elephant_rider, persepolis_architect

Cards flagged on WR-in-deck: ariobarzan (-10.3), topchi (+9.9), rostam (+9.6), shapur (+9.3), arash (-9.2), simorgh (-8.4), jangali_fighter (+7.5), anushirvan (-7.4), ayyar (+7.3), sattar_khan (+6.7), dariush (-6.5), amir_kabir (-6.3), kaveh (+6.2), shah_abbas (-6.0), sohrab (+5.7), esfandiyar (-5.7), fereydun (+5.1), chapar (+5.1), takhti (+4.2), bibi_maryam (-4.0), mashruteh_fadai (-4.0), tahmineh (-3.8), persepolis_architect (-3.7), bagher_khan (+3.5), kourosh (-3.4), nader_shah (-3.4)

Commanders (baseline 50.0%):

| key | n | rate | 95% CI | z |
|---|---|---|---|---|
| hirtashk **FLAG** | 14247 | 57.7% | 56.9-58.5 | +18.4 |
| zal **FLAG** | 14617 | 44.8% | 44.0-45.6 | -12.7 |
| gordafarid **FLAG** | 14440 | 46.6% | 45.8-47.5 | -8.1 |
| pourya_vali **FLAG** | 14433 | 52.5% | 51.7-53.3 | +6.0 |
| artemisia **FLAG** | 14263 | 48.5% | 47.7-49.3 | -3.6 |

Letters (hirtashk only) (baseline 57.7%):

| key | n | rate | 95% CI | z |
|---|---|---|---|---|
| kaveh_letter **FLAG** | 3628 | 54.4% | 52.8-56.0 | -4.1 |
| simorgh_letter | 3592 | 59.1% | 57.4-60.7 | +1.6 |
| rostam_letter | 3417 | 58.9% | 57.2-60.5 | +1.4 |
| (default) | 3610 | 58.7% | 57.0-60.3 | +1.1 |

Locations (side ahead there) (baseline 66.2%):

| key | n | rate | 95% CI | z |
|---|---|---|---|---|
| damavand **FLAG** | 13094 | 61.6% | 60.8-62.4 | -11.1 |
| kavir_lut **FLAG** | 12392 | 69.8% | 69.0-70.6 | +8.5 |
| tange_pars **FLAG** | 12641 | 69.5% | 68.7-70.3 | +8.0 |
| bisotun **FLAG** | 12901 | 64.2% | 63.4-65.0 | -4.8 |
| persian_gulf | 12969 | 67.0% | 66.2-67.8 | +2.0 |
| arg_bam | 12914 | 65.5% | 64.7-66.3 | -1.6 |
| takht_jamshid | 12975 | 65.7% | 64.9-66.5 | -1.2 |
| gilan_forest | 12754 | 66.4% | 65.6-67.2 | +0.5 |

## 4. Cloudflare load test

Runners: 10 (one IP each). Stop reasons: none. Final per-runner socket caps: [50, 50, 50, 50, 50, 50, 50, 50, 50, 50]

| phase | concurrent matches (all runners) | started | completed | completion | bot matches | resumes ok/fail | peak server conns | quota errs | limit errs | other errs |
|---|---|---|---|---|---|---|---|---|---|---|
| 0 | 20 | 516 | 496 | 96.1% | 0 | 0/0 | 59 | 1 | 0 | 0 |
| 1 | 50 | 1271 | 1242 | 97.7% | 0 | 247/0 | 90 | 2 | 0 | 0 |
| 2 | 100 | 2536 | 2490 | 98.2% | 0 | 245/0 | 170 | 0 | 0 | 0 |
| 3 | 200 | 5076 | 5171 | 101.9% | 1 | 494/0 | 340 | 0 | 0 | 0 |

Latency in ms per phase, merged over runners (p50 / p95 / p99, n):

| phase | connect | hello_to_welcome | create_room_to_created | join_to_match_start | submit_to_turn | friend_lock_after_my_submit | resume_to_match_start | queue_wait_bot | bot_lock_after_turn_open | bot_submit_to_turn | health_http |
|---|---|---|---|---|---|---|---|---|---|---|---|
| 0 | 164 / 232 / 295 (n=772) | 113 / 170 / 176 (n=772) | 111 / 171 / 172 (n=256) | 111 / 168 / 179 (n=256) | 173 / 3168 / 3953 (n=3799) | 129 / 3156 / 3963 (n=4542) | - | - | - | - | 172 / 266 / 562 (n=600) |
| 1 | 152 / 222 / 248 (n=2537) | 113 / 171 / 177 (n=2537) | 118 / 171 / 179 (n=1019) | 118 / 172 / 179 (n=1019) | 174 / 3230 / 4008 (n=11258) | 127 / 3228 / 4001 (n=13489) | 110 / 172 / 174 (n=247) | - | - | - | 158 / 232 / 366 (n=590) |
| 2 | 151 / 220 / 254 (n=4550) | 110 / 170 / 176 (n=4550) | 110 / 170 / 174 (n=1767) | 111 / 172 / 180 (n=1767) | 174 / 3234 / 4033 (n=21365) | 129 / 3222 / 4002 (n=25597) | 111 / 171 / 178 (n=245) | - | - | - | 153 / 226 / 419 (n=595) |
| 3 | 149 / 217 / 252 (n=9102) | 111 / 171 / 176 (n=9102) | 110 / 171 / 176 (n=3534) | 113 / 172 / 178 (n=3534) | 174 / 3234 / 4032 (n=43448) | 130 / 3230 / 4030 (n=52214) | 110 / 171 / 177 (n=494) | 19500 / 19500 / 19500 (n=1) | 6673 / 12152 / 12152 (n=6) | 166 / 2614 / 2614 (n=5) | 152 / 222 / 303 (n=618) |

Errors and WebSocket close codes per phase (bad_actions = our simple bot played a forbidden location; harmless):

- phase 0: errors: bad_actions=550; close codes: {'1000': 742}
- phase 1: errors: bad_actions=1648; close codes: {'1000': 2231, '4000': 247}
- phase 2: errors: bad_actions=3111; close codes: {'1000': 4231, '4000': 245}
- phase 3: errors: bad_actions=6453; close codes: {'1000': 8771, '4000': 494}

Quota/limit classes seen: health:200:{"ok":true,"version":"0.1.0","connections":83,"que=1, health:200:{"ok":true,"version":"0.1.0","connections":87,"que=1, health:200:{"ok":true,"version":"0.1.0","connections":28,"que=1

**Capacity (this test, under per-IP limits, >=98% completion, no quota errors, p95 submit->turn < 2 s): no phase met the criteria**


Jobs: load=success bots=success bots_cfcap=success balance=success merge=success
Ref: sim/run-1 @ 23052db2abc8d8f650ef40d406ef8d0d1b838105; seeds_per_pair=400 cf_max_sims=400 balance_matches=3000 load_phases=2,5,10,20 phase_sec=900
