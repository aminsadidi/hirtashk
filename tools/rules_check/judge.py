#!/usr/bin/env python3
"""An independent referee: replays every recorded turn from the Persian card and location TEXTS, written out here by hand,
and compares with what the engine did. It never reads the "abilities" in data/, so a card whose text and effect disagree shows up.
Usage: python3 tools/rules_check/judge.py REC.jsonl [REC2.jsonl ...]"""
import collections, glob, json, sys

ROOT = __file__.rsplit("/", 3)[0]
C = {}
for f in glob.glob(ROOT + "/data/cards/*.json"):
    d = json.load(open(f))
    for c in d if isinstance(d, list) else d.get("cards", [d]):
        C[c["id"]] = c
M64 = (1 << 64) - 1
ERA = {"damavand": "myth", "ivan_madain": "kings", "tabriz": "modern"}
COAST = {"persian_gulf", "lavan"}
FOREST = {"gilan_forest"}
DOUBLE = {"dariush", "kourosh", "mirza_kuchak_khan", "raisali_delvari", "tangestani_rifleman", "sattar_khan"}


class Rng:
    def __init__(s, d):
        s.s, s.i = int(d["state"], 16), int(d["inc"], 16)

    def u32(s):
        o = s.s
        s.s = (o * 6364136223846793005 + s.i) & M64
        x, r = (((o >> 18) ^ o) >> 27) & 0xFFFFFFFF, o >> 59
        return ((x >> r) | (x << (-r & 31))) & 0xFFFFFFFF

    def below(s, n):
        t = (2**32 - n) % n
        while True:
            r = s.u32()
            if r >= t:
                return r % n


