# Heavy simulation summary (run 52076561857)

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
| ariobarzan **FLAG** | 9686 | 56.4% | 55.4-57.4 | +10.5 | 22135 | 50.9% | +2.6 |
| bibi_maryam **FLAG** | 8345 | 46.0% | 44.9-47.0 | -9.3 | 22094 | 47.2% | -8.4 |
| elephant_rider **FLAG** | 11764 | 47.0% | 46.1-47.9 | -8.8 | 22200 | 48.6% | -4.2 |
| nader_shah **FLAG** | 12487 | 47.5% | 46.6-48.4 | -8.0 | 22175 | 49.1% | -2.6 |
| chapar **FLAG** | 13776 | 54.3% | 53.5-55.1 | +7.6 | 22220 | 52.1% | +6.3 |
| fereydun **FLAG** | 13885 | 48.0% | 47.2-48.9 | -7.1 | 22331 | 48.7% | -3.9 |
| takhti **FLAG** | 13710 | 53.4% | 52.6-54.3 | +5.5 | 22072 | 51.5% | +4.4 |
| ayyar **FLAG** | 13512 | 53.3% | 52.5-54.2 | +5.2 | 22285 | 51.7% | +5.0 |
| qaem_magham **FLAG** | 13108 | 53.3% | 52.4-54.2 | +5.1 | 22066 | 51.8% | +5.3 |
| tahmineh **FLAG** | 9374 | 48.9% | 47.9-49.9 | -4.3 | 22307 | 49.1% | -2.7 |
| kaveh **FLAG** | 6470 | 48.4% | 47.2-49.6 | -4.3 | 22163 | 48.5% | -4.3 |
| anushirvan **FLAG** | 11709 | 53.0% | 52.1-53.9 | +4.2 | 21957 | 50.2% | +0.5 |

Cards flagged on WR-when-played: 16 of 39: ariobarzan, bibi_maryam, elephant_rider, nader_shah, chapar, fereydun, takhti, ayyar, qaem_magham, tahmineh, kaveh, anushirvan, bagher_khan, persepolis_architect, dariush, topchi

Cards flagged on WR-in-deck: bibi_maryam (-8.4), chapar (+6.3), qaem_magham (+5.3), ayyar (+5.0), rostam (+4.6), takhti (+4.4), kaveh (-4.3), elephant_rider (-4.2), arash (-4.0), fereydun (-3.9), mirza_kuchak_khan (-3.5), alborz_archer (+3.5)

Commanders (baseline 50.0%):

| key | n | rate | 95% CI | z |
|---|---|---|---|---|
| hirtashk **FLAG** | 14247 | 53.0% | 52.2-53.9 | +7.3 |
| zal **FLAG** | 14617 | 47.8% | 47.0-48.7 | -5.2 |
| artemisia **FLAG** | 14263 | 48.1% | 47.3-49.0 | -4.4 |
| gordafarid | 14440 | 51.2% | 50.4-52.0 | +3.0 |
| pourya_vali | 14433 | 49.8% | 49.0-50.6 | -0.5 |

Letters (hirtashk only) (baseline 53.0%):

| key | n | rate | 95% CI | z |
|---|---|---|---|---|
| kaveh_letter | 3628 | 51.4% | 49.8-53.0 | -2.0 |
| (default) | 3610 | 54.5% | 52.9-56.1 | +1.8 |
| simorgh_letter | 3592 | 53.7% | 52.0-55.3 | +0.8 |
| rostam_letter | 3417 | 52.6% | 50.9-54.3 | -0.5 |

Locations (side ahead there) (baseline 66.0%):

| key | n | rate | 95% CI | z |
|---|---|---|---|---|
| sahand **FLAG** | 5686 | 70.5% | 69.3-71.7 | +7.1 |
| gahar **FLAG** | 6080 | 61.9% | 60.7-63.1 | -6.7 |
| zurkhaneh **FLAG** | 5993 | 62.1% | 60.9-63.3 | -6.4 |
| tange_pars **FLAG** | 5888 | 69.8% | 68.6-70.9 | +6.1 |
| ivan_madain **FLAG** | 6156 | 62.5% | 61.2-63.7 | -5.9 |
| kavir_lut **FLAG** | 5923 | 69.5% | 68.3-70.7 | +5.7 |
| damavand **FLAG** | 6033 | 63.2% | 62.0-64.4 | -4.6 |
| gilan_forest **FLAG** | 6018 | 68.8% | 67.6-69.9 | +4.5 |
| chahkooh **FLAG** | 5918 | 68.6% | 67.4-69.8 | +4.2 |
| arg_bam **FLAG** | 6030 | 68.1% | 66.9-69.3 | +3.5 |
| tabriz | 6082 | 64.2% | 63.0-65.4 | -3.0 |
| narin_castle | 5982 | 64.3% | 63.1-65.5 | -2.8 |
| lavan | 6152 | 64.8% | 63.6-66.0 | -2.0 |
| persian_gulf | 6053 | 66.5% | 65.3-67.7 | +0.9 |
| bisotun | 6068 | 65.5% | 64.3-66.7 | -0.8 |
| takht_jamshid | 6095 | 66.4% | 65.2-67.5 | +0.6 |
| shushtar_mills | 6235 | 66.0% | 64.8-67.2 | +0.0 |

## 4. Cloudflare load test

_no load results_


Jobs: load=skipped bots=skipped bots_cfcap=skipped balance=success merge=cancelled
Ref: sim/balance-3 @ b9148746580c996b732bfed03374b6b409f0a628; seeds_per_pair=400 cf_max_sims=400 balance_matches=3000 load_phases=2,5,10,20 phase_sec=900
