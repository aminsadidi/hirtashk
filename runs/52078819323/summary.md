# Heavy simulation summary (run 52078819323)

## 1. Bot Elo (Greedy = 1000; 95% bootstrap CI over pair-tasks)

_no calibration records_

### Proposed values (output of `calibrate_bots.gd merge` on the full-strength records)

levels.json elo: L1=1063, L2=1082, L3=1103, L4=1171, L5=1202, L6=1217, L7=1227, L8=1248, L9=1258, L10=1283

decks.json tier_elo: {'1': -183, '2': -69, '3': 0, '4': 91, '5': 125}

## 2. Deck tiers and personalities

_no deck records_

## 3. Balance outliers (Hard vs Hard, random decks/commanders/letters)

Matches: 36000; seat-0 score 49.7%. z = (rate - baseline)/sqrt(p0(1-p0)/n); |z| >= 3.3 flagged (~Bonferroni for ~55 tests).

Cards: WR-when-played baseline = pooled 51.1% (playing cards correlates with winning); WR-in-deck baseline 50%. Top 12 by |z| (played):

| card | n played | WR played | 95% CI | z played | n deck | WR deck | z deck |
|---|---|---|---|---|---|---|---|
| elephant_rider **FLAG** | 11660 | 46.3% | 45.4-47.2 | -10.3 | 22200 | 48.2% | -5.4 |
| ariobarzan **FLAG** | 9240 | 56.2% | 55.2-57.2 | +9.8 | 22135 | 50.6% | +1.8 |
| chapar **FLAG** | 13792 | 54.6% | 53.8-55.5 | +8.3 | 22220 | 52.1% | +6.3 |
| fereydun **FLAG** | 13818 | 48.0% | 47.1-48.8 | -7.4 | 22331 | 48.6% | -4.3 |
| nader_shah **FLAG** | 12312 | 47.8% | 46.9-48.7 | -7.3 | 22175 | 49.4% | -1.9 |
| ayyar **FLAG** | 13523 | 53.6% | 52.8-54.5 | +5.9 | 22285 | 51.8% | +5.3 |
| takhti **FLAG** | 13716 | 53.6% | 52.7-54.4 | +5.7 | 22072 | 51.4% | +4.3 |
| dariush **FLAG** | 14710 | 49.1% | 48.3-49.9 | -5.0 | 22147 | 50.1% | +0.2 |
| qaem_magham **FLAG** | 13090 | 53.3% | 52.4-54.1 | +4.9 | 22066 | 51.6% | +4.9 |
| tahmineh **FLAG** | 9343 | 48.6% | 47.6-49.6 | -4.8 | 22307 | 49.0% | -3.0 |
| bibi_maryam **FLAG** | 10684 | 49.0% | 48.0-49.9 | -4.5 | 22094 | 48.2% | -5.3 |
| kaveh **FLAG** | 6445 | 48.5% | 47.2-49.7 | -4.3 | 22163 | 48.7% | -3.8 |

Cards flagged on WR-when-played: 18 of 39: elephant_rider, ariobarzan, chapar, fereydun, nader_shah, ayyar, takhti, dariush, qaem_magham, tahmineh, bibi_maryam, kaveh, persepolis_architect, topchi, bagher_khan, tangestani_rifleman, amir_kabir, anushirvan

Cards flagged on WR-in-deck: chapar (+6.3), elephant_rider (-5.4), ayyar (+5.3), bibi_maryam (-5.3), qaem_magham (+4.9), arash (-4.6), rostam (+4.5), takhti (+4.3), fereydun (-4.3), alborz_archer (+4.0), mirza_kuchak_khan (-3.8), kaveh (-3.8), parsi_archer (+3.3)

Commanders (baseline 50.0%):

| key | n | rate | 95% CI | z |
|---|---|---|---|---|
| hirtashk **FLAG** | 14247 | 52.8% | 52.0-53.6 | +6.6 |
| artemisia **FLAG** | 14263 | 48.0% | 47.2-48.9 | -4.7 |
| zal **FLAG** | 14617 | 48.3% | 47.5-49.1 | -4.2 |
| gordafarid | 14440 | 51.2% | 50.3-52.0 | +2.8 |
| pourya_vali | 14433 | 49.8% | 49.0-50.6 | -0.5 |

Letters (hirtashk only) (baseline 52.8%):

| key | n | rate | 95% CI | z |
|---|---|---|---|---|
| kaveh_letter | 3628 | 51.8% | 50.1-53.4 | -1.2 |
| (default) | 3610 | 53.8% | 52.1-55.4 | +1.2 |
| simorgh_letter | 3592 | 53.4% | 51.7-55.0 | +0.7 |
| rostam_letter | 3417 | 52.2% | 50.5-53.9 | -0.7 |

Locations (side ahead there) (baseline 66.0%):

| key | n | rate | 95% CI | z |
|---|---|---|---|---|
| tange_pars **FLAG** | 5903 | 70.2% | 69.0-71.4 | +6.8 |
| sahand **FLAG** | 5685 | 70.2% | 69.0-71.3 | +6.6 |
| zurkhaneh **FLAG** | 5985 | 62.1% | 60.8-63.3 | -6.5 |
| ivan_madain **FLAG** | 6161 | 62.1% | 60.9-63.3 | -6.5 |
| kavir_lut **FLAG** | 5912 | 69.7% | 68.6-70.9 | +6.0 |
| gahar **FLAG** | 6070 | 62.4% | 61.2-63.6 | -6.0 |
| gilan_forest **FLAG** | 6000 | 69.3% | 68.1-70.5 | +5.3 |
| damavand **FLAG** | 6033 | 63.2% | 62.0-64.4 | -4.6 |
| chahkooh | 5913 | 68.1% | 66.9-69.2 | +3.3 |
| tabriz | 6102 | 64.1% | 62.9-65.3 | -3.2 |
| narin_castle | 5966 | 64.2% | 63.0-65.4 | -3.0 |
| arg_bam | 6025 | 67.8% | 66.7-69.0 | +3.0 |
| lavan | 6152 | 64.9% | 63.7-66.1 | -1.9 |
| persian_gulf | 6073 | 66.7% | 65.5-67.9 | +1.1 |
| takht_jamshid | 6097 | 66.6% | 65.4-67.8 | +1.0 |
| bisotun | 6073 | 65.7% | 64.5-66.9 | -0.5 |
| shushtar_mills | 6228 | 65.8% | 64.6-66.9 | -0.5 |

## 4. Cloudflare load test

_no load results_


Jobs: load=skipped bots=skipped bots_cfcap=skipped balance=success merge=cancelled
Ref: sim/balance-4 @ 18b2bc853918963c2e9c010f4c06a7f0c89adb1c; seeds_per_pair=400 cf_max_sims=400 balance_matches=3000 load_phases=2,5,10,20 phase_sec=900