class Game:
    def __init__(g, d):
        g.d, g.turn, g.rng = d, int(d["turn"]), Rng(d["rng"])
        g.loc = [l["def_id"] if l["revealed"] else "" for l in d["locations"]]
        g.b = [l["cards"] for l in d["locations"]]
        g.hand = [p["hand"] for p in d["players"]]
        g.deck = [p["deck"] for p in d["players"]]
        g.grave = [p["graveyard"] for p in d["players"]]
        g.down = set()

    def seen(g, l, p):
        return [c for c in g.b[l][p] if c["uid"] not in g.down and g.turn > c["hidden_until"]]

    @staticmethod
    def pw(c):
        return c["power_base"] + c["power_mods"] + c["power_ongoing"]

    def total(g, l, p, cards=None):
        cs = [c for c in g.b[l][p] if g.turn > c["hidden_until"]] if cards is None else cards
        eras = collections.Counter(C[c["def_id"]]["era"] for c in cs)
        return sum(map(g.pw, cs)) + (3 if any(n >= 3 for n in eras.values()) else 0)

    def has(g, l, p, cid):
        return any(c["def_id"] == cid for c in g.seen(l, p))

    def where(g, c):
        for l in range(3):
            if any(x is c for x in g.b[l][c["owner"]]):
                return l
        return -1

    def no_gain(g, l, c):
        return g.loc[l] == "chahkooh" or g.has(l, 1 - c["owner"], "rostam")

    def no_loss(g, l, c):
        return g.loc[l] == "arg_bam" or c["def_id"] == "esfandiyar" or g.has(l, c["owner"], "anushirvan")

    def add(g, c, n):
        l = g.where(c)
        if n > 0 and g.no_gain(l, c) or n < 0 and g.no_loss(l, c):
            return
        c["power_mods"] += n

    def room(g, l, p):
        cap = (3 if g.loc[l] == "tange_pars" else 4) + g.d["locations"][l]["extra_slots"][p]
        if any(c["def_id"] == "ariobarzan" and g.turn > c["hidden_until"] for c in g.b[l][1 - p]):
            cap = min(cap, 2)
        return cap - len(g.b[l][p])

    def can_move(g, c, to):
        fr = g.where(c)
        return to != fr and "gilan_forest" not in (g.loc[fr], g.loc[to]) and g.room(to, c["owner"]) > 0

    def move(g, c, to):
        l = g.where(c)
        g.b[l][c["owner"]] = [x for x in g.b[l][c["owner"]] if x is not c]
        g.b[to][c["owner"]].append(c)

    def clean(g, c):
        c["power_mods"] = c["cost_mod"] = c["power_ongoing"] = c["hidden_until"] = 0

    def draw(g, p):
        if g.deck[p] and len(g.hand[p]) < 7:
            g.hand[p].append(g.deck[p].pop(0))

    def one(g, cs):
        return cs[g.rng.below(len(cs))] if cs else None

    def off(g, c):
        l = g.where(c)
        g.b[l][c["owner"]] = [x for x in g.b[l][c["owner"]] if x is not c]

    def destroy(g, c):
        l, p = g.where(c), c["owner"]
        if g.loc[l] == "gilan_forest":
            return
        if c["def_id"] == "javidan" and not c["used"]:
            c["used"], c["power_mods"], c["power_ongoing"] = True, 1 - c["power_base"], 0
            return
        g.off(c)
        g.clean(c)
        for k in range(3):
            for s in g.seen(k, p):
                if s["def_id"] == "simorgh" and not s["used"] and len(g.hand[p]) < 7:
                    s["used"] = True
                    g.hand[p].append(c)
                    return
        g.grave[p].append(c)

    def enter(g, c, l, first, followed):
        p, i = c["owner"], c["def_id"]
        foes, mine = g.seen(l, 1 - p), [x for x in g.seen(l, p) if x is not c]
        kept = []
        for b in g.d["locations"][l]["next_card_buffs"]:
            g.add(c, b["amount"]) if b["owner"] == p else kept.append(b)
        g.d["locations"][l]["next_card_buffs"] = kept
        if first and g.loc[l] == "takht_jamshid":
            g.add(c, 3)
        P = g.d["players"][p]
        if i in ("alborz_archer", "parsi_archer"):
            t = g.one(foes)
            if t: g.add(t, -1)
        elif i == "amir_kabir": P["farr_next"] += 1
        elif i == "arash":
            g.add(c, -g.pw(c))
            for x in mine: g.add(x, 4)
        elif i == "ayyar":
            g.d["pending"].append({"turn": g.turn + 1, "uid": c["uid"], "owner": p, "location": l, "played": g.d["locations"][l]["played"][p], "amount": 1})
        elif i == "bibi_maryam":
            for x in mine:
                if C[x["def_id"]]["kind"] == "soldier": g.add(x, 1)
        elif i in ("chapar", "shah_abbas"): g.draw(p)
        elif i == "divband":
            t = g.one([x for x in foes if g.pw(x) == 1])
            if t: g.destroy(t)
        elif i == "fereydun":
            if foes: g.add(max(foes, key=g.pw), -3)
        elif i == "kaveh": g.d["locations"][l]["next_card_buffs"].append({"owner": p, "amount": 2})
        elif i == "mashruteh_fadai":
            if any(g.has(k, p, x) for k in range(3) for x in ("sattar_khan", "bagher_khan")): g.add(c, 2)
        elif i == "nader_shah":
            t = g.one(foes)
            ok = [k for k in range(3) if t and g.can_move(t, k)]
            if ok: g.move(t, g.one(ok))
        elif i == "persepolis_architect": g.d["locations"][l]["extra_slots"][p] += 1
        elif i == "qaem_magham":
            if not followed: P["discount"] += 1
        elif i == "sasanian_rider":
            best = g.room(l, p)
            to = None
            for k in range(3):
                if g.can_move(c, k) and g.room(k, p) > best: best, to = g.room(k, p), k
            if to is not None: g.move(c, to)
            g.add(c, 1)
        elif i == "shapur":
            t = g.one(foes)
            if t and g.loc[l] != "gilan_forest" and len(g.hand[1 - p]) < 7:
                g.off(t); g.clean(t); g.hand[1 - p].append(t)
        elif i == "tahmineh":
            for x in g.hand[p]:
                if x["def_id"] == "sohrab": x["cost_mod"] -= 1
        elif i == "takhti":
            for x in [min(cs, key=g.pw) for k in range(3) for cs in [g.seen(k, p)] if cs]: g.add(x, 1)
        elif i == "topchi":
            t = g.one([x for k in (l - 1, l + 1) if 0 <= k < 3 for x in g.seen(k, 1 - p)])
            if t: g.add(t, -2)
        elif i == "yaqub_leys":
            if g.total(l, p, g.seen(l, p)) < g.total(l, 1 - p, g.seen(l, 1 - p)): g.add(c, 3)

    def farman(g, p, a):
        P = g.d["players"][p]
        P["farman_used"] = True
        who, letter = P["commander_id"], P.get("letter_id", "")
        mine = [c for l in range(3) for c in g.seen(l, p)]
        side = 1 - p if who == "gordafarid" else p
        t = next((c for l in range(3) for c in g.b[l][side] if c["uid"] == a["card_uid"]), None)
        if who == "artemisia":
            if t and g.can_move(t, a["location"]): g.move(t, a["location"])
        elif who == "gordafarid":
            if t: t["hidden_until"] = g.turn + 2
        elif who == "pourya_vali" or who == "zal" or letter in ("kaveh_letter", "rostam_letter") and who == "hirtashk":
            fits = {"pourya_vali": lambda c: c["cost"] <= 2, "zal": lambda c: c["era"] == "myth"}.get(who) or \
                {"kaveh_letter": lambda c: c["cost"] <= 3, "rostam_letter": lambda c: c["kind"] == "hero"}[letter]
            for c in mine:
                if fits(C[c["def_id"]]): g.add(c, 1)
        elif t: g.add(t, 2)

    def end(g):
        keep = []
        for e in g.d["pending"]:
            if e["turn"] > g.turn: keep.append(e); continue
            c = next((c for c in g.b[int(e["location"])][int(e["owner"])] if c["uid"] == e["uid"]), None)
            if c and g.d["locations"][int(e["location"])]["played"][int(e["owner"])] == e["played"]: g.add(c, 1)
        g.d["pending"] = keep
        for l in range(3):
            for c in g.seen(l, 0) + g.seen(l, 1):
                if g.loc[l] == "shushtar_mills" or g.loc[l] == "persian_gulf" and C[c["def_id"]]["cost"] == 1: g.add(c, 1)

    def steady(g):
        for l in range(3):
            here, f = g.loc[l], 2 if g.loc[l] == "bisotun" else 1
            for p in (0, 1):
                mine = g.seen(l, p)
                for c in mine:
                    d, i, up, down = C[c["def_id"]], c["def_id"], 0, 0
                    if ERA.get(here) == d["era"]: up += 2
                    if here == "gahar" and d["kind"] == "hero": up += 1
                    if here == "lavan" and d["cost"] <= 2: up += 1
                    if here == "narin_castle" and d["cost"] == 6: up += 3
                    if here == "zurkhaneh" and d["kind"] == "soldier": up += 2
                    if here == "sahand" or here == "white_div_cave" and d["era"] == "myth": down -= 1
                    for x in mine:
                        if x["def_id"] == "dariush" and x is not c and d["era"] == "kings": up += 2 * f
                        if x["def_id"] == "kourosh": up += f
                    if i == "mirza_kuchak_khan" and here in FOREST: up += 3 * f
                    if i == "raisali_delvari" and here in COAST: up += 3 * f
                    if i == "tangestani_rifleman" and here in COAST: up += 2 * f
                    if i == "sattar_khan" and len(mine) == 1: up += 4 * f
                    if i in ("sattar_khan", "bagher_khan") and g.has(l, p, "bagher_khan" if i[0] == "s" else "sattar_khan"): up += 2
                    if i == "jangali_fighter" and g.has(l, p, "mirza_kuchak_khan"): up += 2
                    if i == "rakhsh" and g.has(l, p, "rostam"): up += 3
                    if i == "sohrab" and g.has(l, 1 - p, "rostam"): down -= 4
                    if i == "zurkhaneh_pahlavan" and any(C[x["def_id"]]["kind"] == "hero" and C[x["def_id"]]["era"] == "myth" for x in mine if x is not c): up += 2
                    c["_"] = (0 if g.no_gain(l, c) else up) + (0 if g.no_loss(l, c) else down)
        for l in range(3):
            for p in (0, 1):
                for c in g.seen(l, p): c["power_ongoing"] = c.pop("_")

    def play(g, acts):
        t = [sum(g.total(l, p) for l in range(3)) for p in (0, 1)]
        first = 0 if t[0] > t[1] else 1 if t[1] > t[0] else g.rng.below(2)
        firsts, queue, last = set(), [[], []], [None, None]
        for p in (0, 1):
            cards = [a for a in acts[p] if not a.get("farman")]
            for n, a in enumerate(cards):
                l = int(a["location"])
                c = next(x for x in g.hand[p] if x["uid"] == a["card_uid"])
                g.hand[p].remove(c)
                g.b[l][p].append(c)
                g.d["locations"][l]["played"][p] += 1
                if g.d["locations"][l]["played"][p] == 1: firsts.add(c["uid"])
                g.down.add(c["uid"])
                g.d["players"][p]["discount"] = 0
                queue[p].append((c, l, n + 1 < len(cards)))
        for p in (first, 1 - first):
            for c, l, more in queue[p]:
                g.down.discard(c["uid"])
                g.enter(c, l, c["uid"] in firsts, more)
        for p in (first, 1 - first):
            for a in acts[p]:
                if a.get("farman"): g.farman(p, a)
        g.end()
        g.steady()
        if g.turn == 6:
            w = [sum(g.total(l, p) > g.total(l, 1 - p) for l in range(3)) for p in (0, 1)]
            t = [sum(g.total(l, p) for l in range(3)) for p in (0, 1)]
            g.winner = 0 if w[0] > w[1] else 1 if w[1] > w[0] else 0 if t[0] > t[1] else 1 if t[1] > t[0] else 2
        else: g.winner = -1

    def shot(g):
        keys = ("uid", "def_id", "power_mods", "power_ongoing", "cost_mod", "hidden_until", "used")
        lst = lambda cs: [tuple(c[k] for k in keys) for c in cs]
        return {"board": [[lst(s) for s in l] for l in g.b], "hands": [lst(h) for h in g.hand], "graves": [sorted(lst(h)) for h in g.grave],
                "decks": [lst(h) for h in g.deck], "p": [(p["farr_next"], p["discount"], p["farman_used"]) for p in g.d["players"]],
                "slots": [l["extra_slots"] for l in g.d["locations"]], "wait": len(g.d["pending"])}


