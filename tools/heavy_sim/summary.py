#!/usr/bin/env python3
"""Builds ONE compact summary.md from the heavy-sim raw outputs (no third-party packages).

  summary.py --cal DIR --cfcap DIR --balance DIR --load DIR --levels data/bots/levels.json --decks data/bots/decks.json \
             --out summary.md [--run-id ID] [--cap 400]

DIR = folders with the raw JSON files of each job (missing/empty folders are reported, not fatal).
"""
import argparse, glob, json, math, os, random

PLAYERS = ["L1", "L2", "L3", "L4", "L5", "L6", "L7", "L8", "L9", "L10", "Greedy", "Hard"]
GREEDY = 10
Z = 1.96


def load_json_files(d, pattern="*.json"):
    out = []
    for p in sorted(glob.glob(os.path.join(d, "**", pattern), recursive=True)) if d else []:
        if p.endswith(".samples.json"):
            continue
        try:
            out.append(json.load(open(p)))
        except Exception as e:  # noqa: BLE001
            print("skip", p, e)
    return out


def wilson(score, n):
    if n == 0:
        return 0.0, 1.0
    z2 = Z * Z
    den = 1 + z2 / n
    c = (score + z2 / (2 * n)) / den
    h = Z * math.sqrt(score * (1 - score) / n + z2 / (4 * n * n)) / den
    return c - h, c + h


# ---------------- bot Elo ----------------
def fit_elo(pair_recs, players, iters=300):
    """Bradley-Terry (MM) on score fractions; anchored GreedyBot = 1000. pair_recs: [0,a,b,s1,s2,...] (permille)."""
    sc = {}
    cnt = {}
    for r in pair_recs:
        a, b = r[1], r[2]
        sa = (r[3] + r[4]) / 1000.0
        sc[(a, b)] = sc.get((a, b), 0) + sa
        sc[(b, a)] = sc.get((b, a), 0) + 2 - sa
        cnt[(a, b)] = cnt.get((a, b), 0) + 2
        cnt[(b, a)] = cnt.get((b, a), 0) + 2
    g = {p: 1.0 for p in players}
    for _ in range(iters):
        ng = {}
        for i in players:
            w = sum(sc.get((i, j), 0) for j in players if j != i)
            w = min(max(w, 0.01), sum(cnt.get((i, j), 0) for j in players if j != i) - 0.01) if w else 0.01
            d = sum(cnt.get((i, j), 0) / (g[i] + g[j]) for j in players if j != i and cnt.get((i, j), 0))
            ng[i] = w / d if d else g[i]
        mean = math.exp(sum(math.log(v) for v in ng.values()) / len(ng))
        g = {k: v / mean for k, v in ng.items()}
    elo = {p: 400 * math.log10(g[p]) for p in players}
    shift = 1000 - elo[GREEDY] if GREEDY in elo else 0
    return {p: e + shift for p, e in elo.items()}


def elo_with_ci(pair_recs, players, boots=150, seed=1):
    base = fit_elo(pair_recs, players)
    rng = random.Random(seed)
    samples = {p: [] for p in players}
    n = len(pair_recs)
    if n == 0:
        return base, {p: (0, 0) for p in players}
    for _ in range(boots):
        res = [pair_recs[rng.randrange(n)] for _ in range(n)]
        e = fit_elo(res, players, iters=120)
        for p in players:
            samples[p].append(e[p])
    ci = {}
    for p in players:
        s = sorted(samples[p])
        ci[p] = (s[int(0.025 * len(s))], s[min(len(s) - 1, int(0.975 * len(s)))])
    return base, ci


def split_recs(files):
    pairs, decks = [], []
    for f in files:
        for r in f:
            (pairs if r[0] == 0 else decks).append(r)
    return pairs, decks


def ms_per_decision(pairs):
    us = {}
    n = {}
    for r in pairs:
        for p, u, k in ((r[1], r[5], r[6]), (r[2], r[7], r[8])):
            us[p] = us.get(p, 0) + u
            n[p] = n.get(p, 0) + k
    return {p: us[p] / 1000.0 / max(1, n[p]) for p in us}


