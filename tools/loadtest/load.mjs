// Load test for the online server (docs/online-protocol.md). Node >= 22 (built-in WebSocket), no dependencies.
//
//   node tools/loadtest/load.mjs [--key value ...]   (or env var HZ_LOAD_<KEY>)
//
//   --url wss://play.botikamin.ir   server
//   --phases 2,6,12,24              concurrent matches PER RUNNER in each phase (ramp)
//   --phase-sec 900                 length of each phase
//   --max-conns 50                  max simultaneously open sockets from this runner (per-IP limit guard)
//   --conn-rate 3                   max new sockets per second from this runner
//   --think 2500,7000               ms a player "thinks" before submitting (min,max)
//   --mix 6,1,3                     slot mix per 10 slots (spread evenly): friend, friend-with-resume, lone queue (bot-fill)
//   --runner 0                      runner index (only for labels)
//   --out load.json                 JSON summary
//   --drain-sec 240                 how long to wait for running matches after the last phase
//
// The test never tries to hammer: when the server answers too_many_connections / rate_limited the runner lowers its own
// socket cap and backs off; when Cloudflare quota errors (429, 1015, "exceeded", 1101/1102...) dominate, it stops gracefully.
import fs from "node:fs";
import path from "node:path";
import { fileURLToPath } from "node:url";

const here = path.dirname(fileURLToPath(import.meta.url));

function opt(name, def) {
	const i = process.argv.indexOf("--" + name);
	if (i >= 0 && i + 1 < process.argv.length) return process.argv[i + 1];
	const e = process.env["HZ_LOAD_" + name.toUpperCase().replace(/-/g, "_")];
	return e !== undefined && e !== "" ? e : def;
}

const URL_WS = opt("url", "wss://play.botikamin.ir");
const PHASES = opt("phases", "2,6,12,24").split(",").map(Number);
const PHASE_SEC = Number(opt("phase-sec", 900));
let MAX_CONNS = Number(opt("max-conns", 50));
const CONN_RATE = Number(opt("conn-rate", 3));
const [THINK_MIN, THINK_MAX] = opt("think", "2500,7000").split(",").map(Number);
const MIX = opt("mix", "6,1,3").split(",").map(Number);
const RUNNER = Number(opt("runner", 0));
const OUT = opt("out", "load.json");
const DRAIN_SEC = Number(opt("drain-sec", 240));
const HEALTH_URL = URL_WS.replace(/^ws/, "http") + "/health";

// ---------- content ----------
const cards = new Map();
{
	const dir = path.resolve(here, "../../data/cards");
	for (const f of fs.readdirSync(dir)) {
		if (!f.endsWith(".json")) continue;
		const c = JSON.parse(fs.readFileSync(path.join(dir, f), "utf8"));
		cards.set(c.id, c.cost);
	}
}
const STARTER = ["kaveh", "rakhsh", "esfandiyar", "rostam", "parsi_archer", "javidan", "shah_abbas", "dariush", "chapar", "sattar_khan", "amir_kabir", "topchi"];
const COMMANDERS = ["zal", "artemisia", "gordafarid", "hirtashk", "pourya_vali"];
const LETTERS = ["", "kaveh_letter", "rostam_letter", "simorgh_letter"];
const loadout = (t) => ({
	t,
	deck: STARTER,
	commander: COMMANDERS[Math.floor(Math.random() * COMMANDERS.length)],
	letter: LETTERS[Math.floor(Math.random() * LETTERS.length)],
});

// ---------- metrics ----------
const sleep = (ms) => new Promise((r) => setTimeout(r, ms));
const rnd = (a, b) => a + Math.random() * (b - a);
const t0 = Date.now();
let phaseIdx = 0;
let stopping = false;
let stopReason = "";
const phases = PHASES.map((target) => ({
	target,
	lat: {},
	count: {},
	errors: {},
	closes: {},
	quota: {},
	health: [],
	matches: { started: 0, completed: 0, aborted: 0, bot: 0, human_queue: 0, resumed_ok: 0, resumed_fail: 0 },
	deferred: 0,
	peak_conns: 0,
}));
const P = () => phases[Math.min(phaseIdx, phases.length - 1)];
const lat = (name, ms) => (P().lat[name] ??= []).push(ms);
const inc = (obj, k, n = 1) => (P()[obj][k] = (P()[obj][k] || 0) + n);
const QUOTA_RX = /429|1015|1101|1102|1027|exceeded|quota|too many requests|rate.?limit/i;

