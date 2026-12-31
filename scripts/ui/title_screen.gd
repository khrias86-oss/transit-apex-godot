class_name TitleScreen
extends Control

# 시작 화면. 메뉴를 3묶음(플레이·기록·설정)으로 줄이고 내부 탭으로 펼친다.
# 재방문자는 1탭으로 이어 하고, 첫 방문자는 1탭으로 첫 임무에 들어간다(UX-06, UX-12, UX-23, UX-25).

signal play_requested(cfg: Dictionary)
signal resumed
signal carry_requested(mission: String)     # 지금 회사로 다음 편을 잇는다

const ERAS: Dictionary = {1: 1950, 2: 1975, 3: 2000, 4: 2020, 5: 2035}
const AI_LEVELS: Array = ["passive", "balanced", "aggressive", "cutthroat"]
const MEDALS: Dictionary = {"gold": Color("#ffc53d"), "silver": Color("#c9d3de"), "bronze": Color("#cf8a55")}
const GROUPS: Array = [
	{"id": "play", "label": "UI_G_PLAY", "icon": "play", "pages": ["campaign", "trials", "free"]},
	{"id": "record", "label": "UI_G_RECORD", "icon": "company", "pages": ["career", "badges", "album"]},
	{"id": "config", "label": "UI_G_CONFIG", "icon": "wrench", "pages": ["settings", "account"]},
]

var hud: HudController
var can_resume: bool = false
var page: String = "campaign"
var chapter: int = 1
var picked: String = ""
var carry_mode: bool = true                 # 승계 가능 임무에서 '회사 이어서' / '새 판으로' 토글
var album_set: String = "vehicle"
var cfg: Dictionary = {"preset": "balanced", "start_era": 1, "ai_count": 2, "ai_difficulty": "balanced", "perks": []}

var _group_last: Dictionary = {"play": "campaign", "record": "career", "config": "settings"}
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
	_remember_page(page)
	if picked == "":
		_pick_next_mission()
	visible = true
	hud.show_play_ui(false)
	show_page()


func close() -> void:
	visible = false
	_scroll = null
	_root = null
	hud.show_play_ui(true)
	UiKit.clear(self)


func _go(p: String) -> void:
	page = p
	_remember_page(p)
	show_page()


func _remember_page(p: String) -> void:
	var g: String = _group_of(p)
	if p != "arcade":
		_group_last[g] = p


func _group_of(p: String) -> String:
	for g: Dictionary in GROUPS:
		if (g["pages"] as Array).has(p):
			return String(g["id"])
	return "record" if p == "arcade" else "play"


func _pick_next_mission() -> void:
	for m: Dictionary in Campaign.MISSIONS:
		if not (Career.d["medals"] as Dictionary).has(m["id"]):
			picked = String(m["id"])
			chapter = int(m["chapter"])
			return
	if not Campaign.MISSIONS.is_empty():
		picked = String(Campaign.MISSIONS[0]["id"])
		chapter = int(Campaign.MISSIONS[0]["chapter"])


# 첫 방문자가 1탭으로 첫 임무(또는 다음 미완료 임무)로 바로 들어가게 한다
func _start_first_mission() -> void:
	var target: Dictionary = Campaign.find(picked) if picked != "" else {}
	if target.is_empty() or not Career.unlocked(target["id"]):
		target = Campaign.MISSIONS[0]
	var c: Dictionary = Campaign.config_of(target)
	c["perks"] = _perks_ok()
	play_requested.emit(c)


# 화면당 노란 Primary 단추를 1개로 제한한다: 재방문은 항상 상단 '이어서 하기', 첫 방문은 free/account를 제외하고 상단 '첫 임무 시작하기'
func _hero_is_primary() -> bool:
	if can_resume:
		return true
	return not (page in ["free", "account"])


