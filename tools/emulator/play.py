#!/usr/bin/env python3
"""Plays the test APK (the one with probe.gd inside) with real touches and checks what happens.

  play.py SCENARIO OUT_DIR              on the phone that adb sees (run.sh prepares it)
  play.py SCENARIO OUT_DIR --desktop DIR   on this computer: DIR holds the exported game and a release engine named "game"

The probe tells where the buttons and cards are, so the same scenario works on every screen size.
"""
import json, os, random, re, shutil, subprocess, sys, time

PKG = "ir.hirtashk.game"
SLOW = float(os.environ.get("SLOW", "1"))  # software graphics are slow; every waiting limit is multiplied by this


class Phone:
	def sh(self, *cmd, limit=60):
		try:
			return subprocess.run(["adb", "shell", *cmd], capture_output=True, text=True, timeout=limit).stdout.replace("\r", "")
		except subprocess.TimeoutExpired:
			return ""

	def read(self, name): return self.sh("cat", f"/data/data/{PKG}/files/{name}")
	def tap(self, x, y): self.sh("input", "tap", str(x), str(y))
	def drag(self, a, b, ms=450): self.sh("input", "swipe", *map(str, (*a, *b, ms)))
	def back(self): self.sh("input", "keyevent", "KEYCODE_BACK")
	def alive(self):
		for _ in range(3):  # a very slow phone sometimes answers with nothing
			pid = self.sh("pidof", PKG).strip()
			if pid:
				return pid
			time.sleep(0.7)
		return ""
	def stop(self): self.sh("am", "force-stop", PKG)
	def crashed(self): return PKG in self.sh("logcat", "-b", "crash", "-d")

	def start(self):
		if not self.alive():
			self.sh("rm", "-f", f"/data/data/{PKG}/files/probe.json")  # the last report of the closed game must not be believed
		self.sh("monkey", "-p", PKG, "-c", "android.intent.category.LAUNCHER", "1")

	def front(self):
		return PKG in "".join(l for l in self.sh("dumpsys", "activity", "activities").splitlines() if "ResumedActivity" in l)

	def picture(self, path):
		with open(path, "wb") as f:
			try:
				subprocess.run(["adb", "exec-out", "screencap", "-p"], stdout=f, timeout=60)
			except subprocess.TimeoutExpired:
				pass

	def bare(self):
		"""Share of the screen where nothing was drawn (the clear colour of project.godot)."""
		try:
			raw = subprocess.run(["adb", "exec-out", "screencap"], capture_output=True, timeout=60).stdout
		except subprocess.TimeoutExpired:
			return 0.0
		return raw.count(bytes((13, 11, 41, 255))) * 4 / max(len(raw), 1)

	def net(self, on):
		for radio in ("wifi", "data"):
			self.sh("svc", radio, "enable" if on else "disable")

	def memory(self):
		m = re.search(r"TOTAL(?: PSS)?:?\s+(\d+)", self.sh("dumpsys", "meminfo", PKG))
		return int(m.group(1)) // 1024 if m else 0