let recentAttempts = [];
function noteAttempt(ok, quota) {
	recentAttempts.push({ ok, quota });
	if (recentAttempts.length > 100) recentAttempts.shift();
	const q = recentAttempts.filter((a) => a.quota).length;
	if (recentAttempts.length >= 30 && q / recentAttempts.length > 0.5 && !stopping) {
		stopping = true;
		stopReason = `quota errors dominate (${q}/${recentAttempts.length} recent connection attempts)`;
		console.log("STOP:", stopReason);
	}
}

// ---------- connection ----------
let openConns = 0;
let lastConnect = 0;

async function acquireSlot() {
	for (;;) {
		if (stopping) throw new Error("stopping");
		const now = Date.now();
		if (openConns < MAX_CONNS && now - lastConnect >= 1000 / CONN_RATE) {
			lastConnect = now;
			openConns++;
			P().peak_conns = Math.max(P().peak_conns, openConns);
			return;
		}
		if (openConns >= MAX_CONNS) P().deferred += 1;
		await sleep(100 + Math.random() * 100);
	}
}

class Conn {
	constructor() {
		this.inbox = [];
		this.waiter = null;
		this.closed = false;
		this.ws = null;
		this.identity = null;
	}
	async open(identity) {
		await acquireSlot();
		const started = Date.now();
		try {
			await new Promise((resolve, reject) => {
				const ws = new WebSocket(URL_WS);
				this.ws = ws;
				const timer = setTimeout(() => reject(new Error("connect timeout")), 20000);
				ws.onopen = () => {
					clearTimeout(timer);
					resolve();
				};
				ws.onerror = (e) => {
					clearTimeout(timer);
					reject(new Error(String(e.message || e.error?.message || e.error || "ws error")));
				};
				ws.onclose = (e) => {
					clearTimeout(timer);
					this.#onClose(e);
					reject(new Error(`closed before open ${e.code} ${e.reason || ""}`));
				};
				ws.onmessage = (e) => {
					let m;
					try {
						m = JSON.parse(e.data);
					} catch {
						return;
					}
					m._at = Date.now();
					this.inbox.push(m);
					this.#wake();
				};
			});
		} catch (err) {
			this.#release();
			const quota = QUOTA_RX.test(err.message);
			inc(quota ? "quota" : "errors", quota ? "connect:" + err.message.slice(0, 60) : "connect_fail");
			noteAttempt(false, quota);
			throw err;
		}
		this.ws.onclose = (e) => this.#onClose(e);
		lat("connect", Date.now() - started);
		noteAttempt(true, false);
		// hello → welcome
		const hello = { t: "hello", v: 1, device: "load" + RUNNER + "-" + Math.random().toString(36).slice(2, 14) };
		if (identity) Object.assign(hello, identity);
		const h0 = Date.now();
		this.send(hello);
		const w = await this.expect(["welcome"], 15000);
		lat("hello_to_welcome", Date.now() - h0);
		this.identity = { pid: w.profile.pid, secret: w.secret ?? identity?.secret };
	}
	#onClose(e) {
		if (this.closed) return;
		this.closed = true;
		this.#release();
		inc("closes", String(e.code));
		if (e.reason && QUOTA_RX.test(e.reason)) inc("quota", "close:" + e.reason.slice(0, 60));
		this.inbox.push({ t: "_closed", code: e.code, reason: e.reason, _at: Date.now() });
		this.#wake();
	}
	#release() {
		if (!this.released) {
			this.released = true;
			openConns--;
		}
	}
	#wake() {
		if (this.waiter) {
			const w = this.waiter;
			this.waiter = null;
			w();
		}
	}
	send(m) {
		if (this.closed) return;
		try {
			this.ws.send(JSON.stringify(m));
		} catch {
			/* closed meanwhile */
		}
	}
	/** Next message of one of the given types (or error / _closed); throws on timeout. Other types are dropped. */
	async expect(types, timeoutMs) {
		const end = Date.now() + timeoutMs;
		for (;;) {
			while (this.inbox.length) {
				const m = this.inbox.shift();
				if (m.t === "error") {
					inc("errors", m.code || "unknown");
					if (m.code === "too_many_connections" || m.code === "rate_limited" || m.code === "server_full") {
						MAX_CONNS = Math.max(4, Math.min(MAX_CONNS, openConns - 2));
						P().cap_lowered = MAX_CONNS;
					}
					if (QUOTA_RX.test(m.msg || "")) inc("quota", "error:" + (m.msg || "").slice(0, 60));
					if (!types.includes("error")) throw Object.assign(new Error("server error " + m.code), { code: m.code });
					return m;
				}
				if (m.t === "_closed") throw Object.assign(new Error("closed " + m.code), { closed: true, code: m.code });
				if (types.includes(m.t)) return m;
			}
			const left = end - Date.now();
			if (left <= 0) throw new Error("timeout waiting " + types.join("|"));
			await new Promise((r) => {
				const t = setTimeout(() => {
					this.waiter = null;
					r();
				}, left);
				this.waiter = () => {
					clearTimeout(t);
					r();
				};
			});
		}
	}
	close() {
		try {
			this.ws?.close(1000);
		} catch {
			/* ignore */
		}
	}
	drop() {
		// abrupt close from the client side (simulates a connection loss)
		try {
			this.ws?.close(4000, "drop");
		} catch {
			/* ignore */
		}
	}
}