def bot_section(L, cal_files, cap_files, cap, levels):
    pairs, decks = split_recs(cal_files)
    cpairs, _ = split_recs(cap_files)
    L.append("## 1. Bot Elo (Greedy = 1000; 95% bootstrap CI over pair-tasks)\n")
    if not pairs:
        L.append("_no calibration records_\n")
        return pairs, decks
    all_p = list(range(12))
    elo, ci = elo_with_ci(pairs, all_p)
    sub = [6, 7, 8, 9, 10, 11]
    elo_sub, ci_sub = elo_with_ci([r for r in pairs if r[1] in sub and r[2] in sub], sub)
    capped, ci_cap = (elo_with_ci(cpairs, sub) if cpairs else ({}, {}))
    ms = ms_per_decision(pairs)
    ms_cap = ms_per_decision(cpairs) if cpairs else {}
    games = len(pairs) * 2
    L.append(f"Games (full): {games} ({len(pairs)} pair-tasks); CF-capped (sim cap {cap}): {len(cpairs) * 2}\n")
    L.append("| player | Elo full (all 12) | CI | current levels.json | Elo full (same 6-player pool) | Elo CF-capped | CI capped | delta capped-full | ms/dec full | ms/dec capped |")
    L.append("|---|---|---|---|---|---|---|---|---|---|")
    for p in all_p:
        cur = levels.get(p + 1, {}).get("elo", "") if p < 10 else ""
        row = f"| {PLAYERS[p]} | {elo[p]:.0f} | {ci[p][0]:.0f}..{ci[p][1]:.0f} | {cur} |"
        if p in sub:
            row += f" {elo_sub[p]:.0f} |"
            if capped:
                row += f" {capped[p]:.0f} | {ci_cap[p][0]:.0f}..{ci_cap[p][1]:.0f} | {capped[p] - elo_sub[p]:+.0f} |"
            else:
                row += " - | - | - |"
        else:
            row += " - | - | - | - |"
        row += f" {ms.get(p, 0):.0f} | {ms_cap.get(p, 0):.0f} |" if p in sub else f" {ms.get(p, 0):.0f} | - |"
        L.append(row)
    L.append("")
    return pairs, decks


def deck_section(L, decks, decks_json):
    L.append("## 2. Deck tiers and personalities\n")
    if not decks:
        L.append("_no deck records_\n")
        return
    tiers = decks_json["decks"]
    score = {}
    n = {}
    for r in decks:
        score[r[1]] = score.get(r[1], 0) + (r[3] + r[4]) / 1000.0
        n[r[1]] = n.get(r[1], 0) + 2
    L.append("Level 7 vs level 7, deck X vs random tier-3 deck (both seat orders).\n")
    L.append("| deck | tier | style | score | 95% CI | games |")
    L.append("|---|---|---|---|---|---|")
    for i in sorted(score, key=lambda k: (tiers[k]["tier"], -score[k] / n[k])):
        s = score[i] / n[i]
        lo, hi = wilson(s, n[i])
        L.append(f"| {tiers[i]['id']} | {tiers[i]['tier']} | {tiers[i]['style']} | {100 * s:.1f}% | {100 * lo:.1f}-{100 * hi:.1f} | {n[i]} |")
    L.append("\nPersonalities: not measured (calibrate_bots.gd only plays the `balanced` personality).\n")


# ---------------- balance ----------------
def zscore(p, p0, n):
    return (p - p0) / math.sqrt(p0 * (1 - p0) / n) if n else 0.0


def table_rows(items, base):
    rows = []
    for k, (sc, n) in items.items():
        if n == 0:
            continue
        r = sc / n
        lo, hi = wilson(r, n)
        rows.append((zscore(r, base, n), k, n, r, lo, hi))
    return sorted(rows, key=lambda x: -abs(x[0]))


def bump(t, k, s):
    v = t.get(k, (0.0, 0))
    t[k] = (v[0] + s, v[1] + 1)


