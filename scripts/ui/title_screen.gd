class_name TitleScreen
extends Control

# 시작 화면. 왼쪽에 메뉴, 오른쪽에 내용. 뒤에서는 게임 세계가 계속 움직인다.

signal play_requested(cfg: Dictionary)
signal resumed

const ERAS: Dictionary = {1: 1950, 2: 1975, 3: 2000, 4: 2020, 5: 2035}
const AI_LEVELS: Array = ["passive", "balanced", "aggressive", "cutthroat"]
const MEDALS: Dictionary = {"gold": Color("#ffc53d"), "silver": Color("#c9d3de"), "bronze": Color("#cf8a55")}

var hud: HudController
var can_resume: bool = false
var page: String = "campaign"
var chapter: int = 1
var picked: String = ""
var album_set: String = "vehicle"
var cfg: Dictionary = {"preset": "balanced", "start_era": 1, "ai_count": 2, "ai_difficulty": "balanced", "perks": []}

var _root: MarginContainer
var _scroll: ScrollContainer


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false


func open(resume: bool, at: String = "") -> void:
	can_resume = resume
	if at != "":
		page = at
	if picked == "":
		for m: Dictionary in Campaign.MISSIONS:
			if not (Career.d["medals"] as Dictionary).has(m["id"]):
				picked = m["id"]
				chapter = int(m["chapter"])
				break
	visible = true
	hud.show_play_ui(false)
	show_page()


func close() -> void:
	visible = false
	hud.show_play_ui(true)
	UiKit.clear(self)


func _go(p: String) -> void:
	page = p
	show_page()


# 낮은 화면에서 아래쪽 메뉴를 골라도 고른 단추가 보이게 한다
func _keep_picked(rail: ScrollContainer) -> void:
	await get_tree().process_frame
	if not is_instance_valid(rail) or rail.get_child_count() == 0:
		return
	for b: Node in rail.get_child(0).get_children():
		if b is Button and (b as Button).theme_type_variation == "On":
			rail.ensure_control_visible(b)


# 보던 자리를 지키며 다시 그린다
func redraw() -> void:
	var at: int = _scroll.scroll_vertical
	show_page()
	await get_tree().process_frame
	_scroll.scroll_vertical = at


func show_page() -> void:
	UiKit.clear(self)
	var s: Vector2 = get_viewport_rect().size
	var tall: bool = s.y > s.x
	var shade := TextureRect.new()
	var g := Gradient.new()
	g.set_color(0, Color(0.02, 0.045, 0.08, 0.97))
	g.set_color(1, Color(0.02, 0.045, 0.08, 0.72 if not tall else 0.94))
	var gt := GradientTexture2D.new()
	gt.gradient = g
	shade.texture = gt
	shade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(shade)
	_root = MarginContainer.new()
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var m: Vector4 = hud._margins()
	for side: Array in [["left", m.x + 10], ["top", m.y + 8], ["right", m.z + 10], ["bottom", m.w + 6]]:
		_root.add_theme_constant_override("margin_" + side[0], int(side[1]))
	add_child(_root)
	var menu: VBoxContainer = _menu(s)
	menu.size_flags_horizontal = Control.SIZE_FILL
	menu.custom_minimum_size.x = 0.0 if tall else (140.0 if s.x < 660.0 else clampf(s.x * 0.24, 184.0, 270.0))
	var body: VBoxContainer = UiKit.col([], 10)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.add_child(body)
	var split: BoxContainer = VBoxContainer.new() if tall else HBoxContainer.new()
	split.add_theme_constant_override("separation", 18)
	if tall:
		split.add_child(menu)
	else:
		var rail := ScrollContainer.new()
		rail.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		rail.custom_minimum_size.x = menu.custom_minimum_size.x
		menu.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		rail.add_child(menu)
		split.add_child(rail)
		_keep_picked.call_deferred(rail)
	split.add_child(scroll)
	_scroll = scroll
	_root.add_child(split)
	match page:
		"campaign": _campaign(body, s)
		"trials": _trials(body)
		"free": _free(body, s)
		"career": _career(body)
		"badges": _badges(body, s)
		"album": _album(body, s)
		"arcade": _arcade(body)
		"settings": _settings(body)


