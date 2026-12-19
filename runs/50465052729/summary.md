# Heavy simulation summary (run 50465052729)

## 1. Bot Elo (Greedy = 1000; 95% bootstrap CI over pair-tasks)

_no calibration records_

### Proposed values (output of `calibrate_bots.gd merge` on the full-strength records)

levels.json elo: L1=1063, L2=1082, L3=1103, L4=1171, L5=1202, L6=1217, L7=1227, L8=1248, L9=1258, L10=1283

decks.json tier_elo: {'1': -183, '2': -69, '3': 0, '4': 91, '5': 125}

## 2. Deck tiers and personalities

_no deck records_

## 3. Balance outliers (Hard vs Hard, random decks/commanders/letters)

Matches: 36000; seat-0 score 50.2%. z = (rate - baseline)/sqrt(p0(1-p0)/n); |z| >= 3.3 flagged (~Bonferroni for ~55 tests).

Cards: WR-when-played baseline = pooled 51.0% (playing cards correlates with winning); WR-in-deck baseline 50%. Top 12 by |z| (played):

| card | n played | WR played | 95% CI | z played | n deck | WR deck | z deck |
|---|---|---|---|---|---|---|---|
| bibi_maryam **FLAG** | 9248 | 46.9% | 45.9-48.0 | -7.7 | 22094 | 47.4% | -7.6 |
| chapar **FLAG** | 13654 | 54.0% | 53.1-54.8 | +7.1 | 22220 | 52.4% | +7.3 |
| ayyar **FLAG** | 13637 | 53.5% | 52.7-54.3 | +6.0 | 22285 | 52.0% | +6.0 |
| takhti **FLAG** | 14151 | 53.3% | 52.5-54.1 | +5.6 | 22072 | 51.2% | +3.4 |
| elephant_rider **FLAG** | 12367 | 48.6% | 47.7-49.5 | -5.2 | 22200 | 49.2% | -2.3 |
| nader_shah **FLAG** | 12676 | 48.8% | 47.9-49.7 | -4.8 | 22175 | 49.9% | -0.3 |
| mashruteh_fadai **FLAG** | 10312 | 48.7% | 47.7-49.7 | -4.6 | 22097 | 49.0% | -3.1 |
| bagher_khan **FLAG** | 12301 | 52.9% | 52.0-53.8 | +4.4 | 22182 | 51.3% | +3.9 |
| alborz_archer **FLAG** | 14149 | 52.8% | 51.9-53.6 | +4.3 | 22094 | 51.7% | +4.9 |
| ariobarzan **FLAG** | 7519 | 53.3% | 52.2-54.5 | +4.1 | 22135 | 49.0% | -2.9 |
| persepolis_architect **FLAG** | 8968 | 48.8% | 47.8-49.8 | -4.1 | 22327 | 49.4% | -1.9 |
| kaveh **FLAG** | 6841 | 48.5% | 47.3-49.7 | -4.1 | 22163 | 48.7% | -3.8 |

Cards flagged on WR-when-played: 16 of 39: bibi_maryam, chapar, ayyar, takhti, elephant_rider, nader_shah, mashruteh_fadai, bagher_khan, alborz_archer, ariobarzan, persepolis_architect, kaveh, mirza_kuchak_khan, arash, rakhsh, tahmineh

Cards flagged on WR-in-deck: bibi_maryam (-7.6), chapar (+7.3), ayyar (+6.0), arash (-5.4), anushirvan (-5.4), rostam (+5.0), amir_kabir (-5.0), alborz_archer (+4.9), shah_abbas (-3.9), bagher_khan (+3.9), kaveh (-3.8), takhti (+3.4)

Commanders (baseline 50.0%):

| key | n | rate | 95% CI | z |
|---|---|---|---|---|
| hirtashk **FLAG** | 14247 | 53.6% | 52.8-54.4 | +8.6 |
| artemisia **FLAG** | 14263 | 47.4% | 46.6-48.2 | -6.1 |
| zal **FLAG** | 14617 | 48.3% | 47.5-49.1 | -4.1 |
| pourya_vali | 14433 | 50.9% | 50.1-51.7 | +2.2 |
| gordafarid | 14440 | 49.8% | 49.0-50.6 | -0.5 |

Letters (hirtashk only) (baseline 53.6%):

| key | n | rate | 95% CI | z |
|---|---|---|---|---|
| kaveh_letter | 3628 | 51.5% | 49.9-53.2 | -2.5 |
| (default) | 3610 | 55.0% | 53.3-56.6 | +1.6 |
| rostam_letter | 3417 | 54.6% | 52.9-56.2 | +1.1 |
| simorgh_letter | 3592 | 53.4% | 51.8-55.1 | -0.2 |

Locations (side ahead there) (baseline 66.0%):

| key | n | rate | 95% CI | z |
|---|---|---|---|---|
| damavand **FLAG** | 13045 | 60.9% | 60.1-61.7 | -12.2 |
| tange_pars **FLAG** | 12624 | 70.2% | 69.4-71.0 | +9.9 |
| kavir_lut **FLAG** | 12268 | 69.5% | 68.7-70.3 | +8.2 |
| gilan_forest **FLAG** | 12700 | 67.7% | 66.9-68.5 | +4.1 |
| bisotun **FLAG** | 12825 | 64.5% | 63.7-65.3 | -3.6 |
| takht_jamshid **FLAG** | 12966 | 64.6% | 63.8-65.4 | -3.4 |
| persian_gulf | 12910 | 64.9% | 64.1-65.7 | -2.5 |
| arg_bam | 12932 | 65.9% | 65.1-66.7 | -0.2 |

## 4. Cloudflare load test

_no load results_


Jobs: load=skipped bots=skipped bots_cfcap=skipped balance=success merge=cancelled
Ref: sim/balance-2 @ f5d3c8380acffeffa4e430a98895256ea1c28c4c; seeds_per_pair=400 cf_max_sims=400 balance_matches=3000 load_phases=2,5,10,20 phase_sec=900