def balance_section(L, recs):
    L.append("## 3. Balance outliers (Hard vs Hard, random decks/commanders/letters)\n")
    if not recs:
        L.append("_no balance records_\n")
        return
    deck_t, play_t, cmd_t, let_t, loc_t = {}, {}, {}, {}, {}
    seat0 = 0.0
    for rec in recs:
        w = rec["winner"]
        sc = lambda p: 0.5 if w not in (0, 1) else (1.0 if w == p else 0.0)  # noqa: E731
        seat0 += sc(0)
        for p in range(2):
            for cid in rec["decks"][p]:
                bump(deck_t, cid, sc(p))
            seen = set()
            for cid, _t in rec["played"][p]:
                if cid not in seen:
                    seen.add(cid)
                    bump(play_t, cid, sc(p))
            bump(cmd_t, rec["cmds"][p], sc(p))
            if rec["cmds"][p] == "hirtashk":
                bump(let_t, rec["letters"][p] or "(default)", sc(p))
        for loc, ahead in enumerate(rec["loc_win"]):
            if ahead:
                bump(loc_t, rec["locs"][loc], sc(0 if ahead > 0 else 1))
    N = len(recs)
    L.append(f"Matches: {N}; seat-0 score {100 * seat0 / N:.1f}%. z = (rate - baseline)/sqrt(p0(1-p0)/n); |z| >= 3.3 flagged (~Bonferroni for ~55 tests).\n")
    tot_s = sum(v[0] for v in play_t.values())
    tot_n = sum(v[1] for v in play_t.values())
    pooled = tot_s / tot_n if tot_n else 0.5
    L.append(f"Cards: WR-when-played baseline = pooled {100 * pooled:.1f}% (playing cards correlates with winning); WR-in-deck baseline 50%. Top 12 by |z| (played):\n")
    L.append("| card | n played | WR played | 95% CI | z played | n deck | WR deck | z deck |")
    L.append("|---|---|---|---|---|---|---|---|")
    rows = table_rows(play_t, pooled)
    for z, k, n, r, lo, hi in rows[:12]:
        d = deck_t.get(k, (0, 0))
        wd = d[0] / d[1] if d[1] else 0
        L.append(f"| {k}{' **FLAG**' if abs(z) >= 3.3 else ''} | {n} | {100 * r:.1f}% | {100 * lo:.1f}-{100 * hi:.1f} | {z:+.1f} | {d[1]} | {100 * wd:.1f}% | {zscore(wd, 0.5, d[1]):+.1f} |")
    flagged = [k for z, k, *_ in rows if abs(z) >= 3.3]
    L.append(f"\nCards flagged on WR-when-played: {len(flagged)} of {len(rows)}: {', '.join(flagged) or 'none'}\n")
    dflag = [(k, zscore(v[0] / v[1], 0.5, v[1])) for k, v in deck_t.items() if v[1] and abs(zscore(v[0] / v[1], 0.5, v[1])) >= 3.3]
    L.append("Cards flagged on WR-in-deck: " + (", ".join(f"{k} ({z:+.1f})" for k, z in sorted(dflag, key=lambda x: -abs(x[1]))) or "none") + "\n")
    for name, t, base in (("Commanders", cmd_t, 0.5), ("Letters (hirtashk only)", let_t, None), ("Locations (side ahead there)", loc_t, None)):
        if base is None:
            s = sum(v[0] for v in t.values())
            nn = sum(v[1] for v in t.values())
            base = s / nn if nn else 0.5
        L.append(f"{name} (baseline {100 * base:.1f}%):\n")
        L.append("| key | n | rate | 95% CI | z |")
        L.append("|---|---|---|---|---|")
        for z, k, n, r, lo, hi in table_rows(t, base):
            L.append(f"| {k}{' **FLAG**' if abs(z) >= 3.3 else ''} | {n} | {100 * r:.1f}% | {100 * lo:.1f}-{100 * hi:.1f} | {z:+.1f} |")
        L.append("")


# ---------------- load ----------------
def pct(a, p):
    if not a:
        return None
    s = sorted(a)
    return round(s[min(len(s) - 1, int(p / 100 * len(s)))])