// ---------- match play ----------
function buildActions(view) {
	const me = view.players[0];
	let farr = me.farr;
	const perLoc = [0, 0, 0];
	for (const loc of view.locations.keys()) perLoc[loc] = view.locations[loc].cards[0].length;
	const acts = [];
	const hand = [...me.hand].sort((a, b) => (cards.get(a.def_id) ?? 9) - (cards.get(b.def_id) ?? 9));
	let loc = 0;
	for (const c of hand) {
		const cost = (cards.get(c.def_id) ?? 9) + (c.cost_mod || 0) - (me.discount || 0);
		if (cost > farr) continue;
		for (let k = 0; k < 3; k++) {
			const l = (loc + k) % 3;
			if (perLoc[l] < 4) {
				acts.push({ card_uid: c.uid, location: l });
				perLoc[l]++;
				farr -= Math.max(0, cost);
				loc = (l + 1) % 3;
				break;
			}
		}
	}
	return acts;
}

/**
 * Plays one match from the first match_start already received (`start`). kind: "friend" | "resume" | "queue".
 * Returns "completed" | "aborted".
 */
async function playMatch(conn, start, ctx) {
	let token = start.token;
	let view = start.view;
	let turnOpenAt = start._at;
	let submitAt = 0;
	let submitted = -1;
	let resumed = false;
	let myLockSeen = false;
	let extra = null;
	try {
		return await playLoop();
	} finally {
		extra?.close();
	}
	async function playLoop() {
	for (;;) {
		const turn = view.turn;
		if (ctx.kind === "resume" && ctx.dropper && turn === 3 && !resumed) {
			resumed = true;
			conn.drop();
			await sleep(rnd(500, 1500));
			const c2 = new Conn();
			try {
				await c2.open({ pid: conn.identity.pid, secret: conn.identity.secret });
				const r0 = Date.now();
				c2.send({ t: "resume", token });
				const m = await c2.expect(["match_start", "match_end"], 15000);
				lat("resume_to_match_start", Date.now() - r0);
				P().matches.resumed_ok++;
				extra = c2;
				conn = c2;
				if (m.t === "match_end") return "completed";
				view = m.view;
				turnOpenAt = m._at;
				if (m.locked) submitted = turn;
			} catch (e) {
				P().matches.resumed_fail++;
				inc("errors", "resume_failed:" + (e.code || e.message.slice(0, 40)));
				c2.close();
				return "aborted";
			}
		}
		if (submitted !== view.turn) {
			await sleep(rnd(THINK_MIN, THINK_MAX));
			conn.send({ t: "submit", turn: view.turn, actions: buildActions(view) });
			submitAt = Date.now();
			submitted = view.turn;
		}
		// wait for turn / match_end (handle opponent_locked and bad_actions on the way)
		for (;;) {
			let m;
			try {
				m = await conn.expect(["turn", "match_end", "opponent_locked", "match_start", "error", "opponent_status"], 90000);
			} catch (e) {
				if (e.closed) inc("errors", "closed_mid_match");
				else inc("errors", "match_wait:" + e.message.slice(0, 40));
				return "aborted";
			}
			if (m.t === "opponent_locked") {
				if (ctx.bot) lat("bot_lock_after_turn_open", m._at - turnOpenAt);
				else if (submitAt) lat("friend_lock_after_my_submit", m._at - submitAt);
				myLockSeen = true;
				continue;
			}
			if (m.t === "opponent_status") continue;
			if (m.t === "error") {
				if (m.code === "bad_actions") {
					if (process.env.HZ_DEBUG) console.log("bad_actions", m.msg, JSON.stringify(view.players[0].hand.map((c) => [c.uid, c.def_id])), view.players[0].farr);
					conn.send({ t: "submit", turn: view.turn, actions: [] });
					submitAt = Date.now();
					continue;
				}
				if (m.code === "already_submitted") continue;
				return "aborted";
			}
			if (m.t === "match_end") {
				lat(ctx.bot ? "bot_submit_to_match_end" : "submit_to_match_end", m._at - submitAt);
				return "completed";
			}
			// turn (or repeated match_start after resume)
			lat(ctx.bot ? "bot_submit_to_turn" : "submit_to_turn", m._at - submitAt);
			view = m.view;
			turnOpenAt = m._at;
			token = m.token || token;
			void myLockSeen;
			break;
		}
	}
	}
}