# 보던 자리를 지키며 다시 그린다
func redraw() -> void:
	var at: int = _scroll.scroll_vertical if is_instance_valid(_scroll) else 0
	show_page()
	var target: ScrollContainer = _scroll
	if not is_inside_tree():
		return
	await get_tree().process_frame
	if visible and is_instance_valid(target) and _scroll == target:
		target.scroll_vertical = at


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
	for side: Array in [
		["left", m.x + float(UiKit.SP_2)],
		["top", m.y + float(UiKit.SP_2)],
		["right", m.z + float(UiKit.SP_2)],
		["bottom", m.w + float(UiKit.SP_2)]
	]:
		_root.add_theme_constant_override("margin_" + side[0], int(side[1]))
	add_child(_root)

	var compact_h: bool = (not tall) and s.y < 460.0
	var menu: VBoxContainer = _menu(s, tall)
	menu.size_flags_horizontal = Control.SIZE_FILL
	if not tall:
		menu.custom_minimum_size.x = clampf(s.x * 0.25, 196.0 if compact_h else 228.0, 272.0)

	var body: VBoxContainer = UiKit.col([], UiKit.SP_2 if compact_h else UiKit.SP_3)
	var scroll := TouchScroll.new()
	scroll.live = func() -> bool: return visible and not hud._modal.visible
	scroll.add_child(body)

	var right_col: VBoxContainer = UiKit.col([_sub_tabs(), scroll], UiKit.SP_2 if compact_h else UiKit.SP_3)
	right_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_col.size_flags_vertical = Control.SIZE_EXPAND_FILL

	var split: BoxContainer = VBoxContainer.new() if tall else HBoxContainer.new()
	split.add_theme_constant_override("separation", UiKit.SP_3 if tall else UiKit.SP_4)
	split.add_child(menu)
	split.add_child(right_col)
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
		"account": _account(body)


func _resume_summary() -> String:
	if hud == null or hud.engine == null:
		return ""
	var p: Dictionary = hud.engine.get_player()
	if p.is_empty():
		return ""
	# 엔진은 연도를 state["year"]에 직접 저장한다(UX-33)
	var year: int = int(hud.engine.state.get("year", 1950))
	var cname: String = Names.company(p)
	return tr("UI_RESUME_META") % [cname, year, Msg.money(int(p.get("cash", 0)))]


func _menu(s: Vector2, tall: bool) -> VBoxContainer:
	var compact_h: bool = (not tall) and s.y < 460.0
	var name_l: Label = UiKit.label(tr("UI_GAME_NAME"), "Title" if (tall or compact_h) else "Display")
	var who: Label = UiKit.label("Lv.%d  %s" % [Career.level(), Career.rank()], "Strong")
	who.add_theme_color_override("font_color", UiKit.GOLD)
	var bar := ProgressBar.new()
	bar.show_percentage = false
	bar.custom_minimum_size.y = UiKit.SP_1
	bar.min_value = Career.xp_for(Career.level())
	bar.max_value = Career.xp_for(Career.level() + 1)
	bar.value = int(Career.d["xp"])

	var items: Array = []
	if tall:
		name_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		items.append(UiKit.col([UiKit.row([name_l, who], UiKit.SP_2), bar], UiKit.SP_1))
	elif compact_h:
		items.append(UiKit.col([name_l, who, bar], UiKit.SP_1))
	else:
		items.append(UiKit.col([name_l, UiKit.label(tr("UI_TITLE_SUB"), "Dim", true), who, bar], UiKit.SP_1))

	# 재방문 1탭 '이어서 하기' / 첫 방문 1탭 '첫 임무 시작하기'
	var hero_look: String = "Primary" if _hero_is_primary() else "On"
	if can_resume:
		var resume_btn: Button = UiKit.button(tr("UI_RESUME"), func() -> void:
			close()
			resumed.emit(), hero_look, "play", true)
		var meta: String = _resume_summary()
		if meta != "" and not compact_h:
			var meta_l: Label = UiKit.label(meta, "Dim")
			meta_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			meta_l.clip_text = true
			meta_l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
			meta_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			items.append(UiKit.col([resume_btn, meta_l], UiKit.SP_1))
		else:
			items.append(resume_btn)
	else:
		var start_btn: Button = UiKit.button(tr("UI_FIRST_BEGIN"), _start_first_mission, hero_look, "play", true)
		if not tall and not compact_h:
			items.append(UiKit.col([start_btn, UiKit.label(tr("UI_FIRST_SUB"), "Dim", true)], UiKit.SP_1))
		else:
			items.append(start_btn)

	# 8개 평면 메뉴를 3묶음(플레이·기록·설정)으로 통합해 모든 기기에서 스크롤 없이 한눈에 보이게 한다(UX-06, UX-23)
	var cur_group: String = _group_of(page)
	var group_btns: Array = []
	for g: Dictionary in GROUPS:
		var gid: String = String(g["id"])
		var active: bool = cur_group == gid
		var b: Button = UiKit.button(tr(String(g["label"])), func() -> void:
			_go(String(_group_last.get(gid, (g["pages"] as Array)[0]))),
			"TabOn" if active else "Tab", String(g["icon"]), true)
		if not tall:
			b.alignment = HORIZONTAL_ALIGNMENT_LEFT
			b.add_theme_constant_override("h_separation", UiKit.SP_3)
		else:
			b.add_theme_constant_override("h_separation", UiKit.SP_1)
		group_btns.append(b)

	if tall:
		var tray := PanelContainer.new()
		tray.theme_type_variation = "Tray"
		tray.add_child(UiKit.row(group_btns, UiKit.SP_2))
		items.append(tray)
	else:
		items.append(UiKit.col(group_btns, UiKit.SP_2))
	return UiKit.col(items, UiKit.SP_2 if (tall or compact_h) else UiKit.SP_3)


