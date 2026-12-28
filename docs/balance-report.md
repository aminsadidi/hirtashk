# Balance report (bot self-play)

Measurement only: no card, location, commander or letter data was changed. All numbers below are first-guess content as of this branch (`task/balance`, based on `main`).

## Method

- Tool: `tools/balance_sim.gd` (CLI) on top of `tools/balance_stats.gd` (`BalanceStats`: simulation + aggregation, also used by `test/tools/balance_sim_test.gd`).
- Each match: two random legal decks of 12 distinct cards out of all 39, a random commander per side (all 5), for Hirtashk a random letter (`""`/default, `simorgh_letter`, `kaveh_letter`, `rostam_letter`), locations drawn by the engine from its default pool (8 non-story locations). Both sides play **HardBot**. Per-match seeds come from a PCG32 master seeded by the CLI seed, so a run is fully deterministic.
- Run: 6000 matches = 4 parallel shards of 1500 (seeds 20261..20264, `-- 1500 <seed> hard out.json`), merged with `-- merge r1.json ... r4.json`. Each shard took about 400 s (4 cores in parallel, ~6.7 min wall time). HardBot costs ~0.27 s/match single-threaded (5000 matches would be ~22 min on one core); GreedyBot is ~0.035 s/match (`... -- N seed greedy`), but HardBot was kept since it is the stronger bot.
- Score: win = 1, draw = 0.5, loss = 0. Win rates are score / samples. CI = Wilson 95%. Samples are per side per match (2 per match), so the two sides of a match are not independent; CIs are slightly optimistic.
- "Played" = the card was revealed at least once in the match (`card_revealed` event). "WR when played" is **confounded**: the winning side tends to play more cards, so it overstates every card. Read it relative to the ~50% average card, and prefer "WR when in deck" as the less biased signal.
- Locations: for each revealed location with a non-tied end result, the side ahead there is tracked; the table is "how often the side ahead at that location won the match". The baseline is about 65% (winning 2 of 3 locations wins), so only deviations from it mean something. A location is not a clean "decider" because the winner always owns >=2 of 3.
- Flag rule: CI of WR-when-played entirely above 58% or below 42%.

## Headline numbers (6000 matches)

- Seat 0 (player 0) win rate: 49.8%. No seat advantage.
- Reveal order: the side revealing first on turn 6 (the one leading in total power, ties random) won 68.2%. This is mostly leader-reveals-first (being ahead), not an independent advantage; no first-player edge can be separated out from this data.
- Draw rate 0.9% (55/6000). End reasons: locations 5375, total power 570, draw 55.
- Match length: always 6 turns. Bots never use rajaz or retreat, so stakes stay at base and no match ends early.
- Farman: HardBot does use it (when it gains >= 3 score), but it is a crude one-ply search.

## Flagged outliers

No card meets the strict flag rule (CI fully above 58% or below 42%). Closest:

| side | card | WR played (95% CI) | WR deck | note |
|---|---|---|---|---|
| high | ayyar | 58.5% (56.6-60.5) | 54.8% | lower bound 1.4 pts under the line |
| high | shapur | 57.5% (55.6-59.4) | 54.9% | |
| low | shah_abbas | 41.3% (38.7-43.9) | 45.8% | upper bound 43.9, 1.9 pts over the line; lowest WR deck as well |
| low | simorgh | 42.4% (39.4-45.5) | 46.9% | |
| low | persepolis_architect | 43.7% (40.9-46.6) | 46.2% | |

Likely reasons (from ability text):

- **ayyar** (cost 1, power 2, +2 if no other card here next turn): a 2-power 1-cost body is the best rate in the game and the "bonus" is usually free because you rarely re-stack a location. Plays on turn 2.7 on average.
- **shapur** (3 / 4, bounce an enemy card here): 4 power at cost 3 plus a tempo swing; the bounced card must be replayed (costs farr).
- **shah_abbas** (4 / 4, draw a card): a vanilla 4/4 for 4 with a card that is only useful when hand is empty; the draw does nothing at full hand, and the same stats exist at lower cost (shapur 3/4).
- **simorgh** (3 / 2, first destroyed card returns): 2 power for 3 farr and the only destroy effect in the pool is divband (enemy-side, 1-power targets), so its trigger almost never happens; play rate 27%.
- **persepolis_architect** (2 / 1, extra slot): 1 power for 2 farr and the extra slot only matters when a location is full (4 cards), which is rare in 6 turns; play rate 32%.

Other notable underperformers (WR deck <= 47.5%): ariobarzan (47.4%, play rate only 20%: 4 cost, 3 power, caps the enemy at 2 cards here and bots rarely benefit), arash (47.3%, 5 cost / 3 power, zeroes itself), anushirvan (46.8%, play rate 40%).