func _menu(s: Vector2) -> VBoxContainer:
	var name_l: Label = UiKit.label(tr("UI_GAME_NAME"), "Title")
	name_l.add_theme_font_size_override("font_size", 26 if s.x > 1000.0 else 21)
	var sub: Label = UiKit.label(tr("UI_TITLE_SUB"), "Dim")
	var who: Label = UiKit.label("Lv.%d  %s" % [Career.level(), Career.rank()], "Strong")
	who.modulate = UiKit.GOLD
	var bar := ProgressBar.new()
	bar.show_percentage = false
	bar.custom_minimum_size.y = 6
	bar.min_value = Career.xp_for(Career.level())
	bar.max_value = Career.xp_for(Career.level() + 1)
	bar.value = int(Career.d["xp"])
	# 눕힌 작은 휴대폰에서는 소개 글을 빼서 오른쪽 카드가 화면 밖으로 밀리지 않게 한다
	var slim: bool = s.x > s.y and s.x < 660.0
	if slim:
		name_l.add_theme_font_size_override("font_size", 16)
		sub.free()
	var items: Array = [name_l, UiKit.col([who, bar], 4)] if slim else [name_l, sub, UiKit.col([who, bar], 4)]
	if can_resume:
		items.append(UiKit.button(tr("UI_RESUME"), func() -> void:
			close()
			resumed.emit(), "Primary", "play"))
	var tabs: Array = []
	for t: Array in [["campaign", "goal"], ["trials", "signal"], ["free", "map"], ["career", "company"], ["badges", "check"], ["album", "save"], ["arcade", "play"], ["settings", "wrench"]]:
		var b: Button = UiKit.button(tr("UI_T_" + String(t[0]).to_upper()), func() -> void: _go(t[0]), "On" if page == t[0] else "", t[1] if s.x > s.y else "")
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT if s.x > s.y else HORIZONTAL_ALIGNMENT_CENTER
		tabs.append(b)
	if s.y > s.x:
		var flow := HFlowContainer.new()
		for b: Button in tabs:
			flow.add_child(b)
		items.append(flow)
	else:
		items.append_array(tabs)
	return UiKit.col(items, 8)


# ===== 캠페인 =====
func _campaign(body: VBoxContainer, s: Vector2) -> void:
	var acts := HFlowContainer.new()
	for c: Dictionary in Campaign.CHAPTERS:
		var done: int = Campaign.MISSIONS.filter(func(m: Dictionary) -> bool: return m["chapter"] == c["id"] and (Career.d["medals"] as Dictionary).has(m["id"])).size()
		acts.add_child(UiKit.button("%s  %d/4" % [Cast.t(c["title"]).get_slice(" · ", 0), done], func() -> void:
			chapter = c["id"]
			picked = ""
			show_page(), "On" if chapter == int(c["id"]) else ""))
	body.add_child(acts)
	var ch: Dictionary = Campaign.CHAPTERS[chapter - 1]
	body.add_child(UiKit.row([UiKit.label(Cast.t(ch["title"]).get_slice(" · ", 1), "Title"), UiKit.label(ch["years"], "Dim")]))
	for m: Dictionary in Campaign.MISSIONS:
		if int(m["chapter"]) != chapter:
			continue
		if picked == "":
			picked = m["id"]
		body.add_child(_mission(m, picked == m["id"]))
	var arc: Dictionary = SideStories.ARCS[chapter - 1]
	body.add_child(UiKit.row([UiKit.label(tr("UI_SIDE_STORY"), "Head"), UiKit.label(Cast.t(arc["name"]), "Title")]))
	if not Career.unlocked(SideStories.MISSIONS[(chapter - 1) * 4]["id"]):
		body.add_child(UiKit.label(tr("UI_SIDE_LOCK"), "Dim", true))
		return
	for m: Dictionary in SideStories.MISSIONS:
		if int(m["chapter"]) == chapter:
			body.add_child(_mission(m, picked == m["id"]))