# 현재 묶음의 내부 탭(2~3개)을 오른쪽 내용 맨 위에 고정 표시한다
func _sub_tabs() -> Control:
	var cur_group: String = _group_of(page)
	var picks: Array = []
	for g: Dictionary in GROUPS:
		if String(g["id"]) == cur_group:
			for p: String in g["pages"]:
				# 설정 묶음 아래 첫 내부 탭이 '설정→설정'으로 겹치지 않도록 '화면·소리'로 구분한다(UX-40)
				var key: String = "UI_T_DISPLAY_AUDIO" if p == "settings" else ("UI_T_" + p.to_upper())
				picks.append([p, tr(key)])
			break
	if page == "arcade":
		picks.append(["arcade", tr("UI_T_ARCADE")])
	return UiKit.tabs(picks, page, func(id: String) -> void: _go(id))


# ===== 캠페인 =====
func _campaign(body: VBoxContainer, s: Vector2) -> void:
	var compact_h: bool = s.x > s.y and s.y < 460.0
	var narrow: bool = s.x < 460.0
	var acts: Array = []
	for c: Dictionary in Campaign.CHAPTERS:
		var done: int = Campaign.MISSIONS.filter(func(m: Dictionary) -> bool: return m["chapter"] == c["id"] and (Career.d["medals"] as Dictionary).has(m["id"])).size()
		acts.append([str(c["id"]), "%s %d/4" % [Cast.t(c["title"]).get_slice(" · ", 0), done]])
	body.add_child(UiKit.tabs(acts, str(chapter), func(id: String) -> void:
		chapter = int(id)
		picked = ""
		show_page()))
	var ch: Dictionary = Campaign.CHAPTERS[chapter - 1]
	if not compact_h:
		body.add_child(UiKit.section_head(Cast.t(ch["title"]).get_slice(" · ", 1), UiKit.label(ch["years"], "Dim")))
	for m: Dictionary in Campaign.MISSIONS:
		if int(m["chapter"]) != chapter:
			continue
		if picked == "":
			picked = String(m["id"])
		body.add_child(_mission(m, picked == m["id"], false, narrow, compact_h))
	var arc: Dictionary = SideStories.ARCS[chapter - 1]
	body.add_child(UiKit.section_head("%s · %s" % [tr("UI_SIDE_STORY"), Cast.t(arc["name"])]))
	if not Career.unlocked(SideStories.MISSIONS[(chapter - 1) * 4]["id"]):
		var lock_tag: Control = UiKit.badge(tr("UI_LOCKED_TAG"), UiKit.DIM_LOCKED)
		lock_tag.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		body.add_child(UiKit.locked_card([
			UiKit.row([lock_tag, UiKit.label(tr("UI_SIDE_LOCK"), "DimLocked", true)], UiKit.SP_2)
		]))
		return
	for m: Dictionary in SideStories.MISSIONS:
		if int(m["chapter"]) == chapter:
			body.add_child(_mission(m, picked == m["id"], true, narrow, compact_h))


