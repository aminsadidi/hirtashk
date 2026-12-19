# Heavy simulation summary (run 50455851163)

## 1. Bot Elo (Greedy = 1000; 95% bootstrap CI over pair-tasks)

_no calibration records_

### Proposed values (output of `calibrate_bots.gd merge` on the full-strength records)

levels.json elo: L1=1063, L2=1082, L3=1103, L4=1171, L5=1202, L6=1217, L7=1227, L8=1248, L9=1258, L10=1283

decks.json tier_elo: {'1': -183, '2': -69, '3': 0, '4': 91, '5': 125}

## 2. Deck tiers and personalities

_no deck records_

## 3. Balance outliers (Hard vs Hard, random decks/commanders/letters)

Matches: 36000; seat-0 score 50.1%. z = (rate - baseline)/sqrt(p0(1-p0)/n); |z| >= 3.3 flagged (~Bonferroni for ~55 tests).

Cards: WR-when-played baseline = pooled 51.2% (playing cards correlates with winning); WR-in-deck baseline 50%. Top 12 by |z| (played):

| card | n played | WR played | 95% CI | z played | n deck | WR deck | z deck |
|---|---|---|---|---|---|---|---|
| nader_shah **FLAG** | 11978 | 45.2% | 44.3-46.1 | -13.1 | 22175 | 47.9% | -6.3 |
| ayyar **FLAG** | 13729 | 56.0% | 55.2-56.8 | +11.3 | 22285 | 53.2% | +9.6 |
| dariush **FLAG** | 13857 | 46.6% | 45.8-47.5 | -10.8 | 22147 | 48.7% | -3.8 |
| sattar_khan **FLAG** | 14669 | 55.3% | 54.5-56.1 | +9.8 | 22163 | 52.6% | +7.7 |
| kaveh **FLAG** | 13401 | 55.1% | 54.3-56.0 | +9.1 | 22163 | 52.6% | +7.7 |
| shah_abbas **FLAG** | 9967 | 47.3% | 46.3-48.3 | -7.8 | 22201 | 47.1% | -8.6 |
| kourosh **FLAG** | 12956 | 47.8% | 47.0-48.7 | -7.7 | 22151 | 48.7% | -3.7 |
| takhti **FLAG** | 14235 | 53.9% | 53.1-54.7 | +6.4 | 22072 | 51.7% | +5.2 |
| chapar **FLAG** | 13712 | 53.6% | 52.8-54.5 | +5.6 | 22220 | 52.1% | +6.2 |
| bagher_khan **FLAG** | 12377 | 53.6% | 52.7-54.5 | +5.4 | 22182 | 50.9% | +2.6 |
| elephant_rider **FLAG** | 12963 | 48.9% | 48.1-49.8 | -5.2 | 22200 | 49.0% | -2.9 |
| rostam **FLAG** | 15575 | 53.1% | 52.3-53.9 | +4.7 | 22209 | 52.5% | +7.5 |

Cards flagged on WR-when-played: 20 of 39: nader_shah, ayyar, dariush, sattar_khan, kaveh, shah_abbas, kourosh, takhti, chapar, bagher_khan, elephant_rider, rostam, persepolis_architect, bibi_maryam, tahmineh, zurkhaneh_pahlavan, shapur, mirza_kuchak_khan, sohrab, amir_kabir

Cards flagged on WR-in-deck: ayyar (+9.6), shah_abbas (-8.6), sattar_khan (+7.7), kaveh (+7.7), rostam (+7.5), ariobarzan (-7.2), nader_shah (-6.3), chapar (+6.2), bibi_maryam (-6.2), amir_kabir (-5.8), takhti (+5.2), arash (-4.5), anushirvan (-4.2), mashruteh_fadai (-4.0), dariush (-3.8), kourosh (-3.7)

Commanders (baseline 50.0%):

| key | n | rate | 95% CI | z |
|---|---|---|---|---|
| zal **FLAG** | 14617 | 44.6% | 43.8-45.5 | -13.0 |
| hirtashk **FLAG** | 14247 | 54.4% | 53.5-55.2 | +10.4 |
| pourya_vali **FLAG** | 14433 | 52.2% | 51.4-53.0 | +5.2 |
| artemisia **FLAG** | 14263 | 47.9% | 47.1-48.7 | -5.0 |
| gordafarid | 14440 | 51.0% | 50.2-51.9 | +2.5 |

Letters (hirtashk only) (baseline 54.4%):

| key | n | rate | 95% CI | z |
|---|---|---|---|---|
| kaveh_letter | 3628 | 53.4% | 51.8-55.1 | -1.1 |
| simorgh_letter | 3592 | 54.9% | 53.3-56.5 | +0.7 |
| (default) | 3610 | 54.7% | 53.1-56.3 | +0.4 |
| rostam_letter | 3417 | 54.3% | 52.7-56.0 | -0.0 |

Locations (side ahead there) (baseline 66.1%):

| key | n | rate | 95% CI | z |
|---|---|---|---|---|
| damavand **FLAG** | 13063 | 61.8% | 61.0-62.7 | -10.4 |
| tange_pars **FLAG** | 12648 | 68.9% | 68.0-69.7 | +6.5 |
| kavir_lut **FLAG** | 12271 | 68.8% | 68.0-69.6 | +6.2 |
| gilan_forest **FLAG** | 12743 | 68.0% | 67.2-68.8 | +4.5 |
| bisotun **FLAG** | 12864 | 64.6% | 63.7-65.4 | -3.8 |
| takht_jamshid | 12959 | 65.2% | 64.4-66.1 | -2.2 |
| arg_bam | 12948 | 65.8% | 65.0-66.6 | -0.8 |
| persian_gulf | 12925 | 66.2% | 65.4-67.1 | +0.2 |

## 4. Cloudflare load test

_no load results_


Jobs: load=skipped bots=skipped bots_cfcap=skipped balance=success merge=cancelled
Ref: sim/balance-1 @ af78e8bfca0a3f12390f1869f901ae3db3e5e66e; seeds_per_pair=400 cf_max_sims=400 balance_matches=3000 load_phases=2,5,10,20 phase_sec=900