def main():
    bad, turns, pairs, trio = 0, 0, collections.Counter(), set()
    for f in sys.argv[1:]:
        for line in open(f):
            r = json.loads(line)
            turns += 1
            g, want = Game(r["before"]), Game(r["after"])
            g.play(r["acts"])
            for l in range(3):
                for c in want.b[l][0] + want.b[l][1]:
                    pairs[c["def_id"], g.loc[l]] += 1
                    trio.add((c["def_id"], g.loc[l], r["after"]["players"][0]["commander_id"]))
            a, b = g.shot(), want.shot()
            if a != b or g.winner != r["after"]["winner"]:
                bad += 1
                if bad <= 8:
                    print(f"BAD seed {r['seed']} turn {g.turn} places {g.loc} winner {g.winner} engine {r['after']['winner']}")
                    print("  plays", [[(a_.get("farman", False), a_["card_uid"], a_["location"]) for a_ in x] for x in r["acts"]])
                    for k in a:
                        if a[k] != b[k]: print("  text says  ", k, a[k], "\n  engine did ", k, b[k])
    cards, places = sorted(C), sorted({p for _, p in pairs if p})
    print(f"JUDGE turns {turns} bad {bad} card x location pairs {sum((c, p) in pairs for c in cards for p in places)}/{len(cards) * len(places)}"
          f" least seen {min(pairs[c, p] for c in cards for p in places)} with commanders {len([t for t in trio if t[1]])}/{len(cards) * len(places) * 5}")
    sys.exit(bad > 0)


main()