func _mission(m: Dictionary, wide: bool, is_side: bool, narrow: bool = false, compact_h: bool = false) -> Control:
	var open_now: bool = Career.unlocked(m["id"])
	var medal: String = Career.medal_of(m["id"])
	var dot := MedalDot.new()
	dot.tone = MEDALS.get(medal, Color(1, 1, 1, 0.14))
	dot.won = medal != ""
	var part_no: int = int(m["part"]) if m.has("part") else ((Campaign.MISSIONS.find(m) % 4) + 1)
	var part_text: String = (tr("UI_SIDE_PART") % part_no) if is_side else (tr("UI_ACT_PART") % [int(m["chapter"]), part_no])
	# 제목 앞 번호 장식('1. ')을 빼고 메타 정보 줄에 막·편을 표시한다(UX-25)
	var head: Label = UiKit.label(Cast.t(m["title"]), "Title" if open_now else "Subhead", true)
	if not open_now:
		head.add_theme_color_override("font_color", UiKit.DIM_LOCKED)
	head.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var meta: Label = UiKit.label("%s · %s · %d" % [part_text, Cast.t(Album.LANDS[m["map"]]), ERAS[int(m["era"])]], "Dim" if open_now else "DimLocked", true)
	var title_block: VBoxContainer = UiKit.col([head, meta], UiKit.SP_1)
	var top_items: Array = [dot, title_block]
	if not open_now:
		var lock_tag: Control = UiKit.badge(tr("UI_LOCKED_TAG"), UiKit.DIM_LOCKED)
		lock_tag.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		top_items.append(lock_tag)
	var items: Array = [UiKit.row(top_items, UiKit.SP_2)]

	if not open_now:
		items.append(UiKit.label(tr("UI_LOCKED"), "DimLocked", true))
		return UiKit.locked_card(items)

	if wide:
		items.append(UiKit.label(Cast.t(m["brief"]), "", true))
		var gold: Label = UiKit.label(tr("UI_GOLD_IN") % [int(m["gold"]), int(m["silver"])], "Dim", true)
		gold.add_theme_color_override("font_color", UiKit.GOLD)
		gold.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var can_carry: bool = can_resume and Carry.can(hud.engine, m)
		if can_carry:
			# 회사 승계 가능 시 토글로 고른 쪽의 목표만 보여 카드 길이를 절반으로 줄인다(UX-23)
			items.append(UiKit.tabs([
				["carry", tr("UI_CARRY_MODE")],
				["fresh", tr("UI_FRESH_MODE")]
			], "carry" if carry_mode else "fresh", func(id: String) -> void:
				carry_mode = id == "carry"
				show_page()))
			var shown_goals: Array = Carry.raised(hud.engine, m) if carry_mode else (m["goals"] as Array)
			var goal_rows: Array = []
			for g: Array in shown_goals:
				goal_rows.append(UiKit.label("·  " + hud.goal_text(g[0], int(g[1]), String(g[2]) if g.size() > 2 else ""), "Strong" if carry_mode else "Dim", true))
			items.append(UiKit.col(goal_rows, UiKit.SP_1))
			var act: Button = UiKit.button(
				tr("UI_CARRY") if carry_mode else tr("UI_FRESH"),
				func() -> void:
					if carry_mode:
						carry_requested.emit(m["id"])
					else:
						var c: Dictionary = Campaign.config_of(m)
						c["perks"] = _perks_ok()
						play_requested.emit(c),
				"On", "play" if carry_mode else "", narrow)
			if not narrow:
				act.custom_minimum_size.x = 148
			if narrow:
				items.append(gold)
				items.append(act)
			else:
				items.append(UiKit.row([gold, act], UiKit.SP_2))
		else:
			var goal_rows: Array = []
			for g: Array in m["goals"]:
				goal_rows.append(UiKit.label("·  " + hud.goal_text(g[0], int(g[1]), String(g[2]) if g.size() > 2 else ""), "Dim", true))
			items.append(UiKit.col(goal_rows, UiKit.SP_1))
			var go: Button = UiKit.button(tr("UI_BEGIN"), func() -> void:
				var c: Dictionary = Campaign.config_of(m)
				c["perks"] = _perks_ok()
				play_requested.emit(c), "On", "play")
			go.custom_minimum_size.x = 136
			items.append(UiKit.row([gold, go], UiKit.SP_2))

	var card: PanelContainer = UiKit.card(items)
	if compact_h and wide and card.get_child_count() > 0 and card.get_child(0) is VBoxContainer:
		(card.get_child(0) as VBoxContainer).add_theme_constant_override("separation", UiKit.SP_1)
	if not wide:
		UiKit.on_tap(card, func() -> void:
			picked = String(m["id"])
			show_page.call_deferred())
		card.mouse_filter = Control.MOUSE_FILTER_PASS
	return card