func _mission(m: Dictionary, wide: bool) -> Control:
	var open_now: bool = Career.unlocked(m["id"])
	var medal: String = Career.medal_of(m["id"])
	var dot := MedalDot.new()
	dot.tone = MEDALS.get(medal, Color(1, 1, 1, 0.14))
	dot.won = medal != ""
	var head: Label = UiKit.label("%d.  %s" % [int(m["part"]) if m.has("part") else Campaign.MISSIONS.find(m) + 1, Cast.t(m["title"])], "Title")
	head.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var tag: Label = UiKit.label("%s · %d" % [Cast.t(Album.LANDS[m["map"]]), ERAS[int(m["era"])]], "Dim")
	var items: Array = [UiKit.row([dot, head, tag], 10)]
	if not open_now:
		items.append(UiKit.label(tr("UI_LOCKED"), "Dim", true))
	elif wide:
		items.append(UiKit.label(Cast.t(m["brief"]), "", true))
		for g: Array in m["goals"]:
			items.append(UiKit.label("·  " + hud.goal_text(g[0], int(g[1]), String(g[2]) if g.size() > 2 else ""), "Dim", true))
		var gold: Label = UiKit.label(tr("UI_GOLD_IN") % [int(m["gold"]), int(m["silver"])], "Dim")
		gold.modulate = UiKit.GOLD
		gold.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var go: Button = UiKit.button(tr("UI_BEGIN"), func() -> void:
			var c: Dictionary = Campaign.config_of(m)
			c["perks"] = _perks_ok()
			play_requested.emit(c), "Primary", "play")
		go.custom_minimum_size.x = 140
		items.append(UiKit.row([gold, go]))
	var card: PanelContainer = UiKit.card(items)
	card.modulate.a = 1.0 if open_now else 0.5
	if open_now and not wide:
		card.gui_input.connect(func(e: InputEvent) -> void:
			if e is InputEventMouseButton and not e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
				picked = m["id"]
				show_page.call_deferred())
		card.mouse_filter = Control.MOUSE_FILTER_PASS
	return card


# ===== 도전 과제 =====
var trial_from: int = 0


func _trials(body: VBoxContainer) -> void:
	var got: Dictionary = Career.d["trials"]
	body.add_child(UiKit.label(tr("UI_TRIALS_B"), "Dim", true))
	body.add_child(UiKit.label(tr("UI_TRIAL_TODAY"), "Head"))
	body.add_child(_trial(Trials.today()))
	if trial_from <= 0:
		trial_from = 1
		while got.has(Trials.id_of(trial_from)):
			trial_from += 1
	var title: Label = UiKit.label(tr("UI_TRIAL_LIST"), "Head")
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var back: Button = UiKit.button("‹", func() -> void:
		trial_from = maxi(1, trial_from - 5)
		show_page())
	back.disabled = trial_from <= 1
	body.add_child(UiKit.row([title, UiKit.label(tr("UI_TRIAL_DONE") % got.size(), "Dim"), back, UiKit.button("›", func() -> void:
		trial_from += 5
		show_page())], 8))
	for n: int in range(trial_from, trial_from + 5):
		body.add_child(_trial(n))


func _trial(n: int) -> Control:
	var m: Dictionary = Trials.make(n)
	var medal: String = Career.d["trials"].get(m["id"], "")
	var dot := MedalDot.new()
	dot.tone = MEDALS.get(medal, Color(1, 1, 1, 0.14))
	dot.won = medal != ""
	var head: Label = UiKit.label(("" if Trials.is_daily(n) else "%d.  " % n) + Cast.t(m["title"]), "Title")
	head.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.clip_text = true
	var items: Array = [UiKit.row([dot, head, UiKit.label(str(ERAS[int(m["era"])]), "Dim")], 10), UiKit.label(Cast.t(m["brief"]), "", true)]
	for g: Array in m["goals"]:
		items.append(UiKit.label("·  " + hud.goal_text(g[0], int(g[1]), String(g[2]) if g.size() > 2 else ""), "Dim", true))
	var gold: Label = UiKit.label(tr("UI_GOLD_IN") % [int(m["gold"]), int(m["silver"])], "Dim")
	gold.modulate = UiKit.GOLD
	gold.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var go: Button = UiKit.button(tr("UI_BEGIN"), func() -> void:
		var c: Dictionary = Campaign.config_of(m)
		c["perks"] = _perks_ok()
		play_requested.emit(c), "Primary", "play")
	go.custom_minimum_size.x = 120
	items.append(UiKit.row([gold, go]))
	return UiKit.card(items)


# 단계가 모자라거나 자리를 넘긴 경영 철학은 빼고 시작한다
func _perks_ok() -> Array:
	return (Career.d["perks"] as Array).filter(func(p: String) -> bool: return Perks.LIST.has(p) and int(Perks.LIST[p]["level"]) <= Career.level()).slice(0, Perks.slots(Career.level()))