def load_section(L, d):
    L.append("## 4. Cloudflare load test\n")
    runs = load_json_files(d, "load-*.json")
    samples = [json.load(open(p)) for p in sorted(glob.glob(os.path.join(d, "**", "load-*.samples.json"), recursive=True))] if d else []
    if not runs:
        L.append("_no load results_\n")
        return
    L.append(f"Runners: {len(runs)} (one IP each). Stop reasons: {[r.get('stop_reason') for r in runs if r.get('stop_reason')] or 'none'}. Final per-runner socket caps: {[r.get('max_conns_final') for r in runs]}\n")
    nph = max(len(r["phases"]) for r in runs)
    L.append("| phase | concurrent matches (all runners) | started | completed | completion | bot matches | resumes ok/fail | peak server conns | quota errs | limit errs | other errs |")
    L.append("|---|---|---|---|---|---|---|---|---|---|---|")
    lat_rows = []
    for i in range(nph):
        ph = [r["phases"][i] for r in runs if i < len(r["phases"])]
        m = {k: sum(p["matches"].get(k, 0) for p in ph) for k in ("started", "completed", "aborted", "bot", "human_queue", "resumed_ok", "resumed_fail")}
        errs = {}
        for p in ph:
            for k, v in p["errors"].items():
                errs[k] = errs.get(k, 0) + v
        quota = sum(sum(p["quota_errors"].values()) for p in ph)
        limit = sum(v for k, v in errs.items() if k in ("too_many_connections", "rate_limited", "server_full", "queue_full"))
        other = sum(v for k, v in errs.items() if k not in ("too_many_connections", "rate_limited", "server_full", "queue_full", "bad_actions"))
        conc = sum(p["target_matches_per_runner"] for p in ph)
        peak = max([p["server_connections_max"] for p in ph] + [0])
        comp = 100 * m["completed"] / m["started"] if m["started"] else 0
        L.append(f"| {i} | {conc} | {m['started']} | {m['completed']} | {comp:.1f}% | {m['bot']} | {m['resumed_ok']}/{m['resumed_fail']} | {peak} | {quota} | {limit} | {other} |")
        allerr = ", ".join(f"{k}={v}" for k, v in sorted(errs.items(), key=lambda x: -x[1])[:8])
        closes = {}
        for p in ph:
            for k, v in p["ws_close_codes"].items():
                closes[k] = closes.get(k, 0) + v
        lat_rows.append((i, allerr, closes))
    L.append("\nLatency in ms per phase, merged over runners (p50 / p95 / p99, n):\n")
    names = ["connect", "hello_to_welcome", "create_room_to_created", "join_to_match_start", "submit_to_turn", "friend_lock_after_my_submit",
             "resume_to_match_start", "queue_wait_bot", "bot_lock_after_turn_open", "bot_submit_to_turn", "health_http"]
    L.append("| phase | " + " | ".join(names) + " |")
    L.append("|---|" + "---|" * len(names))
    for i in range(nph):
        cells = []
        for nm in names:
            vals = [x for s in samples if i < len(s) for x in s[i].get(nm, [])]
            cells.append(f"{pct(vals, 50)} / {pct(vals, 95)} / {pct(vals, 99)} (n={len(vals)})" if vals else "-")
        L.append(f"| {i} | " + " | ".join(cells) + " |")
    L.append("\nErrors and WebSocket close codes per phase (bad_actions = our simple bot played a forbidden location; harmless):\n")
    for i, e, c in lat_rows:
        L.append(f"- phase {i}: errors: {e or 'none'}; close codes: {c}")
    quotas = {}
    for r in runs:
        for p in r["phases"]:
            for k, v in p["quota_errors"].items():
                quotas[k] = quotas.get(k, 0) + v
    L.append("\nQuota/limit classes seen: " + (", ".join(f"{k}={v}" for k, v in quotas.items()) or "none") + "\n")
    # capacity: last phase with >=98% completion, no quota, p95 submit_to_turn < 2s
    best = None
    for i in range(nph):
        ph = [r["phases"][i] for r in runs if i < len(r["phases"])]
        st = sum(p["matches"]["started"] for p in ph)
        co = sum(p["matches"]["completed"] for p in ph)
        q = sum(sum(p["quota_errors"].values()) for p in ph)
        vals = [x for s in samples if i < len(s) for x in s[i].get("submit_to_turn", [])]
        if st and co / st >= 0.98 and q == 0 and (pct(vals, 95) or 0) < 2000:
            best = (i, sum(p["target_matches_per_runner"] for p in ph))
    L.append("**Capacity (this test, under per-IP limits, >=98% completion, no quota errors, p95 submit->turn < 2 s): "
             + (f"phase {best[0]} = {best[1]} concurrent matches (~{2 * best[1]} sockets)**\n" if best else "no phase met the criteria**\n"))


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--cal")
    ap.add_argument("--cfcap")
    ap.add_argument("--balance")
    ap.add_argument("--load")
    ap.add_argument("--levels", default="data/bots/levels.json")
    ap.add_argument("--decks", default="data/bots/decks.json")
    ap.add_argument("--out", default="summary.md")
    ap.add_argument("--run-id", default="local")
    ap.add_argument("--cap", default="400")
    a = ap.parse_args()
    levels = {x["level"]: x for x in json.load(open(a.levels))["levels"]}
    decks_json = json.load(open(a.decks))
    L = [f"# Heavy simulation summary (run {a.run_id})\n"]
    cal = load_json_files(a.cal, "cal-*.json")
    cap = load_json_files(a.cfcap, "cfcap-*.json")
    _pairs, decks = bot_section(L, cal, cap, a.cap, levels)
    L.append("### Proposed values (output of `calibrate_bots.gd merge` on the full-strength records)\n")
    L.append("levels.json elo: " + ", ".join(f"L{k}={v['elo']}" for k, v in sorted(levels.items())))
    L.append(f"\ndecks.json tier_elo: {decks_json.get('tier_elo')}\n")
    deck_section(L, decks, decks_json)
    brec = []
    for f in load_json_files(a.balance, "records_*.json"):
        brec.extend(f)
    balance_section(L, brec)
    load_section(L, a.load)
    open(a.out, "w").write("\n".join(L) + "\n")
    print("wrote", a.out, len(L), "lines")


if __name__ == "__main__":
    main()