# ===== 도전 과제 =====
var trial_from: int = 0


func _trials(body: VBoxContainer) -> void:
	var got: Dictionary = Career.d["trials"]
	body.add_child(UiKit.label(tr("UI_TRIALS_B"), "Dim", true))
	body.add_child(UiKit.section_head(tr("UI_TRIAL_TODAY")))
	body.add_child(_trial(Trials.today()))
	if trial_from <= 0:
		trial_from = 1
		while got.has(Trials.id_of(trial_from)):
			trial_from += 1
	var back: Button = UiKit.button("‹", func() -> void:
		trial_from = maxi(1, trial_from - 5)
		show_page())
	back.disabled = trial_from <= 1
	var next_b: Button = UiKit.button("›", func() -> void:
		trial_from += 5
		show_page())
	body.add_child(UiKit.section_head(tr("UI_TRIAL_LIST"), UiKit.row([UiKit.label(tr("UI_TRIAL_DONE") % got.size(), "Dim"), back, next_b], UiKit.SP_2)))
	for n: int in range(trial_from, trial_from + 5):
		body.add_child(_trial(n))


func _trial(n: int) -> Control:
	var m: Dictionary = Trials.make(n)
	var medal: String = Career.d["trials"].get(m["id"], "")
	var dot := MedalDot.new()
	dot.tone = MEDALS.get(medal, Color(1, 1, 1, 0.14))
	dot.won = medal != ""
	var daily: bool = Trials.is_daily(n)
	var head: Label = UiKit.label(Cast.t(m["title"]), "Title", true)
	head.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var tag_text: String = tr("UI_TRIAL_DAILY_TAG") if daily else (tr("UI_TRIAL_NO") % n)
	var tag: Control = UiKit.badge(tag_text, UiKit.GOLD if daily else UiKit.SKY)
	var era_l: Label = UiKit.label(str(ERAS[int(m["era"])]), "Dim")
	var items: Array = [
		UiKit.row([dot, head, tag, era_l], UiKit.SP_2),
		UiKit.label(Cast.t(m["brief"]), "", true)
	]
	for g: Array in m["goals"]:
		items.append(UiKit.label("·  " + hud.goal_text(g[0], int(g[1]), String(g[2]) if g.size() > 2 else ""), "Dim", true))
	var gold: Label = UiKit.label(tr("UI_GOLD_IN") % [int(m["gold"]), int(m["silver"])], "Dim", true)
	gold.add_theme_color_override("font_color", UiKit.GOLD)
	gold.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var go: Button = UiKit.button(tr("UI_BEGIN"), func() -> void:
		var c: Dictionary = Campaign.config_of(m)
		c["perks"] = _perks_ok()
		play_requested.emit(c), "On" if daily else "", "play")
	go.custom_minimum_size.x = 128
	items.append(UiKit.row([gold, go], UiKit.SP_2))
	return UiKit.card(items)


# 단계가 모자라거나 자리를 넘긴 경영 철학은 빼고 시작한다
func _perks_ok() -> Array:
	return (Career.d["perks"] as Array).filter(func(p: String) -> bool: return Perks.LIST.has(p) and int(Perks.LIST[p]["level"]) <= Career.level()).slice(0, Perks.slots(Career.level()))