# ===== 자유 경영 =====
func _free(body: VBoxContainer, s: Vector2) -> void:
	body.add_child(UiKit.label(tr("UI_FREE_LAND"), "Head"))
	var grid := GridContainer.new()
	grid.columns = 4 if s.x > 900.0 else 2
	for l: String in Album.LANDS:
		var space: bool = Lands.LIST[l]["world"] == "space"
		var locked: bool = space and not _space_open()
		var b: Button = UiKit.button(Cast.t(Album.LANDS[l]) + ("\n" + tr("UI_SPACE_LOCK") if locked else ""), func() -> void:
			cfg["preset"] = l
			if space:
				cfg["start_era"] = 5
			show_page(), "On" if cfg["preset"] == l else "", "", true)
		b.disabled = locked
		b.custom_minimum_size.y = 52
		grid.add_child(b)
	body.add_child(grid)
	body.add_child(UiKit.label(tr("UI_LAND_%s" % String(cfg["preset"]).to_upper()), "Dim", true))
	body.add_child(UiKit.label(tr("UI_FREE_ERA"), "Head"))
	var eras: Array = []
	for e: int in ERAS:
		var b: Button = UiKit.button(str(ERAS[e]), func() -> void:
			cfg["start_era"] = e
			show_page(), "On" if int(cfg["start_era"]) == e else "", "", true)
		b.disabled = Lands.LIST[cfg["preset"]]["world"] == "space" and e < 5
		eras.append(b)
	body.add_child(UiKit.row(eras, 6))
	body.add_child(UiKit.label(tr("UI_FREE_RIVALS"), "Head"))
	var ais: Array = []
	for n: int in range(4):
		ais.append(UiKit.button(str(n), func() -> void:
			cfg["ai_count"] = n
			show_page(), "On" if int(cfg["ai_count"]) == n else "", "", true))
	body.add_child(UiKit.row(ais, 6))
	var lv: Array = []
	for d: String in AI_LEVELS:
		lv.append(UiKit.button(tr("UI_DIFF_" + d.to_upper()), func() -> void:
			cfg["ai_difficulty"] = d
			show_page(), "On" if cfg["ai_difficulty"] == d else "", "", true))
	body.add_child(UiKit.row(lv, 6))
	var go: Button = UiKit.button(tr("UI_BEGIN"), func() -> void:
		var c: Dictionary = cfg.duplicate(true)
		c["seed"] = randi() % 900000 + 100000
		c["perks"] = _perks_ok()
		play_requested.emit(c), "Primary", "play")
	body.add_child(go)


# 우주는 4막을 마치거나 경력 12단계가 되면 자유 경영에서도 열린다
func _space_open() -> bool:
	return Career.level() >= 12 or (Career.d["medals"] as Dictionary).has("m16")


# ===== 경력 =====
func _career(body: VBoxContainer) -> void:
	var lv: int = Career.level()
	body.add_child(UiKit.card([
		UiKit.label("Lv.%d  %s" % [lv, Career.rank()], "Title"),
		UiKit.stat(tr("UI_XP"), "%d / %d" % [int(Career.d["xp"]), Career.xp_for(lv + 1)]),
		UiKit.stat(tr("UI_PLAYTIME"), tr("UI_HOURS") % (float(Career.d["seconds"]) / 3600.0)),
		UiKit.stat(tr("UI_BEST_WORTH"), Msg.money(int(Career.d["best_worth"]))),
		UiKit.stat(tr("UI_T_BADGES"), "%d / %d" % [(Career.d["badges"] as Dictionary).size(), Badges.all().size()]),
		UiKit.stat(tr("UI_T_ALBUM"), "%d / %d" % [(Career.d["cards"] as Dictionary).size(), Album.all().size()])]))
	var slots: int = Perks.slots(lv)
	var on: Array = _perks_ok()
	body.add_child(UiKit.row([UiKit.label(tr("UI_PERKS"), "Title"), UiKit.label("%d / %d" % [on.size(), slots], "Dim")]))
	body.add_child(UiKit.label(tr("UI_PERKS_B"), "Dim", true))
	for id: String in Perks.LIST:
		var p: Dictionary = Perks.LIST[id]
		var have: bool = on.has(id)
		var b: Button = UiKit.button("%s\n%s" % [Cast.t(p["name"]), Cast.t(p["text"]) if lv >= int(p["level"]) else tr("UI_LEVEL_NEED") % int(p["level"])], func() -> void:
			if have:
				on.erase(id)
			elif on.size() < slots:
				on.append(id)
			Career.d["perks"] = on
			Career.save_file()
			show_page(), "On" if have else "", "", true)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.disabled = lv < int(p["level"]) or (not have and on.size() >= slots)
		b.custom_minimum_size.y = 54
		body.add_child(b)