async function runFriend(kind) {
	const a = new Conn();
	const b = new Conn();
	try {
		await a.open();
		await b.open();
		const c0 = Date.now();
		a.send(loadout("create_room"));
		const rc = await a.expect(["room_created"], 15000);
		lat("create_room_to_created", Date.now() - c0);
		const j0 = Date.now();
		b.send({ ...loadout("join_room"), code: rc.code });
		const [sa, sb] = await Promise.all([a.expect(["match_start"], 15000), b.expect(["match_start"], 15000)]);
		lat("join_to_match_start", Date.now() - j0);
		P().matches.started++;
		const [ra, rb] = await Promise.all([
			playMatch(a, sa, { kind, dropper: true, bot: false }),
			playMatch(b, sb, { kind, dropper: false, bot: false }),
		]);
		const ok = ra === "completed" && rb === "completed";
		P().matches[ok ? "completed" : "aborted"]++;
	} catch (e) {
		classify(e);
	} finally {
		a.close();
		b.close();
	}
}

async function runQueue() {
	const a = new Conn();
	try {
		await a.open();
		const q0 = Date.now();
		a.send({ ...loadout("queue"), bots: true });
		const queued = await a.expect(["queued", "match_start"], 15000);
		lat("queue_to_queued", queued._at - q0);
		const start = queued.t === "match_start" ? queued : await a.expect(["match_start"], 60000);
		const waited = start._at - q0;
		const bot = waited >= 12000;
		lat(bot ? "queue_wait_bot" : "queue_wait_human", waited);
		P().matches.started++;
		P().matches[bot ? "bot" : "human_queue"]++;
		const r = await playMatch(a, start, { kind: "queue", bot });
		P().matches[r === "completed" ? "completed" : "aborted"]++;
	} catch (e) {
		classify(e);
	} finally {
		a.close();
	}
}

function classify(e) {
	if (e.message === "stopping") return;
	if (e.code) inc("errors", "scenario:" + e.code);
	else inc("errors", "scenario:" + e.message.slice(0, 50));
}

/** Slot kinds spread evenly over a block of 10 slots (so even the first phases contain every kind). */
function slotKinds() {
	const want = { friend: MIX[0], resume: MIX[1], queue: MIX[2] };
	const got = { friend: 0, resume: 0, queue: 0 };
	const out = [];
	for (let n = 1; n <= 10; n++) {
		let best = "friend";
		for (const k of Object.keys(want)) if (want[k] * n / 10 - got[k] > want[best] * n / 10 - got[best]) best = k;
		got[best]++;
		out.push(best);
	}
	return out;
}
const KINDS = slotKinds();