# ===== 자유 경영 =====
func _free(body: VBoxContainer, s: Vector2) -> void:
	# 경력이 바뀌어 우주가 다시 잠겼으면 자유 경영 지도 선택도 기본 지도로 되돌린다
	if not Lands.LIST.has(cfg["preset"]) or (Lands.LIST[cfg["preset"]]["world"] == "space" and not _space_open()):
		cfg["preset"] = "balanced"
	var narrow: bool = s.x < 540.0
	var land_btns: Array = []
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
		land_btns.append(b)
	body.add_child(UiKit.card([
		UiKit.section_head(tr("UI_FREE_LAND")),
		UiKit.grid(4 if s.x > 900.0 else 2, land_btns, UiKit.SP_2),
		UiKit.label(tr("UI_LAND_%s" % String(cfg["preset"]).to_upper()), "Dim", true)
	]))

	var eras: Array = []
	for e: int in ERAS:
		var b: Button = UiKit.button(str(ERAS[e]), func() -> void:
			cfg["start_era"] = e
			show_page(), "On" if int(cfg["start_era"]) == e else "", "", true)
		b.disabled = Lands.LIST[cfg["preset"]]["world"] == "space" and e < 5
		eras.append(b)
	var ais: Array = []
	for n: int in range(4):
		ais.append(UiKit.button(str(n), func() -> void:
			cfg["ai_count"] = n
			show_page(), "On" if int(cfg["ai_count"]) == n else "", "", true))
	var lv: Array = []
	for d: String in AI_LEVELS:
		lv.append(UiKit.button(tr("UI_DIFF_" + d.to_upper()), func() -> void:
			cfg["ai_difficulty"] = d
			show_page(), "On" if cfg["ai_difficulty"] == d else "", "", true))
	var diff_strip: Control = UiKit.grid(2, lv, UiKit.SP_2) if narrow else UiKit.row(lv, UiKit.SP_2)
	body.add_child(UiKit.card([
		UiKit.section_head(tr("UI_FREE_ERA")),
		UiKit.row(eras, UiKit.SP_2),
		UiKit.section_head(tr("UI_FREE_RIVALS")),
		UiKit.row(ais, UiKit.SP_2),
		diff_strip
	]))

	# 재방문 시 상단 '이어서 하기'가 Primary이므로 여기는 'On', 첫 방문 시에는 유일한 'Primary'
	var go: Button = UiKit.button(tr("UI_BEGIN"), func() -> void:
		var c: Dictionary = cfg.duplicate(true)
		c["seed"] = randi() % 900000 + 100000
		c["perks"] = _perks_ok()
		play_requested.emit(c), "On" if can_resume else "Primary", "play", true)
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
		UiKit.stat(tr("UI_T_ALBUM"), "%d / %d" % [(Career.d["cards"] as Dictionary).size(), Album.all().size()])
	]))
	var slots: int = Perks.slots(lv)
	var on: Array = _perks_ok()
	body.add_child(UiKit.section_head(tr("UI_PERKS"), UiKit.label("%d / %d" % [on.size(), slots], "Dim")))
	body.add_child(UiKit.label(tr("UI_PERKS_B"), "Dim", true))
	for id: String in Perks.LIST:
		var p: Dictionary = Perks.LIST[id]
		var have: bool = on.has(id)
		var ready_now: bool = lv >= int(p["level"])
		var name_l: Label = UiKit.label(Cast.t(p["name"]), "Strong")
		if not ready_now:
			name_l.add_theme_color_override("font_color", UiKit.DIM_LOCKED)
		var desc_l: Label = UiKit.label(Cast.t(p["text"]) if ready_now else tr("UI_LEVEL_NEED") % int(p["level"]), "Dim" if ready_now else "DimLocked", true)
		var words: VBoxContainer = UiKit.col([name_l, desc_l], UiKit.SP_1)
		words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var b: Button = UiKit.button(tr("UI_S_ON") if have else tr("UI_S_OFF"), func() -> void:
			if have:
				on.erase(id)
			elif on.size() < slots:
				on.append(id)
			Career.d["perks"] = on
			Career.save_file()
			show_page(), "On" if have else "")
		b.custom_minimum_size = Vector2(68, UiKit.TOUCH)
		b.disabled = not ready_now or (not have and on.size() >= slots)
		var row_c: HBoxContainer = UiKit.row([words, b], UiKit.SP_2)
		body.add_child(UiKit.card([row_c]) if ready_now else UiKit.locked_card([row_c]))