func _badges(body: VBoxContainer, s: Vector2) -> void:
	var got: Dictionary = Career.d["badges"]
	body.add_child(UiKit.row([UiKit.label(tr("UI_T_BADGES"), "Title"), UiKit.label("%d / %d" % [got.size(), Badges.all().size()], "Dim")]))
	var grid := GridContainer.new()
	grid.columns = 3 if s.x > 1000.0 else (2 if s.x > 640.0 else 1)
	for b: Dictionary in Badges.all():
		var have: bool = got.has(b["id"])
		var pic := TextureRect.new()
		pic.texture = UiKit.icon(b["icon"])
		pic.custom_minimum_size = Vector2(26, 26)
		pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		pic.modulate = UiKit.GOLD if have else UiKit.DIM
		var items: Array = [UiKit.label(Cast.t(b["name"]), "Strong", true), UiKit.label(Badges.describe(b), "Dim", true)]
		if not have:
			var bar := ProgressBar.new()
			bar.show_percentage = false
			bar.custom_minimum_size.y = 4
			bar.max_value = float(b["target"])
			bar.value = float(Badges.value(hud.engine, b, Career.d))
			items.append(bar)
		var card: PanelContainer = UiKit.card([UiKit.row([pic, UiKit.col(items, 3)], 10)])
		card.modulate.a = 1.0 if have else 0.72
		grid.add_child(card)
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_child(grid)


func _album(body: VBoxContainer, s: Vector2) -> void:
	var got: Dictionary = Career.d["cards"]
	var tabs := HFlowContainer.new()
	for st: Dictionary in Album.SETS:
		var mine: Array = Album.all().filter(func(c: Dictionary) -> bool: return c["set"] == st["id"])
		var n: int = mine.filter(func(c: Dictionary) -> bool: return got.has(c["id"])).size()
		tabs.add_child(UiKit.button("%s  %d/%d" % [Cast.t(st["name"]), n, mine.size()], func() -> void:
			album_set = st["id"]
			show_page(), "On" if album_set == st["id"] else ""))
	body.add_child(tabs)
	var grid := GridContainer.new()
	grid.columns = 4 if s.x > 1000.0 else (3 if s.x > 700.0 else 2)
	for c: Dictionary in Album.all():
		if c["set"] != album_set:
			continue
		var have: bool = got.has(c["id"])
		var items: Array = []
		if have and c["set"] == "vehicle":
			var ph: VehiclePhoto = VehiclePhoto.of_spec(c["key"], Vector2(120, 78))
			ph.spin = false
			ph.once()
			items.append(ph)
		items.append(UiKit.label(Album.title(c) if have else "?", "Strong", true))
		if have and ResourceLoader.exists("res://scripts/content/lore.gd"):
			items.append(UiKit.label(Cast.t((load("res://scripts/content/lore.gd") as GDScript).get_script_constant_map()["TEXT"].get(c["id"], "")), "", true))
		items.append(UiKit.label(tr("UI_FOUND_IN") % int(got[c["id"]]["year"]) if have else tr("UI_HINT_" + String(c["set"]).to_upper()), "Dim", true))
		var card: PanelContainer = UiKit.card(items)
		card.modulate.a = 1.0 if have else 0.5
		if have and c["set"] == "vehicle":
			card.gui_input.connect(func(e: InputEvent) -> void:
				if e is InputEventMouseButton and not e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
					hud.show_spec(c["key"]))
			card.mouse_filter = Control.MOUSE_FILTER_PASS
		grid.add_child(card)
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_child(grid)


func _arcade(body: VBoxContainer) -> void:
	body.add_child(UiKit.label(tr("UI_T_ARCADE"), "Title"))
	body.add_child(UiKit.label(tr("UI_AR_INTRO"), "Dim", true))
	for g: Dictionary in ArcadeGame.LIST:
		var best: int = int((Career.d["arcade"] as Dictionary).get(g["id"], 0))
		var stars: HBoxContainer = UiKit.row([], 4)
		for i: int in range(4):
			var dot := MedalDot.new()
			dot.won = best >= int(g["tiers"][i])
			dot.tone = [MEDALS["bronze"], MEDALS["silver"], MEDALS["gold"], UiKit.SKY][i]
			stars.add_child(dot)
		var open_now: bool = Career.level() >= int(g["level"])
		var head: Label = UiKit.label(Cast.t(g["name"]), "Title")
		head.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var b: Button = UiKit.button(tr("UI_BEGIN") if open_now else tr("UI_LEVEL_NEED") % int(g["level"]), func() -> void: hud.play_arcade(g["id"]), "Primary", "play")
		b.disabled = not open_now
		body.add_child(UiKit.card([UiKit.row([head, stars]), UiKit.label(Cast.t(g["text"]), "Dim", true), UiKit.stat(tr("UI_AR_BEST"), str(best)), b]))


func _settings(body: VBoxContainer) -> void:
	body.add_child(UiKit.label(tr("UI_T_SETTINGS"), "Title"))
	SettingsView.fill(hud, body)


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED and visible and hud != null:
		show_page.call_deferred()