class Desktop(Phone):
	"""The same game in a window under Xvfb, to try a scenario without a phone."""
	def __init__(self, folder):
		self.folder, self.proc = folder, None
		self.home = os.path.join(folder, "home")
		shutil.rmtree(self.home, ignore_errors=True)

	def files(self):
		for d, _, names in os.walk(self.home):
			if "probe.json" in names or "save.json" in names:
				return d
		return self.home

	def sh(self, *cmd, limit=60): return ""
	def x(self, *cmd): subprocess.run(["xdotool", *map(str, cmd)], capture_output=True)

	def read(self, name):
		try:
			return open(os.path.join(self.files(), name), encoding="utf8").read()
		except OSError:
			return ""

	def tap(self, x, y): self.x("mousemove", x, y, "sleep", 0.05, "mousedown", 1, "sleep", 0.08, "mouseup", 1)

	def drag(self, a, b, ms=450):
		steps = 12
		self.x("mousemove", *a, "sleep", 0.05, "mousedown", 1)
		for i in range(1, steps + 1):
			self.x("mousemove", a[0] + (b[0] - a[0]) * i // steps, a[1] + (b[1] - a[1]) * i // steps, "sleep", ms / 1000 / steps)
		self.x("sleep", 0.1, "mouseup", 1)

	def back(self): open(os.path.join(self.files(), "probe_back"), "w").close()
	def alive(self): return "1" if self.proc and self.proc.poll() is None else ""
	def front(self): return bool(self.alive())
	def crashed(self): return self.proc.poll() not in (None, 0)
	def net(self, on): pass
	def memory(self): return 0
	def bare(self): return 0.0
	def picture(self, path): subprocess.run(["import", "-window", "root", path], capture_output=True)

	def stop(self):
		if self.proc:
			self.proc.kill()
			self.proc.wait()

	def start(self):
		if not self.alive():
			if os.path.exists(old := os.path.join(self.files(), "probe.json")):
				os.remove(old)
			log = open(os.path.join(self.folder, "log.txt"), "a")
			self.proc = subprocess.Popen(["./game", "--rendering-driver", "opengl3", "--resolution", os.environ.get("SIZE", "720x1600"), "--position", "0,0"],
				cwd=self.folder, env={**os.environ, "XDG_DATA_HOME": self.home}, stdout=log, stderr=log)


class Game:
	def __init__(self, phone, out):
		self.p, self.out, self.shots, self.bad, self.done = phone, out, 0, [], []
		os.makedirs(out, exist_ok=True)
		self.t0 = time.time()

	# --- reporting
	def say(self, text): print(f"[{time.time() - self.t0:6.0f}s] {text}", flush=True)

	def fail(self, text):
		self.bad.append(text)
		self.say("FAIL " + text)
		print(f"::error::{text}", flush=True)
		self.shot("FAIL")

	def check(self, ok, text):
		if ok:
			self.done.append(text)
			self.say("ok   " + text)
		else:
			self.fail(text)
		return ok

	def shot(self, name):
		self.shots += 1
		self.p.picture(os.path.join(self.out, f"{self.shots:03d}_{name}.png"))
		if name != "FAIL" and self.p.bare() > 0.03:
			time.sleep(0.3 * SLOW)  # the very first frame of a page may be empty
			bare = self.p.bare()
			if bare > 0.03:
				self.fail(f"{name}: {bare:.0%} of the screen is not drawn")

	# --- looking
	def state(self):
		for _ in range(4):
			try:
				return json.loads(self.p.read("probe.json"))
			except ValueError:
				time.sleep(0.2)
		return {"n": -1, "scene": "", "buttons": [], "board": {}, "save": {}, "size": [0, 0], "nodes": 0, "orphans": 0}

	def until(self, test, secs):
		"""The first state for which test(state) is true, or None."""
		end = time.time() + secs * SLOW
		while time.time() < end:
			s = self.state()
			if test(s):
				return s
			time.sleep(0.25)
		return None

	def scene(self, *names, secs=30): return self.until(lambda s: s["scene"] in names, secs)

	@staticmethod
	def find(s, name): return next((b for b in s["buttons"] if b["name"] == name and b["on"]), None)

	def ready(self, name, secs=15):
		"""The button when it can be touched and has stopped moving."""
		last, seen = [None], [None]
		def still(s):
			if s["n"] == seen[0]:
				return False  # the same look twice says nothing about moving
			seen[0] = s["n"]
			b = self.find(s, name)
			same = b and last[0] and abs(b["x"] - last[0]["x"]) + abs(b["y"] - last[0]["y"]) < 4
			last[0] = b
			return same
		s = self.until(still, secs)
		return self.find(s, name) if s else None

	def fresh(self, looks=2, secs=5):
		"""Waits until the game has looked at itself again. A slow phone draws 1 or 2 frames a second: without this the
		next step would trust the page from before the touch, and touch what lies under a window that just closed."""
		n = self.state()["n"]
		self.until(lambda s: s["n"] >= n + looks or s["n"] < n, secs)

	# --- touching
	def press(self, name, secs=15, must=True):
		b = self.ready(name, secs)
		if b:
			self.p.tap(b["x"], b["y"])
			self.fresh()
		elif must:
			self.fail(f"no button {name} on {self.state()['scene']}")
		return bool(b)

	def back(self, wait=1.0):
		self.p.back()
		time.sleep(wait * SLOW)
		self.fresh()

	# --- things every scenario needs
	def start(self, secs=60):
		self.p.start()
		return self.until(lambda s: s["n"] > 0 and s["scene"] not in ("", "Launch"), secs)

	def restart(self):
		self.p.stop()
		time.sleep(1)
		return self.start()

	def skip_intro(self):
		"""Fresh game: back out of the prologue and the tutorial, to the home page."""
		if self.scene("Prologue", secs=60):
			time.sleep(1.5 * SLOW)
			self.back()
		if self.scene("Tutorial", secs=30):
			time.sleep(3 * SLOW)
			self.back()
		return self.home()

	def home(self, secs=60):
		"""The home page with nothing open on it; takes the daily gift on the way."""
		end, idle, last_n = time.time() + secs * SLOW, 0, None
		while time.time() < end:
			s = self.state()
			if s["n"] == last_n and self.p.alive():  # nothing new was drawn: patience counts looks, not seconds
				time.sleep(0.2)
				continue
			last_n = s["n"]
			if not self.p.alive() and not self.p.crashed():
				self.start()  # one "back" too many closed it
			elif s["scene"] == "MainMenu":
				if self.find(s, "ClaimButton"):
					self.press("ClaimButton", 5, False)
				elif self.find(s, "BattleButton"):
					return s
				elif idle >= 6:
					self.back()
					idle = 0
				idle += 1
			elif s["scene"] and s["scene"] != "Launch":
				idle += 1
				if idle >= 8:
					self.back(1.5)
					yes = next((b for b in self.state()["buttons"] if "RetreatDialog" in b["path"] and b["text"] == "بله"), None)
					if yes:  # in a match "back" asks "retreat?"
						self.p.tap(yes["x"], yes["y"])
					idle = 0
			time.sleep(0.4)
		self.fail(f"could not get back to the home page from {self.state()['scene']}")
		return None

	def look(self, name):
		"""Picture of a page that has settled, and nothing may stick out of the screen."""
		time.sleep(1.5 * SLOW)
		self.shot(name)
		first, second = ({(b["path"], b["text"]) for b in self.state()["buttons"] if b["out"]} for _ in range(2) if not time.sleep(0.8))
		out = first & second
		self.check(not out, f"{name}: every button is inside the screen" + (f" {sorted(out)[:3]}" if out else ""))

	def battle(self, name, turns=8, on_turn=None):
		"""Plays a whole match by dragging cards. Returns the board state with the result, or None."""
		b = self.until(lambda s: s["board"].get("hand") and not s["board"]["busy"], 60)
		if not self.check(b, f"{name}: the match started"):
			return None
		landed = tried = 0
		for _ in range(turns):
			s = self.until(lambda s: s["board"].get("result") or (s["board"].get("hand") is not None and s["board"] and not s["board"]["busy"] and s["board"]["phase"] == "action" and self.find(s, "EndTurnButton")), 100)
			if not s:
				self.fail(f"{name}: stuck in turn {self.state()['board'].get('turn')}")
				return None
			board = s["board"]
			if board["result"]:
				break
			turn = board["turn"]
			if on_turn:
				on_turn(turn)
			for _ in range(3):
				self.fresh()  # the hand is still closing the gap of the last card; an old place misses the card
				board = self.state()["board"]
				card = next(((c, l) for c in board.get("hand", []) for l, ok in enumerate(c["fits"]) if ok), None)
				if not card or board.get("turn") != turn:
					break
				before = board["played"]
				tried += 1
				self.p.drag(card[0]["at"], board["lanes"][card[1]])
				if self.until(lambda s: s["board"].get("played", 0) > before, 4):
					landed += 1
			if turn in (2, 5):
				self.shot(f"{name}_turn{turn}")
			self.press("EndTurnButton", 10, False)
			if not self.until(lambda s: s["board"].get("result") or s["board"].get("turn", 0) > turn or s["board"].get("phase") == "ended", 100):
				self.fail(f"{name}: turn {turn} never ended")
				return None
		s = self.until(lambda s: s["board"].get("result"), 60)
		self.check(s, f"{name}: the match reached its result")
		self.check(tried and landed >= tried * 0.6, f"{name}: dragged cards land ({landed} of {tried})")
		time.sleep(5 * SLOW)
		self.shot(f"{name}_result")
		return s["board"] if s else None

	def open_battle(self, mode):
		self.home()
		title = {"Story": "داستانی", "Offline": "ربات", "Online": "آنلاین"}[mode]
		for _ in range(3):  # a page that is still sliding in may swallow the first touch
			self.press("Mode" + mode)
			if self.until(lambda s: title in (self.find(s, "BattleButton") or {"text": ""})["text"], 4):
				break
			self.home()  # the touch landed on something else
		self.press("BattleButton")


# ---------------------------------------------------------------- scenarios

def first_steps(g):
	"""A new player who skips nothing: the whole prologue, the whole tutorial, the first story battle and its pack."""
	g.start()
	if not g.check(g.scene("Prologue", secs=60), "a new game opens with the prologue"):
		return
	w, h = g.state()["size"]
	for i in range(80):
		s = g.state()
		if s["scene"] != "Prologue":
			break
		if i % 9 == 4:
			g.shot("prologue")
		if g.find(s, "StartButton"):
			g.press("StartButton", 5, False)
			g.scene("Tutorial", secs=6)
		else:
			g.p.tap(w // 2, h // 2)
			time.sleep(0.5)
	if not g.check(g.scene("Tutorial"), "touching through the prologue leads to the tutorial"):
		return
	g.until(lambda s: s["board"].get("hand"), 30)
	time.sleep(3 * SLOW)
	g.shot("tutorial")
	for _ in range(60):
		s = g.state()
		if s["board"].get("result") or s["scene"] != "Tutorial":
			break
		if g.find(s, "NextButton"):
			g.press("NextButton", 4, False)
			time.sleep(0.8)
			continue
		board = s["board"]
		if board.get("busy") or board.get("phase") != "action":
			time.sleep(0.5)
			continue
		card = next(((c, l) for c in board["hand"] for l, ok in enumerate(c["fits"]) if ok), None)
		if card and board["played"] == 0:
			g.p.drag(card[0]["at"], board["lanes"][card[1]])
			time.sleep(1.2)
		else:
			g.press("EndTurnButton", 6, False)
			time.sleep(1.5)
	g.check(g.until(lambda s: s["save"].get("tutorial"), 20), "the tutorial can be finished")
	time.sleep(5 * SLOW)
	g.shot("tutorial_end")
	g.home()
	g.look("home")
	story(g)


def story(g):
	"""First khan from the map, then the pack it gives (if won)."""
	g.open_battle("Story")
	if not g.check(g.scene("StoryMap", "Prologue"), "the story map opens"):
		return
	time.sleep(2 * SLOW)
	g.look("story_map")
	for _ in range(14):
		s = g.state()
		if s["scene"] == "Board":
			break
		for name in ("FightButton", "SkipButton", "Khan1"):
			if g.find(s, name):
				g.press(name, 4, False)
				break
		else:
			w, h = s["size"]
			g.p.tap(w // 2, int(h * 0.8))  # a talk before the battle
		time.sleep(1.2 * SLOW)
	won = g.battle("story")
	if won is None:
		return
	g.home()
	g.look("home_after_story")
	packs = g.state()["save"].get("packs", 0)
	g.say(f"winner {won['winner']}, packs {packs}")
	if won["winner"] == 0:
		g.check(packs >= 1, "a won battle leaves a pack on the home page")


PAGES = ["MenuTales", "MenuFriends", "MenuHall", "MenuPath", "MenuBook", "MenuLeaderboard", "MenuChests", "MenuSettings", "MenuAccount", "MenuContact", "MenuAbout"]


def pages(g):
	"""Every page, opened by its own button and closed with the phone's back key."""
	g.start()
	g.skip_intro()
	g.look("home")
	for name in ("CardsTab", "ShopTab"):
		if g.press(name, 10, False):
			time.sleep(1.5 * SLOW)
			g.look(name)
	g.press("HomeTab", 10, False)
	g.home()
	for name in ("MissionsButton", "PuzzleButton"):
		g.press(name)
		time.sleep(3 * SLOW)
		g.look(name)
		g.back(1.5)
		if name == "PuzzleButton":
			yes = lambda s: next((b for b in s["buttons"] if b["on"] and b["text"] == "بله"), None)
			s = g.until(yes, 8)
			if g.check(s, "back in the puzzle asks before leaving"):
				g.p.tap(yes(s)["x"], yes(s)["y"])
			else:
				g.say(str([(b["name"], b["text"], b["on"]) for b in g.state()["buttons"]]))
		g.home()
	for name in PAGES:
		g.press("MenuButton")
		time.sleep(0.8 * SLOW)
		if name == PAGES[0]:
			g.look("menu")
		if not g.press(name):
			g.home()
			continue
		s = g.until(lambda s: s["scene"] not in ("MainMenu", ""), 20)
		g.check(s, f"{name} opens a page")
		g.look(name)
		g.back(1.5)
		g.check(g.scene("MainMenu", secs=15), f"back leaves {name}")
		g.home()


def offline(g):
	"""No internet from the very first start: everything but online play works, and online says why."""
	g.p.net(False)
	time.sleep(4)
	g.start()
	g.check(g.skip_intro(), "the game starts without internet")
	g.look("home")
	g.open_battle("Online")
	g.check(g.scene("Matchmaking", secs=20), "online play opens without internet")
	time.sleep(14 * SLOW)
	g.look("online_without_net")
	g.back(1.5)
	g.home()
	for name in ("MenuLeaderboard", "MenuAccount", "MenuFriends"):
		g.press("MenuButton")
		time.sleep(0.8 * SLOW)
		g.press(name)
		time.sleep(8 * SLOW)
		g.look(name + "_without_net")
		g.back(1.5)
		g.home()
	g.open_battle("Offline")
	g.battle("offline")
	g.home()
	g.p.net(True)
	time.sleep(15)
	g.press("MenuButton")
	time.sleep(0.8 * SLOW)
	g.press("MenuLeaderboard")
	time.sleep(10 * SLOW)
	g.look("league_after_net_is_back")


def online(g):
	"""One rated match on the real server; the network is cut in turn 2 and the game goes to the background in turn 4."""
	g.start()
	g.skip_intro()
	g.open_battle("Online")
	g.scene("Matchmaking", secs=20)
	g.look("searching")
	if not g.check(g.scene("Board", secs=60), "an online opponent is found"):
		return

	def trouble(turn):
		if turn == 2:
			g.p.net(False)
			time.sleep(9)
			g.shot("cut")
			g.p.net(True)
			g.check(g.until(lambda s: s["board"] and not s["board"]["busy"], 40), "the match goes on after a network cut")
			time.sleep(6)
		elif turn == 4:
			g.p.sh("input", "keyevent", "KEYCODE_HOME")
			time.sleep(6)
			g.p.start()
			time.sleep(3 * SLOW)
			g.shot("from_background")
	g.battle("online", on_turn=trouble)
	g.home()
	g.look("home_after_online")


def interrupted(g):
	"""Everything that can happen to a game in the middle of a match."""
	g.start()
	g.skip_intro()
	before = g.state()["save"]
	g.open_battle("Offline")

	def step(name, *cmds, wait=5):
		for c in cmds:
			g.p.sh(*c)
			time.sleep(1)
		time.sleep(wait * SLOW)
		if not g.p.front():
			g.p.start()
			time.sleep(3 * SLOW)
		n = g.state()["n"]
		g.shot(name)
		g.check(g.until(lambda s: s["n"] > n and s["board"], 25), f"the match is alive after: {name}")

	def trouble(turn):
		key = lambda k: ("input", "keyevent", k)
		if turn == 1:
			step("home button", key("KEYCODE_HOME"))
			step("recent apps", key("KEYCODE_APP_SWITCH"), key("KEYCODE_APP_SWITCH"))
		elif turn == 2:
			step("screen lock", key("KEYCODE_SLEEP"), ("sleep", "5"), key("KEYCODE_WAKEUP"), ("wm", "dismiss-keyguard"), key("KEYCODE_MENU"))
			subprocess.run(["adb", "emu", "gsm", "call", "5551234"], capture_output=True, timeout=30)
			time.sleep(5)
			g.shot("ringing")
			subprocess.run(["adb", "emu", "gsm", "cancel", "5551234"], capture_output=True, timeout=30)
			step("phone call")
		elif turn == 3:
			step("turned phone", ("settings", "put", "system", "accelerometer_rotation", "0"), ("settings", "put", "system", "user_rotation", "1"))
			g.p.sh("settings", "put", "system", "user_rotation", "0")
			step("dark mode", ("cmd", "uimode", "night", "yes"))
		elif turn == 4:
			step("big letters", ("settings", "put", "system", "font_scale", "1.3"))
			step("low memory", ("am", "send-trim-memory", PKG, "RUNNING_CRITICAL"))
		elif turn == 5:
			step("notification shade", ("cmd", "statusbar", "expand-notifications"), ("cmd", "statusbar", "collapse"))
			step("battery saver", ("dumpsys", "battery", "unplug"), ("settings", "put", "global", "low_power", "1"))
	g.battle("interrupted", on_turn=trouble)
	# locked and opened again within a second: the drawing surface goes away and comes back at once
	g.home()
	n = g.state()["n"]
	for k in ("KEYCODE_SLEEP", "KEYCODE_WAKEUP", "KEYCODE_MENU"):
		g.p.sh("input", "keyevent", k)
		time.sleep(0.6)
	time.sleep(6 * SLOW)
	g.shot("quick_lock")
	if not g.check(g.until(lambda s: s["n"] > n + 5, 25), "the game draws again after a quick lock and unlock"):
		g.restart()
	g.home()
	had = g.state()["save"]
	g.check(had.get("coins", 0) >= before.get("coins", 0) and had.get("cards", 0) >= before.get("cards", 0), "nothing is lost in the save")
	# the phone kills the game in the background, then the player forces it to stop in the middle of a match
	g.p.sh("input", "keyevent", "KEYCODE_HOME")
	time.sleep(4)
	g.p.sh("am", "kill", PKG)
	time.sleep(2)
	g.start()
	g.home()
	g.check(g.state()["save"].get("coins") == had.get("coins"), "same save after the phone killed the game")
	g.open_battle("Offline")
	g.until(lambda s: s["board"].get("hand"), 40)
	g.restart()
	g.home()
	g.look("after_force_stop")
	g.check(g.state()["save"].get("cards") == had.get("cards"), "same cards after a forced stop in a match")


def days(g):
	"""The phone's date is moved forward and backward without internet. The game keeps its own clock: no extra gifts, nothing lost."""
	g.p.net(False)
	g.p.sh("settings", "put", "global", "auto_time", "0")
	g.start()
	g.skip_intro()
	g.until(lambda s: g.find(s, "ClaimButton") or s["save"].get("login", -1) >= 0, 10)
	g.home()
	first = g.state()["save"]
	g.check(first.get("login", -1) >= 0, f"the first daily gift is taken {first}")
	now = int(g.p.sh("date", "+%s").strip() or time.time())
	for days_on, name in ((1, "one_day_forward"), (-3, "three_days_back"), (40, "forty_days_forward"), (0, "date_is_right_again")):
		g.p.stop()
		g.p.sh("date", "@" + str(now + days_on * 86400))
		g.p.sh("am", "broadcast", "-a", "android.intent.action.TIME_SET")
		g.start()
		g.home()
		time.sleep(1)
		g.look(name)
		save = g.state()["save"]
		g.check(all(save.get(k) == first.get(k) for k in ("coins", "gems", "cards", "login")), f"{name}: no free gift and nothing lost")
	g.p.net(True)
	time.sleep(15)
	g.home()
	g.check(g.state()["save"].get("coins", 0) >= first.get("coins", 0), "internet is back: nothing lost")


SKIP = re.compile(r"Quit|Restore|Mail|Email|Phone|Call|Site|Link|Privacy|Google|Buy|Sku|Rate|Share|Copy|Delete|Send")


def monkey(g):
	"""Random touches for a few minutes. The game may never crash, leave the screen or trap the player."""
	seed = int(os.environ.get("SEED") or time.time())
	secs = int(os.environ.get("MONKEY_SECS", "480"))
	dice = random.Random(seed)
	g.say(f"seed {seed}, {secs} s")
	g.p.net(False)  # no random matches and accounts on the real server
	g.start()
	g.skip_intro()
	start_mb, end, seen, i, last_n, moved = g.p.memory(), time.time() + secs, {}, 0, -1, time.time()
	trail = []
	while time.time() < end:
		i += 1
		s = g.state()
		if s["n"] != last_n:
			last_n, moved = s["n"], time.time()
		if not g.p.alive():
			if g.p.crashed() or trail and trail[-1] == "reopened":
				g.fail(f"the game died after: {trail[-6:]}")
				return
			trail.append("reopened")  # the random finger said yes to "leave the game?"
			g.start()
			moved = time.time()
			continue
		if time.time() - moved > 25 * SLOW and g.p.front():
			g.fail(f"the game froze on {s['scene']} after: {trail[-6:]}")
			return
		if not g.p.front():
			g.p.start()
			time.sleep(2)
			moved = time.time()
			continue
		w, h = s["size"]
		if not w:
			time.sleep(1)
			continue
		seen[s["scene"]] = seen.get(s["scene"], 0) + 1
		roll, can = dice.random(), [b for b in s["buttons"] if b["on"] and not SKIP.search(b["name"])]
		hand = s["board"].get("hand") or []
		if roll < 0.12:
			trail.append("back")
			g.p.back()
		elif roll < 0.42 and hand:
			c = dice.choice(hand)
			trail.append(f"card {c['uid']}")
			g.p.drag(c["at"], dice.choice(s["board"]["lanes"]), dice.choice([120, 300, 700]))
		elif roll < 0.55:
			a, b = [(dice.randrange(w), dice.randrange(h // 10, h * 9 // 10)) for _ in range(2)]
			trail.append(f"swipe {a} {b}")
			g.p.drag(a, b, dice.choice([80, 250, 600]))
		elif roll < 0.68 or not can:
			at = (dice.randrange(w), dice.randrange(h // 20, h * 19 // 20))
			trail.append(f"tap {at}")
			g.p.tap(*at)
		else:
			b = dice.choice(can)
			trail.append(f"{s['scene']}/{b['name']}")
			g.p.tap(b["x"], b["y"])
			if dice.random() < 0.2:
				g.p.tap(b["x"], b["y"])  # impatient double touch
		if i % 60 == 0:
			g.shot("monkey")
	open(os.path.join(g.out, "trail.txt"), "w", encoding="utf8").write("\n".join(trail))
	g.say(f"{i} touches, pages {seen}")
	g.check(len(seen) >= 5, "random touches reached at least 5 pages")
	g.check(g.home(90), "home can be reached after all that")
	g.look("home_after_monkey")
	s, now_mb = g.state(), g.p.memory()
	g.check(s["save"].get("cards", 0) >= 12, "the save is still healthy")
	g.say(f"memory {start_mb} -> {now_mb} MB, nodes {s['nodes']}, orphans {s['orphans']}")
	g.check(start_mb == 0 or now_mb < start_mb + 350, f"memory does not keep growing ({start_mb} -> {now_mb} MB)")


def bounce(g):
	"""Out of the game and back at once, many times: Android may take the drawing surface away and never give it back."""
	g.start()
	g.skip_intro()
	recents, home = "input keyevent 187", "input keyevent 3"
	back = f"monkey -p {PKG} -c android.intent.category.LAUNCHER 1"
	ways = [f"{a}; sleep {gap}; {b}" for gap in (0, 0.2, 0.5, 0.9) for a, b in ((recents, recents), (home, back))]
	ways += ["input keyevent 187 187", "input keyevent 26 224 82"]
	frozen, times = [], int(os.environ.get("BOUNCES", "40"))
	for i in range(times):
		way = ways[i % len(ways)]
		g.p.sh(way)
		time.sleep(3 * SLOW)
		if not g.p.front():
			g.p.start()
			time.sleep(2 * SLOW)
		n = g.state()["n"]
		if g.until(lambda s: s["n"] > n + 3, 12):
			continue
		if not g.p.front():
			g.say(f"{i}: something else is in front")
			continue
		frozen.append(way)
		g.say(f"{i}: FROZEN after: {way}")
		g.shot(f"frozen_{i}")
		with open(os.path.join(g.out, f"frozen_{i}.txt"), "w", encoding="utf8") as f:
			f.write(g.p.sh("debuggerd", "-j", g.p.alive()) + g.p.sh("dumpsys", "SurfaceFlinger", "--list"))
		g.p.sh("input", "keyevent", "3")
		time.sleep(4)
		g.p.start()
		if not g.until(lambda s: s["n"] > n + 3, 15):
			g.restart()
	g.check(not frozen, f"the picture never freezes ({len(frozen)} of {times} times out and back)")


def art(g):
	"""The small APK: the other paintings are downloaded while playing, with the net cut and the game closed half way."""
	folder = f"/data/data/{PKG}/files/art"
	whole = json.load(open(os.path.join(os.path.dirname(__file__), "../../assets/art_packs.json"), encoding="utf8"))["parts"]
	def here():
		rows = [l.split() for l in g.p.sh(f"stat -c '%s %n' {folder}/*.pck").splitlines() if l.strip()]
		return {os.path.basename(r[1]): int(r[0]) for r in rows if len(r) == 2}
	def settings():
		g.home()
		g.press("MenuButton")
		time.sleep(0.8 * SLOW)
		g.press("MenuSettings")
		time.sleep(1.5 * SLOW)
	g.start()
	g.skip_intro()
	g.check(not here(), "nothing is downloaded before the player asks")
	settings()
	g.look("settings_before")
	g.press("ArtRow")
	g.check(g.until(lambda s: len(here()) >= 1, 60), "the first part arrives")
	g.look("settings_busy")
	g.p.net(False)
	time.sleep(5)
	g.say(f"net cut with {len(here())} parts here")
	g.home()
	g.open_battle("Offline")
	g.battle("offline_half_way")
	g.p.net(True)
	g.restart()
	g.home()
	def done(): return here() == {p["file"]: p["bytes"] for p in whole}
	g.check(g.until(lambda s: done(), 240), f"all {len(whole)} parts are here after the net came back and a restart")
	g.say(f"{len(here())} parts, {sum(here().values())} bytes")
	g.restart()
	settings()
	g.check(not g.find(g.state(), "ArtRow"), "the download row is gone")
	g.look("settings_after")
	g.home()
	g.press("CardsTab")
	g.look("cards_after")


SCENARIOS = {f.__name__: f for f in (first_steps, pages, offline, online, interrupted, bounce, days, monkey, art)}


def main():
	name, out = sys.argv[1], sys.argv[2]
	phone = Desktop(os.path.abspath(sys.argv[4])) if "--desktop" in sys.argv else Phone()
	g = Game(phone, out)
	try:
		SCENARIOS[name](g)
	except Exception as e:  # a hole in the scenario must not hide what was found before it
		import traceback
		traceback.print_exc()
		g.fail(f"scenario stopped: {type(e).__name__} {e}")
	g.check(phone.alive(), "the game is still running at the end")
	if "--desktop" in sys.argv:
		phone.stop()
	g.say(f"{name}: {len(g.done)} checks ok, {len(g.bad)} failed")
	with open(os.path.join(out, "summary.md"), "w", encoding="utf8") as f:
		f.write(f"### {name} ({os.environ.get('LABEL', '')}): {len(g.done)} ok, {len(g.bad)} failed\n" + "".join(f"- ❌ {b}\n" for b in g.bad))
	sys.exit(1 if g.bad else 0)


main()