func _badges(body: VBoxContainer, s: Vector2) -> void:
	var got: Dictionary = Career.d["badges"]
	body.add_child(UiKit.section_head(tr("UI_T_BADGES"), UiKit.label("%d / %d" % [got.size(), Badges.all().size()], "Dim")))
	var cols: int = 3 if s.x > 1000.0 else (2 if s.x > 640.0 else 1)
	# 곧 이룰 것부터, 이미 이룬 것은 뒤로
	var list: Array = Badges.all().duplicate()
	var part: Dictionary = {}
	for b: Dictionary in list:
		part[b["id"]] = -1.0 if got.has(b["id"]) else clampf(float(Badges.value(hud.engine, b, Career.d)) / maxf(1.0, float(b["target"])), 0.0, 1.0)
	var order: Dictionary = {}
	for i: int in range(list.size()):
		order[list[i]["id"]] = i
	list.sort_custom(func(x: Dictionary, y: Dictionary) -> bool:
		return part[x["id"]] > part[y["id"]] if part[x["id"]] != part[y["id"]] else order[x["id"]] < order[y["id"]])
	var cards: Array = []
	for b: Dictionary in list:
		var have: bool = got.has(b["id"])
		var started: bool = have or float(part[b["id"]]) > 0.0
		var pic: TextureRect = UiKit.pic(b["icon"], 24.0, UiKit.GOLD if have else (UiKit.TEXT if started else UiKit.DIM_LOCKED))
		pic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		var title_l: Label = UiKit.label(Cast.t(b["name"]), "Strong", true)
		if not started:
			title_l.add_theme_color_override("font_color", UiKit.DIM_LOCKED)
		var items: Array = [title_l, UiKit.label(Badges.describe(b), "Dim" if started else "DimLocked", true)]
		if not have:
			var bar := ProgressBar.new()
			bar.show_percentage = false
			bar.custom_minimum_size.y = UiKit.SP_1
			bar.max_value = float(b["target"])
			bar.value = float(Badges.value(hud.engine, b, Career.d))
			bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			items.append(UiKit.row([bar, UiKit.label("%d%%" % int(float(part[b["id"]]) * 100.0), "Dim" if started else "DimLocked")], UiKit.SP_2))
		var row_c: HBoxContainer = UiKit.row([pic, UiKit.col(items, UiKit.SP_1)], UiKit.SP_3)
		cards.append(UiKit.card([row_c]) if started else UiKit.locked_card([row_c]))
	body.add_child(UiKit.grid(cols, cards, UiKit.SP_2))


func _album(body: VBoxContainer, s: Vector2) -> void:
	var got: Dictionary = Career.d["cards"]
	var sets: Array = []
	var shown: Array = []
	for st: Dictionary in Album.SETS:
		var mine: Array = Album.all().filter(func(c: Dictionary) -> bool: return c["set"] == st["id"])
		sets.append([st["id"], Cast.t(st["name"])])
		if st["id"] == album_set:
			shown = mine
	body.add_child(UiKit.tabs(sets, album_set, func(id: String) -> void:
		album_set = id
		show_page()))
	var have_n: int = shown.filter(func(c: Dictionary) -> bool: return got.has(c["id"])).size()
	body.add_child(UiKit.meter(tr("UI_ALBUM_HAVE"), float(have_n), float(shown.size()), "%d / %d" % [have_n, shown.size()], UiKit.GOLD))
	var cols: int = 4 if s.x > 1000.0 else (3 if s.x > 700.0 else 2)
	var cards: Array = []
	for c: Dictionary in Album.all():
		if c["set"] != album_set:
			continue
		var have: bool = got.has(c["id"])
		var items: Array = []
		if c["set"] == "vehicle":
			var ph: VehiclePhoto = VehiclePhoto.of_spec(c["key"], Vector2(120, 80))
			ph.spin = false
			ph.once()
			if not have:
				ph.modulate = Color(0.06, 0.1, 0.16, 0.85)   # 아직 못 만난 차는 어두운 실루엣
			items.append(ph)
		if have:
			items.append(UiKit.label(Album.title(c), "Strong", true))
			if ResourceLoader.exists("res://scripts/content/lore.gd"):
				items.append(UiKit.label(Cast.t((load("res://scripts/content/lore.gd") as GDScript).get_script_constant_map()["TEXT"].get(c["id"], "")), "", true))
			items.append(UiKit.label(tr("UI_FOUND_IN") % int(got[c["id"]]["year"]), "Dim", true))
			var card: PanelContainer = UiKit.card(items)
			if c["set"] == "vehicle":
				UiKit.on_tap(card, func() -> void: hud.show_spec(c["key"]))
				card.mouse_filter = Control.MOUSE_FILTER_PASS
			cards.append(card)
		else:
			# 잠긴 카드는 modulate.a로 흐리지 않고 locked_card + DimLocked로 AA 대비를 지킨다(UX-12)
			var lock_b: Control = UiKit.badge(tr("UI_ALBUM_LOCKED"), UiKit.DIM_LOCKED)
			lock_b.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
			items.append(lock_b)
			items.append(UiKit.label(tr("UI_HINT_" + String(c["set"]).to_upper()), "DimLocked", true))
			cards.append(UiKit.locked_card(items))
	body.add_child(UiKit.grid(cols, cards, UiKit.SP_2))


