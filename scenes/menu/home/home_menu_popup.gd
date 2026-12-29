class_name HomeMenuPopup
extends HomePopup
## پنجره‌ی منو: کاشی‌های نقاشی‌دار (قصه‌ها، دوستان، تالار، ...) و دکمه‌های کوچک (تنظیمات، حساب، خروج، ...).

signal open_wanted(scene_path: String)
signal quit_wanted

var _tiles: Dictionary = {}
var _art: ArtWarmup


func _init() -> void:
	super("MenuPopup")
	box.add_child(HomeUi.heading(tr("HOME_MENU_TITLE")))
	_build_tiles()
	_build_buttons()


## وضعیت هر کاشی: قصه‌ی نخوانده، جایزه‌ی آماده‌ی راه، دفتر یاد و بسته‌ها.
func open(save: SaveData, t: int, profile: Dictionary, chest_ready: bool) -> void:
	var unread: bool = Tales.has_unread(save.missions, TaleBook.total())
	var walk: Dictionary = MonthPath.state(save.missions, save.player, t)
	var gifts: int = HeroBook.ready_count(HeroBook.state(save.missions), BookScreen.heroes())
	var news: Dictionary = {
		"MenuTales": [unread, tr("TALES_READY_SHORT") if unread else TalesScreen.unlock_text(save.missions)],
		"MenuPath": [SeasonPass.all_ready(save.player, walk) > 0, PathScreen.subtitle(walk, save.player)],
		"MenuBook": [gifts > 0, tr("PATH_READY_FMT") % Fa.digits(gifts) if gifts > 0 else ""],
		"MenuChests": [chest_ready, tr("CHESTS_READY") if chest_ready else ""],
	}
	if not profile.is_empty():
		var rank: String = League.RANKS[League.index_of(int(profile["rating"]))]["id"]
		(_tiles["MenuLeaderboard"] as MenuTile).set_figure(LeagueCard.medal_art(rank))
		(_tiles["MenuLeaderboard"] as MenuTile).set_status(tr("LEAGUE_" + rank.to_upper()))
	for id: String in news:
		var tile: MenuTile = _tiles[id]
		tile.set_ready(news[id][0])
		tile.set_status(news[id][1])
		(tile.get_node("Dot") as Control).visible = news[id][0]
	show()
	if _art == null: # نقاشی‌ها بار اول در پس‌زمینه خوانده می‌شوند، نه با هر بار ورود به خانه
		_art = MenuTile.warm(self, _tiles.values())


func show_friend_asks(waiting: bool) -> void:
	((_tiles["MenuFriends"] as MenuTile).get_node("Dot") as Control).visible = waiting


## کاشی‌های نقاشی‌دار منو: قصه‌ها سراسری، بقیه دو به دو.
func _build_tiles() -> void:
	var tales: MenuTile = _add_tile("MenuTales", "TALES_TITLE", "locations/tange_pars.jpg", TalesScreen.PATH, 170.0)
	box.add_child(tales)
	var grid: GridContainer = GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 12)
	box.add_child(grid)
	grid.add_child(_add_tile("MenuFriends", "FRIENDS_TITLE", "locations/zurkhaneh.jpg", FriendsScreen.PATH, 190.0))
	grid.add_child(_add_tile("MenuHall", "HALL_TITLE", "locations/ivan_madain.jpg", HallScreen.PATH, 190.0))
	grid.add_child(_add_tile("MenuPath", "PATH_TITLE", "story/c1_khan_2.jpg", PathScreen.PATH, 190.0))
	grid.add_child(_add_tile("MenuBook", "BOOK_TITLE", "prologue/book.webp", BookScreen.PATH, 190.0))
	grid.add_child(_add_tile("MenuLeaderboard", "HOME_MENU_LEAGUE", "locations/takht_jamshid.jpg", HomeMenu.LEADERBOARD_SCENE, 190.0, LeagueCard.medal_art("clay")))
	grid.add_child(_add_tile("MenuChests", "MENU_CHESTS", "locations/persian_gulf.jpg", HomeMenu.CHESTS_SCENE, 190.0, load(HomeUi.NAV_ICON_DIR + "chests.png")))


func _add_tile(id: String, title: String, art: String, target: String, height: float, figure: Texture2D = null) -> MenuTile:
	var tile: MenuTile = MenuTile.new(TaleReader.ART_DIR + art, title, height, figure)
	tile.name = id
	tile.pressed.connect(open_wanted.emit.bind(target))
	UiMotion.add_press_bounce(tile)
	HomeUi.dot(tile)
	_tiles[id] = tile
	return tile


func _build_buttons() -> void:
	var small: GridContainer = GridContainer.new()
	small.columns = 2
	small.add_theme_constant_override("h_separation", 12)
	small.add_theme_constant_override("v_separation", 10)
	box.add_child(small)
	var items: Array = [
		["MenuSettings", "MENU_SETTINGS", "settings", open_wanted.emit.bind(HomeMenu.SETTINGS_SCENE)],
		["MenuAccount", "MENU_ACCOUNT", "account", open_wanted.emit.bind(HomeMenu.ACCOUNT_SCENE)],
		["MenuContact", "MENU_CONTACT", "mail", open_wanted.emit.bind(HomeMenu.CONTACT_SCENE)],
		["MenuAbout", "HOME_MENU_ABOUT", "tutorial", open_wanted.emit.bind(HomeMenu.ABOUT_SCENE)],
		["MenuQuit", "MENU_QUIT", "quit", quit_wanted.emit],
	]
	for item: Array in items:
		var button: Button = Button.new()
		button.name = item[0]
		button.text = item[1]
		button.icon = load(HomeUi.NAV_ICON_DIR + String(item[2]) + ".png")
		button.add_theme_constant_override("icon_max_width", 34)
		button.add_theme_constant_override("h_separation", 6)
		button.custom_minimum_size = Vector2(0, 74)
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.add_theme_font_size_override("font_size", 26)
		button.pressed.connect(item[3])
		UiMotion.add_press_bounce(button)
		if item[0] == "MenuQuit": # تنها در ردیف خودش، وسط
			button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
			button.custom_minimum_size.x = 240.0
			box.add_child(button)
		else:
			small.add_child(button)