## Commanders, letters, locations

| commander | WR (95% CI) |
|---|---|
| hirtashk | 58.0% (56.0-59.9) |
| pourya_vali | 52.8% (50.9-54.8) |
| artemisia | 47.3% (45.3-49.3) |
| gordafarid | 46.7% (44.7-48.7) |
| zal | 45.1% (43.2-47.1) |

Hirtashk is clearly the strongest commander (CI excludes 50% by a wide margin and exceeds 58% at the point estimate). Its letters (Hirtashk side only): simorgh_letter 60.9% (56.9-64.7), default 59.2%, rostam_letter 57.7%, kaveh_letter 53.9% (49.8-58.0). All letters beat the average commander; the difference between letters is within noise except kaveh_letter being the weakest. Zal is the weakest commander (the bot rarely benefits from returning a card).

Locations (side ahead there wins the match; baseline ~65%): kavir_lut 72.1% (strongest, the turn 4-5 lockout makes the lead sticky), tange_pars 69.2%, gilan_forest 66.4%, arg_bam 66.0%, damavand 65.3%, persian_gulf 65.0%, takht_jamshid 64.0%, bisotun 63.5%. Only kavir_lut and tange_pars clearly deviate.

## Suggested changes (suggestions only, nothing applied)

1. shah_abbas: power 4 -> 5 (or cost 4 -> 3).
2. simorgh: power 2 -> 3.
3. persepolis_architect: power 1 -> 2.
4. ayyar: cost 1 -> 2 would be too strong a hit; prefer base power 2 -> 1 with the same +2 bonus.
5. shapur: cost 3 -> 4 (or power 4 -> 3).

Also consider (not a card change): Hirtashk's farman (+3 on one card / letters) is ~8 points above average (bot-dependent, see limits); reduce the default letter to +2 or make it cost something. Re-run this tool after any change.

## Bot limits

- HardBot never uses rajaz or retreat and does not read stake, so nothing here says anything about the stake economy or bluffing.
- Farman use is a greedy one-ply search over a few sampled opponent hands; it will undervalue commanders whose farman is positional or delayed (Zal, Artemisia, Gordafarid) and does not hold the farman for the right turn. This probably inflates Hirtashk's lead and deflates Zal/Artemisia/Gordafarid.
- The opponent model is a sampled GreedyBot; no mind-games, no turn-order exploitation (e.g. hidden-location bluffs, Kavir-e Lut timing).
- Decks are uniformly random, so synergy cards (bond/ally effects: bagher_khan with sattar_khan, jangali_fighter with mirza_kuchak_khan, mashruteh_fadai) are measured at their random-deck frequency, and their strength in built decks is underestimated.
- Counts are per side, not per independent match; CIs are somewhat optimistic. Absolute thresholds (42/58%) are crossed by no card, so even near-misses should be treated as hints.

## Full tables (sorted by WR when played)

matches=6000 seat0_rate=0.498 first_reveal_t6_rate=0.682 draw_rate=0.009 avg_turns=6.00 reasons={ "locations": 5375, "total": 570, "draw": 55 }