async function slot(i) {
	const kind = KINDS[i % 10];
	await sleep(rnd(0, 3000));
	while (!stopping) {
		if (i >= currentTarget()) {
			await sleep(500);
			continue;
		}
		if (kind === "queue") await runQueue();
		else await runFriend(kind);
		await sleep(rnd(200, 1500));
	}
}

let phaseStart = Date.now();
const currentTarget = () => (inDrain ? 0 : PHASES[Math.min(phaseIdx, PHASES.length - 1)]);
let inDrain = false;

async function healthLoop() {
	while (!stopping || inDrain) {
		const s = Date.now();
		try {
			const r = await fetch(HEALTH_URL, { signal: AbortSignal.timeout(10000) });
			const body = await r.text();
			const ms = Date.now() - s;
			lat("health_http", ms);
			inc("count", "health_" + r.status);
			if (r.status !== 200 || QUOTA_RX.test(body)) inc("quota", `health:${r.status}:${body.slice(0, 50).replace(/\s+/g, " ")}`);
			try {
				const j = JSON.parse(body);
				P().health.push({ t: Math.round((Date.now() - t0) / 1000), ms, connections: j.connections, queue: j.queue, matches: j.matches });
			} catch {
				/* not json */
			}
		} catch (e) {
			inc("errors", "health_fail");
		}
		await sleep(15000);
		if (inDrain && openConns === 0) break;
	}
}

// ---------- summary ----------
function pct(arr, p) {
	if (!arr.length) return null;
	const s = [...arr].sort((x, y) => x - y);
	return Math.round(s[Math.min(s.length - 1, Math.floor((p / 100) * s.length))]);
}
function summarize() {
	return {
		runner: RUNNER,
		url: URL_WS,
		stop_reason: stopReason || null,
		max_conns_final: MAX_CONNS,
		elapsed_s: Math.round((Date.now() - t0) / 1000),
		phases: phases.map((p, i) => ({
			phase: i,
			target_matches_per_runner: p.target,
			matches: p.matches,
			latency_ms: Object.fromEntries(
				Object.entries(p.lat).map(([k, v]) => [k, { n: v.length, p50: pct(v, 50), p95: pct(v, 95), p99: pct(v, 99), max: Math.max(...v) }]),
			),
			errors: p.errors,
			ws_close_codes: p.closes,
			quota_errors: p.quota,
			health_samples: p.health.length,
			server_connections_max: Math.max(0, ...p.health.map((h) => h.connections || 0)),
			deferred_for_conn_cap: p.deferred,
			peak_conns: p.peak_conns,
			cap_lowered_to: p.cap_lowered ?? null,
		})),
	};
}

// ---------- main ----------
console.log(`runner ${RUNNER}: phases=${PHASES} phase_sec=${PHASE_SEC} max_conns=${MAX_CONNS} url=${URL_WS}`);
const maxSlots = Math.max(...PHASES);
const slots = [];
for (let i = 0; i < maxSlots; i++) slots.push(slot(i));
const health = healthLoop();
for (let i = 0; i < PHASES.length && !stopping; i++) {
	phaseIdx = i;
	phaseStart = Date.now();
	console.log(`phase ${i}: ${PHASES[i]} concurrent matches/runner for ${PHASE_SEC}s`);
	const end = phaseStart + PHASE_SEC * 1000;
	while (Date.now() < end && !stopping) await sleep(1000);
}
inDrain = true;
const drainEnd = Date.now() + DRAIN_SEC * 1000;
while (openConns > 0 && Date.now() < drainEnd) await sleep(500);
stopping = true;
await Promise.race([Promise.allSettled(slots), sleep(5000)]);
const summary = summarize();
fs.writeFileSync(OUT, JSON.stringify(summary, null, 1));
fs.writeFileSync(OUT.replace(/\.json$/, "") + ".samples.json", JSON.stringify(phases.map((p) => p.lat))); // raw latencies for cross-runner merging
console.log(JSON.stringify(summary.phases.map((p) => ({ phase: p.phase, matches: p.matches, errors: p.errors, quota: p.quota_errors })), null, 1));
await Promise.race([health, sleep(1000)]);
process.exit(0);