func _arcade(body: VBoxContainer) -> void:
	body.add_child(UiKit.section_head(tr("UI_T_ARCADE")))
	body.add_child(UiKit.label(tr("UI_AR_INTRO"), "Dim", true))
	for g: Dictionary in ArcadeGame.LIST:
		var best: int = int((Career.d["arcade"] as Dictionary).get(g["id"], 0))
		var stars: HBoxContainer = UiKit.row([], UiKit.SP_1)
		for i: int in range(4):
			var dot := MedalDot.new()
			dot.won = best >= int(g["tiers"][i])
			dot.tone = [MEDALS["bronze"], MEDALS["silver"], MEDALS["gold"], UiKit.SKY][i]
			stars.add_child(dot)
		var open_now: bool = Career.level() >= int(g["level"])
		var head: Label = UiKit.label(Cast.t(g["name"]), "Title" if open_now else "Subhead")
		if not open_now:
			head.add_theme_color_override("font_color", UiKit.DIM_LOCKED)
		head.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var b: Button = UiKit.button(tr("UI_BEGIN") if open_now else tr("UI_LEVEL_NEED") % int(g["level"]), func() -> void: hud.play_arcade(g["id"]), "On" if open_now else "", "play" if open_now else "")
		b.disabled = not open_now
		b.custom_minimum_size.x = 140
		var record: Label = UiKit.label("%s  %d" % [tr("UI_AR_BEST"), best], "Dim" if open_now else "DimLocked")
		record.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var items: Array = [UiKit.row([head, stars], UiKit.SP_2), UiKit.label(Cast.t(g["text"]), "Dim" if open_now else "DimLocked", true), UiKit.row([record, b], UiKit.SP_2)]
		body.add_child(UiKit.card(items) if open_now else UiKit.locked_card(items))


# 다른 기기에서 이어 하기(계정 동기화)
func _account(body: VBoxContainer) -> void:
	var c: Cloud = hud.cloud
	var cta_look: String = "On" if can_resume else "Primary"
	if not c.signed_in():
		body.add_child(UiKit.card([
			UiKit.section_head(tr("UI_T_ACCOUNT")),
			UiKit.label(tr("CL_INTRO"), "", true),
			UiKit.row([
				UiKit.button(tr("CL_SIGNUP"), func() -> void: c.open_form("signup"), cta_look, "", true),
				UiKit.button(tr("CL_LOGIN"), func() -> void: c.open_form("login"), "", "", true)
			], UiKit.SP_2),
			UiKit.label(tr("CL_PRIVACY"), "Dim", true)
		]))
		return
	var when: String = tr("CL_NEVER") if c.synced_at == 0 else Time.get_time_string_from_unix_time(c.synced_at + int(Time.get_time_zone_from_system()["bias"]) * 60).left(5)
	body.add_child(UiKit.card([
		UiKit.section_head(tr("UI_T_ACCOUNT")),
		UiKit.stat(tr("CL_ID"), String(c.acct["id"])),
		UiKit.stat(tr("CL_STATE"), tr("CL_S_" + c.status.to_upper()), UiKit.BAD if c.status in ["offline", "ask"] else UiKit.GOOD),
		UiKit.stat(tr("CL_LAST"), when),
		UiKit.button(tr("CL_SYNC"), func() -> void:
			if c.status == "ask":
				c.status = "ok"
			c.check(), cta_look),
		UiKit.label(tr("CL_HOW"), "Dim", true),
		UiKit.button(tr("CL_LOGOUT"), func() -> void: c.sign_out())
	]))
	body.add_child(UiKit.card([
		UiKit.label(tr("CL_PRIVACY"), "Dim", true),
		UiKit.button(tr("CL_ERASE"), func() -> void: c.open_form("erase"), "Danger")
	]))


func account_changed() -> void:
	if visible and page == "account":
		redraw()


func _settings(body: VBoxContainer) -> void:
	SettingsView.fill(hud, body)


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED and visible and hud != null:
		show_page.call_deferred()