| card | n_deck | WR deck | n_played | WR played | 95% CI | play rate | avg turn | flag |
|---|---|---|---|---|---|---|---|---|
| ayyar | 3633 | 54.8% | 2402 | 58.5% | 56.6-60.5 | 66% | 2.71 |  |
| shapur | 3772 | 54.9% | 2625 | 57.5% | 55.6-59.4 | 70% | 3.70 |  |
| topchi | 3687 | 52.9% | 2477 | 55.9% | 53.9-57.8 | 67% | 4.39 |  |
| chapar | 3665 | 52.8% | 2220 | 55.4% | 53.3-57.5 | 61% | 2.78 |  |
| sattar_khan | 3697 | 53.4% | 2460 | 54.4% | 52.4-56.3 | 67% | 2.97 |  |
| kaveh | 3690 | 51.7% | 2280 | 54.3% | 52.2-56.3 | 62% | 2.86 |  |
| rostam | 3692 | 53.5% | 2686 | 54.2% | 52.3-56.1 | 73% | 5.97 |  |
| takhti | 3710 | 52.0% | 2386 | 53.6% | 51.6-55.6 | 64% | 3.20 |  |
| fereydun | 3719 | 52.7% | 2543 | 53.5% | 51.6-55.5 | 68% | 5.12 |  |
| jangali_fighter | 3646 | 51.7% | 2393 | 52.8% | 50.8-54.8 | 66% | 2.80 |  |
| rakhsh | 3809 | 50.9% | 2225 | 52.7% | 50.6-54.8 | 58% | 3.26 |  |
| sasanian_rider | 3620 | 50.7% | 1906 | 52.5% | 50.2-54.7 | 53% | 3.86 |  |
| bagher_khan | 3702 | 50.6% | 2067 | 52.3% | 50.2-54.5 | 56% | 3.37 |  |
| tangestani_rifleman | 3657 | 50.5% | 2120 | 52.2% | 50.1-54.3 | 58% | 3.31 |  |
| sohrab | 3660 | 50.6% | 2397 | 51.6% | 49.6-53.6 | 65% | 4.37 |  |
| elephant_rider | 3707 | 50.4% | 2184 | 51.1% | 49.0-53.1 | 59% | 5.33 |  |
| mashruteh_fadai | 3672 | 49.4% | 1809 | 50.8% | 48.5-53.1 | 49% | 3.69 |  |
| zurkhaneh_pahlavan | 3867 | 48.9% | 1983 | 50.7% | 48.5-52.9 | 51% | 3.63 |  |
| mirza_kuchak_khan | 3697 | 50.3% | 1983 | 50.7% | 48.5-52.9 | 54% | 3.90 |  |
| alborz_archer | 3629 | 50.5% | 2329 | 50.4% | 48.4-52.4 | 64% | 2.86 |  |
| divband | 3708 | 49.2% | 1988 | 50.3% | 48.1-52.5 | 54% | 3.88 |  |
| raisali_delvari | 3715 | 49.2% | 1881 | 50.2% | 47.9-52.4 | 51% | 3.95 |  |
| yaqub_leys | 3735 | 50.2% | 2066 | 50.1% | 48.0-52.3 | 55% | 4.08 |  |
| bibi_maryam | 3744 | 48.8% | 1979 | 49.5% | 47.3-51.7 | 53% | 4.60 |  |
| amir_kabir | 3637 | 48.6% | 1383 | 49.3% | 46.6-51.9 | 38% | 4.05 |  |
| qaem_magham | 3672 | 49.0% | 2099 | 49.1% | 47.0-51.3 | 57% | 2.91 |  |
| esfandiyar | 3697 | 47.8% | 1861 | 48.8% | 46.6-51.1 | 50% | 4.63 |  |
| javidan | 3618 | 48.2% | 1979 | 48.7% | 46.5-50.9 | 55% | 3.35 |  |
| tahmineh | 3692 | 48.9% | 1686 | 48.4% | 46.0-50.8 | 46% | 3.61 |  |
| parsi_archer | 3619 | 49.6% | 2270 | 48.2% | 46.2-50.3 | 63% | 2.97 |  |
| kourosh | 3710 | 49.1% | 2224 | 47.8% | 45.7-49.9 | 60% | 5.23 |  |
| anushirvan | 3743 | 46.8% | 1486 | 47.5% | 45.0-50.1 | 40% | 4.12 |  |
| dariush | 3692 | 48.3% | 2174 | 47.2% | 45.1-49.3 | 59% | 5.98 |  |
| nader_shah | 3691 | 49.7% | 2142 | 47.0% | 44.9-49.1 | 58% | 4.70 |  |
| ariobarzan | 3701 | 47.4% | 723 | 45.2% | 41.6-48.8 | 20% | 4.81 |  |
| arash | 3581 | 47.3% | 1541 | 45.0% | 42.5-47.5 | 43% | 5.30 |  |
| persepolis_architect | 3702 | 46.2% | 1185 | 43.7% | 40.9-46.6 | 32% | 3.84 |  |
| simorgh | 3699 | 46.9% | 1007 | 42.4% | 39.4-45.5 | 27% | 4.25 |  |
| shah_abbas | 3713 | 45.8% | 1329 | 41.3% | 38.7-43.9 | 36% | 4.84 |  |

| commanders | n | win rate | 95% CI |
|---|---|---|---|
| hirtashk | 2406 | 58.0% | 56.0-59.9 |
| pourya_vali | 2432 | 52.8% | 50.9-54.8 |
| artemisia | 2335 | 47.3% | 45.3-49.3 |
| gordafarid | 2390 | 46.7% | 44.7-48.7 |
| zal | 2437 | 45.1% | 43.2-47.1 |

| letters | n | win rate | 95% CI |
|---|---|---|---|
| simorgh_letter | 612 | 60.9% | 56.9-64.7 |
| (default) | 579 | 59.2% | 55.1-63.1 |
| rostam_letter | 641 | 57.7% | 53.9-61.5 |
| kaveh_letter | 574 | 53.9% | 49.8-58.0 |

| locations | n | win rate | 95% CI |
|---|---|---|---|
| kavir_lut | 2061 | 72.1% | 70.1-73.9 |
| tange_pars | 2124 | 69.2% | 67.2-71.2 |
| gilan_forest | 2181 | 66.4% | 64.4-68.4 |
| arg_bam | 2196 | 66.0% | 64.0-67.9 |
| damavand | 2151 | 65.3% | 63.2-67.3 |
| persian_gulf | 2151 | 65.0% | 63.0-67.0 |
| takht_jamshid | 2154 | 64.0% | 61.9-66.0 |
| bisotun | 2176 | 63.5% | 61.5-65.5 |

## Balance v1 (applied)

Changes: shah_abbas power 4→5, simorgh power 2→3, persepolis_architect power 1→2, ayyar power 2→1,
shapur cost 3→4. Same method (6000 HardBot matches, seeds 20261..20264).

| card | win rate when played, before | after |
|---|---|---|
| ayyar | 58.5% | 55.4% |
| shapur | 57.5% | 53.6% |
| persepolis_architect | 43.7% | 50.1% |
| shah_abbas | 41.3% | 47.4% |
| simorgh | 42.4% | 45.1% |

Every changed card moved toward 50% and none is flagged. Seat 0 wins 50.5%, draws 1.2%.
Still open: commanders (hirtashk 58.7%, zal 44.2%) — partly the bots' weak farman use; revisit after
the bots use farman better.

## Check of December 2026 (2000 GreedyBot matches, seeds 10000..13000)

No card is flagged: decks holding any single card win 46.2% to 54.0%. Commanders sit between 48.7% and 51.7%. No card, commander or location data was changed.

Story fights were measured with the starter deck and `expert2`. Khans 2 and 3 of chapter 2 were a sudden step up (44% and 37%, 90 matches each), harder than the three after them. `persepolis_architect` and `tahmineh` replaced `sattar_khan` and `shapur` there. After it: 49% and 44% (180 matches each).

Related tools: `tools/engine_fuzz.gd` (10,849 random matches, no broken rule) and `tools/save_fuzz.gd` (19,680 damaged save files, no script error and no negative money).

## Special cards made worth playing (24 December 2026, 3900 HardBot matches, seeds 40001..40003)

The rare cards were the weakest in the game: decks with them won 46% to 49%. Changes: anushirvan, amir_kabir and simorgh, ariobarzan, esfandiyar, kourosh and shah_abbas power +1, arash gives the others +4 (was +3), dariush gives the other kings +2 (was +1). No card got weaker.

| card | win rate of decks with it, before | after |
|---|---|---|
| arash | 46.1% | 49.5% |
| dariush | 46.8% | 50.2% |
| anushirvan | 47.1% | 50.4% |
| simorgh | 47.3% | 50.2% |
| shah_abbas | 47.9% | 50.4% |
| ariobarzan | 48.0% | 50.3% |
| esfandiyar | 48.0% | 49.6% |
| kourosh | 49.1% | 51.6% |
| amir_kabir | 49.2% | 50.2% |

Decks with any single card now win 47.5% to 52.7% and no card is flagged. `data/deck_strength.json`, the golden matches and the daily puzzles were rebuilt with the new values.

## Six new locations (data revision 4)

3000 greedy-bot matches (seeds 1000..4000, `tools/balance_sim.gd`), side ahead there wins the match: sahand 72.0%, chahkooh 70.8%, gahar 68.4%, lavan 65.7%, shushtar_mills 64.2%, narin_castle 60.8%. The older ones are between about 60% and 72%, so nothing stands out. A first version of narin_castle (closed on turn 6) gave 79.7% and was dropped. Seat 0 wins 50.0%.

## Same-turn discounts and slots, Bibi Maryam (data revision 5, 27 December 2026)

Rule change: `qaem_magham` and `tahmineh` now make later cards of the same turn cheaper, and the extra slot of `persepolis_architect` can be used in the turn it is played.

36,000 HardBot matches on GitHub (`sim/balance-3`, 72,000 decks, ±0.7 points per card): decks holding any single card win 47.2% to 52.1%. Highest: chapar 52.1%, qaem_magham 51.8%, ayyar 51.7%, rostam and takhti 51.5%. Lowest: bibi_maryam 47.2%, then kaveh 48.5%. No pair of cards wins more than 1.7 points above what its two cards give. Commanders: 47.8% (zal) to 54.5% (hirtashk with the default letter). Locations: 61.9% to 70.5% for the side ahead there.

About 1,600 matches between built decks (one idea each, HardBot on both sides), win rate against random decks: rostam and myth 68%, kings 65%, discounts 51%, modern 44%, expensive cards only 43%, cheap cards only 15%. The two best are even against each other (51% to 49%).

Change: bibi_maryam power 5 to 6. Nothing else was touched; small differences between cards are wanted.

Check after the change (36,000 more matches, `sim/balance-4`): bibi_maryam 48.2%, all cards 48.2% to 52.1%, commanders 48.0% to 53.8%. Nothing else changed. The later fixes of protected gains, Yaqub and farman checks touch rare positions and were not simulated again.
